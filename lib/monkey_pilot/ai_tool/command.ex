defmodule MonkeyPilot.AiTool.Command do
  @moduledoc false
  # Runs one program and returns what it printed, or stops it at the time limit.
  #
  # `System.cmd/3` has no time limit, and a program goes on when its caller stops
  # waiting. This keeps nothing the program printed, and logs none of it.

  # Closes the program's input, so that it can't wait for an answer, and drops
  # its warnings.
  @quiet ~s(exec "$@" </dev/null 2>/dev/null)

  # MonkeyPilot's own secrets, which no other program needs.
  @secrets ["SECRET_KEY_BASE", "RELEASE_COOKIE"]

  @doc """
  Runs `executable` with `folders` as its `PATH`.

  Returns everything it wrote to standard output, whatever its exit status, or
  `:timed_out`.
  """
  @spec run(Path.t(), [String.t()], folders :: [Path.t()], time_limit_ms :: pos_integer()) ::
          {:ok, String.t()} | :timed_out
  def run(executable, args, folders, time_limit_ms) do
    caller = self()
    answer = make_ref()

    # Not linked, so that the time limit still holds when the caller stops early,
    # for example because the user left the screen.
    {_pid, monitor} =
      spawn_monitor(fn ->
        send(caller, {answer, run_here(executable, args, folders, time_limit_ms)})
      end)

    receive do
      {^answer, result} ->
        _ = Process.demonitor(monitor, [:flush])
        result

      {:DOWN, ^monitor, :process, _pid, _reason} ->
        :timed_out
    end
  end

  defp run_here(executable, args, folders, time_limit_ms) do
    port =
      Port.open({:spawn_executable, "/bin/sh"}, [
        :binary,
        :exit_status,
        :hide,
        args: ["-c", @quiet, "sh", executable | args],
        # Claude Code reads the settings of the folder it starts in, so this is one
        # outside any repo.
        cd: System.tmp_dir!(),
        env: environment(folders)
      ])

    collect(port, [], System.monotonic_time(:millisecond) + time_limit_ms)
  end

  defp environment(folders) do
    path = folders |> Enum.join(":") |> String.to_charlist()
    [{~c"PATH", path} | Enum.map(@secrets, &{String.to_charlist(&1), false})]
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

  # Erlang starts each program in a process group of its own, so this also stops
  # what the program started.
  defp stop(port) do
    case Port.info(port, :os_pid) do
      {:os_pid, pid} ->
        _ =
          System.cmd("/bin/sh", ["-c", "kill -9 -#{pid}"],
            env: Enum.map(@secrets, &{&1, nil}),
            stderr_to_stdout: true
          )

        :ok

      nil ->
        :ok
    end
  end
end
