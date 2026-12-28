defmodule MonkeyPilot.Command do
  @moduledoc """
  Runs one program and returns what it printed, at its end or line by line.

  Everything that the program started stops when it ends. The program never outlives
  the process that called this. To stop a program early, end that process. This also
  holds when MonkeyPilot crashes, because the program's shell watches the connection to it.

  This keeps nothing the program printed, and logs none of it.
  """

  use Boundary, top_level?: true, deps: []

  # Erlang starts each program in a process group of its own, with the id `$$`. The
  # part in parentheses waits for the port to close, and then stops the whole group. A
  # program that starts at that very moment can escape, so it repeats that until the group
  # is empty. `set -m` puts it in a group of its own, so that it doesn't stop itself.
  # The program runs with its input closed, so that it can't wait for an answer, and
  # its warnings are dropped. The last line stops what it left running, and this shell
  # too, so the exit status says nothing about the program.
  @script """
  exec 2>/dev/null
  exec 3<&0
  set -m
  (while read -r _; do :; done <&3; while kill -9 -$$; do /bin/sleep 0.02; done) >/dev/null &
  set +m
  "$@" </dev/null 3<&-
  kill -9 -$$
  """

  # MonkeyPilot's own secrets, which no other program needs.
  @secrets ["SECRET_KEY_BASE", "RELEASE_COOKIE"]

  @typedoc """
    * `:env` - changes to MonkeyPilot's own environment. A `nil` removes a variable
    * `:time_limit_ms` - how long it may run
    * `:cd` - the folder it starts in. The default is one outside any repo
  """
  @type option() ::
          {:env, [{String.t(), String.t() | nil}]}
          | {:time_limit_ms, pos_integer()}
          | {:cd, Path.t()}

  @doc """
  Runs `executable` and returns everything it wrote to standard output, even when it
  failed, or `:timed_out`.
  """
  @spec run(Path.t(), [String.t()], [option()]) :: {:ok, String.t()} | :timed_out
  def run(executable, args, options) do
    port = open(executable, args, options)
    deadline = System.monotonic_time(:millisecond) + Keyword.fetch!(options, :time_limit_ms)
    collect(port, [], deadline)
  end

  @doc """
  Asks a shell for the `PATH` that it has in a terminal. `shell` is the program and its
  first arguments. It returns `:error` when the shell gives no answer in time.

  The shell runs as an interactive one too, because many people set their `PATH` in a file
  that only an interactive shell reads, such as `~/.zshrc`.
  """
  @spec terminal_path([String.t(), ...], [option()]) :: {:ok, String.t()} | :error
  def terminal_path([program | arguments], options) do
    # The setup may print something, so the two marks show where the answer is. This has
    # to work in fish as well as in zsh and bash.
    command = "echo MONKEY_PILOT_PATH; printenv PATH; echo MONKEY_PILOT_END"

    with {:ok, output} <- run(program, arguments ++ ["-l", "-i", "-c", command], options),
         [_, path] <- Regex.run(~r/MONKEY_PILOT_PATH\r?\n(.+?)\r?\nMONKEY_PILOT_END/, output) do
      {:ok, path}
    else
      _no_usable_answer -> :error
    end
  end

  @doc """
  Runs `executable`, and calls `function` with each line that it writes to standard output,
  as it comes, and the accumulator. It has no time limit. When `function` returns
  `{:halt, accumulator}`, the program is stopped.
  """
  @spec reduce_lines(
          Path.t(),
          [String.t()],
          [option()],
          accumulator,
          (String.t(), accumulator -> {:cont | :halt, accumulator})
        ) :: accumulator
        when accumulator: term()
  def reduce_lines(executable, args, options, accumulator, function) do
    executable |> open(args, options) |> read_lines([], accumulator, function)
  end

  defp read_lines(port, unfinished, accumulator, function) do
    receive do
      {^port, {:data, data}} ->
        # A line can be megabytes long, so its parts are joined only at its end.
        case String.split(data, "\n") do
          [_no_end] ->
            read_lines(port, [unfinished, data], accumulator, function)

          [ending | rest] ->
            {lines, [unfinished_next]} = Enum.split(rest, -1)
            line = IO.iodata_to_binary([unfinished, ending])

            case reduce([line | lines], accumulator, function) do
              {:cont, accumulator} ->
                read_lines(port, [unfinished_next], accumulator, function)

              {:halt, accumulator} ->
                _ = stop(port)
                accumulator
            end
        end

      {^port, {:exit_status, _status}} ->
        {_cont, accumulator} =
          reduce([IO.iodata_to_binary(unfinished)], accumulator, function)

        accumulator
    end
  end

  defp reduce(lines, accumulator, function) do
    Enum.reduce_while(lines, {:cont, accumulator}, fn line, {:cont, accumulator} ->
      case function.(line, accumulator) do
        {:cont, _accumulator} = result -> {:cont, result}
        {:halt, _accumulator} = result -> {:halt, result}
      end
    end)
  end

  defp open(executable, args, options) do
    Port.open({:spawn_executable, "/bin/sh"}, [
      :binary,
      :exit_status,
      :hide,
      args: ["-c", @script, "sh", executable | args],
      cd: Keyword.get_lazy(options, :cd, &System.tmp_dir!/0),
      env: environment(Keyword.get(options, :env, []))
    ])
  end

  defp environment(changes) do
    for {name, value} <- changes ++ Enum.map(@secrets, &{&1, nil}) do
      {String.to_charlist(name), if(value, do: String.to_charlist(value), else: false)}
    end
  end

  defp collect(port, output, deadline) do
    receive do
      {^port, {:data, data}} -> collect(port, [output, data], deadline)
      {^port, {:exit_status, _status}} -> {:ok, IO.iodata_to_binary(output)}
    after
      max(deadline - System.monotonic_time(:millisecond), 0) ->
        _ = stop(port)
        :timed_out
    end
  end

  # Its shell notices, and stops the program with everything it started.
  defp stop(port) do
    # It raises when the program has just ended by itself.
    _ =
      try do
        Port.close(port)
      rescue
        ArgumentError -> true
      end

    forget(port)
  end

  # What it said just before it was stopped.
  defp forget(port) do
    receive do
      {^port, _message} -> forget(port)
    after
      0 -> :ok
    end
  end
end
