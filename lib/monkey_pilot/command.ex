defmodule MonkeyPilot.AiTool.Command do
  @moduledoc false
  # Runs one program and returns what it printed, at its end or line by line.
  #
  # Everything that the program started stops when it ends. The program never outlives
  # the process that called this. To stop a program early, end that process. This also
  # holds when MonkeyPilot crashes, because the program's shell watches the connection to it.
  #
  # This keeps nothing the program printed, and logs none of it.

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

  # Where Claude Code keeps its sign-in, and which one it uses. Its other variables
  # come from a Claude Code session that MonkeyPilot itself was started from.
  @kept ~r/\ACLAUDE_(CONFIG_DIR|CODE_(OAUTH_TOKEN|USE_\w+|SKIP_\w+_AUTH))\z/

  @typedoc """
    * `:folders` - the program's `PATH`
    * `:time_limit_ms` - how long it may run
    * `:cd` - the folder it starts in. The default is one outside any repo, because
      Claude Code reads the settings of its folder
  """
  @type option() ::
          {:folders, [Path.t()]} | {:time_limit_ms, pos_integer()} | {:cd, Path.t()}

  @doc """
  Runs `executable` and returns everything it wrote to standard output, also when it
  failed, or `:timed_out`.
  """
  @spec run(Path.t(), [String.t()], [option()]) :: {:ok, String.t()} | :timed_out
  def run(executable, args, options) do
    port = open(executable, args, options)
    deadline = System.monotonic_time(:millisecond) + Keyword.fetch!(options, :time_limit_ms)
    collect(port, [], deadline)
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
                stop(port)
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
      env: environment(Keyword.fetch!(options, :folders))
    ])
  end

  defp environment(folders) do
    path = folders |> Enum.join(":") |> String.to_charlist()

    parent_session =
      for {name, _value} <- System.get_env(),
          String.starts_with?(name, "CLAUDE"),
          not (name =~ @kept),
          do: name

    [{~c"PATH", path} | Enum.map(@secrets ++ parent_session, &{String.to_charlist(&1), false})]
  end

  defp collect(port, output, deadline) do
    receive do
      {^port, {:data, data}} -> collect(port, [output, data], deadline)
      {^port, {:exit_status, _status}} -> {:ok, IO.iodata_to_binary(output)}
    after
      max(deadline - System.monotonic_time(:millisecond), 0) ->
        stop(port)
        :timed_out
    end
  end

  # Its shell notices, and stops the program with everything it started.
  defp stop(port) do
    # It raises when the program has just ended by itself.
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
