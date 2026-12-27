defmodule MonkeyPilot.AiTool.Command do
  @moduledoc false
  # Runs one program and returns what it printed, or stops it at the time limit.
  #
  # The program, and everything it started, never outlives the process that called
  # `run/3`. To stop a program early, end that process. This also holds when
  # MonkeyPilot crashes, because the program's shell watches the connection to it.
  #
  # This keeps nothing the program printed, and logs none of it.

  # Erlang starts each program in a process group of its own, with the id `$$`. The
  # first part waits for the port to close, and then stops the whole group. The rest
  # runs the program with its input closed, so that it can't wait for an answer, and
  # drops its warnings.
  @script """
  exec 2>/dev/null
  exec 3<&0
  (while read -r _; do :; done <&3; kill -9 -$$) >/dev/null &
  watcher=$!
  "$@" </dev/null 3<&-
  status=$?
  kill -9 $watcher
  exit $status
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
  Runs `executable` and returns everything it wrote to standard output, whatever its
  exit status, or `:timed_out`.
  """
  @spec run(Path.t(), [String.t()], [option()]) :: {:ok, String.t()} | :timed_out
  def run(executable, args, options) do
    port =
      Port.open({:spawn_executable, "/bin/sh"}, [
        :binary,
        :exit_status,
        :hide,
        args: ["-c", @script, "sh", executable | args],
        cd: Keyword.get_lazy(options, :cd, &System.tmp_dir!/0),
        env: environment(Keyword.fetch!(options, :folders))
      ])

    deadline = System.monotonic_time(:millisecond) + Keyword.fetch!(options, :time_limit_ms)
    collect(port, [], deadline)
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
        Port.close(port)
        forget(port)
        :timed_out
    end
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
