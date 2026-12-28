defmodule MonkeyPilot.TargetApps.Processes do
  @moduledoc """
  Finds and stops the operating system's processes that MonkeyPilot started.

  The system uses a process id again after its process ends. An id is therefore
  kept with the time that its process started, and nothing is stopped unless both
  still match.
  """

  @kill_ms 2_000
  @poll_ms 100

  # The start time of a process must read the same in every session.
  @env [{"LC_ALL", "C"}, {"TZ", "UTC"}]

  @typedoc "One process: its id, and when it started, as `ps` writes it."
  @type identity() :: {pos_integer(), String.t()}

  @typep running() :: %{
           pid: pos_integer(),
           parent: non_neg_integer(),
           group: non_neg_integer(),
           started_at: String.t()
         }

  @doc "Returns the identity of the running process `pid`."
  @spec identify(pos_integer()) :: {:ok, identity()} | :error
  def identify(pid) do
    case Enum.find(running(), &(&1.pid == pid)) do
      nil -> :error
      process -> {:ok, identity(process)}
    end
  end

  @doc """
  Adds what the `known` processes started since, and drops what ended.

  A process that ended stays when its process group still runs, because the group
  goes by its id. The system does not use an id again while a group has it.
  """
  @spec refresh([identity()]) :: [identity()]
  def refresh(known) do
    running = running()
    family = family(known ++ orphans(known, running), running)
    groups = MapSet.new(family, & &1.group)
    living = Enum.map(family, &identity/1)
    leaders = Enum.filter(known, fn {pid, _started_at} -> pid in groups end)
    Enum.uniq(living ++ leaders)
  end

  @doc """
  Stops the `known` processes and everything they started.

  It asks each one to stop, waits up to `grace_ms`, and then forces the rest.
  """
  @spec stop([identity()], non_neg_integer()) :: :ok
  def stop([], _grace_ms), do: :ok

  def stop(known, grace_ms) do
    # Once here, so that a group whose first process ended is part of the family.
    ask_to_stop(refresh(known), [], now() + grace_ms)
  end

  @doc """
  Like `stop/2`, for processes that an earlier session recorded.

  Since then, the system can have used the id of a process that ended for another
  group. This therefore needs one recorded process that still runs.
  """
  @spec stop_recorded([identity()], non_neg_integer()) :: :ok
  def stop_recorded(known, grace_ms), do: ask_to_stop(known, [], now() + grace_ms)

  defp ask_to_stop(known, asked, deadline) do
    family = family(known, running())
    pids = Enum.map(family, & &1.pid)

    cond do
      family == [] ->
        :ok

      now() > deadline ->
        force(known, now() + @kill_ms)

      true ->
        :ok = signal("TERM", pids -- asked)
        Process.sleep(@poll_ms)
        ask_to_stop(merge(known, family), pids ++ asked, deadline)
    end
  end

  defp force(known, deadline) do
    family = family(known, running())

    if family != [] and now() < deadline do
      :ok = signal("KILL", Enum.map(family, & &1.pid))
      Process.sleep(@poll_ms)
      force(merge(known, family), deadline)
    else
      :ok
    end
  end

  defp merge(known, family), do: Enum.uniq(known ++ Enum.map(family, &identity/1))

  defp signal(name, pids) do
    pids = Enum.map(pids, &Integer.to_string/1)
    # A process can end first, and then `kill` complains.
    _ =
      if pids != [],
        do: System.cmd("kill", ["-#{name}" | pids], env: @env, stderr_to_stdout: true)

    :ok
  end

  # What is left of the groups that known processes began, after those ended.
  defp orphans(known, running) do
    known_pids = MapSet.new(known, fn {pid, _started_at} -> pid end)
    running_pids = MapSet.new(running, & &1.pid)

    for %{group: group} = process <- running,
        group in known_pids and group not in running_pids,
        do: identity(process)
  end

  # The known processes that still run, everything below them, and the rest of their
  # process groups. A child can move to another group, and a group can outlive the
  # process that started it, so neither is enough alone.
  defp family(known, running) do
    known = MapSet.new(known)
    known_pids = MapSet.new(known, fn {pid, _started_at} -> pid end)

    running
    |> Enum.filter(&(identity(&1) in known))
    |> grow(running, known_pids)
  end

  defp grow(family, running, known_pids) do
    pids = MapSet.new(family, & &1.pid)

    # Between its start and its move to a group of its own, a process is still in
    # the group of the program that started it, which can be MonkeyPilot. Only a
    # group that began with one of these processes counts.
    groups =
      for %{group: group} <- family, group in pids or group in known_pids, into: MapSet.new() do
        group
      end

    grown = Enum.filter(running, &(&1.pid in pids or &1.parent in pids or &1.group in groups))
    if length(grown) == length(family), do: family, else: grow(grown, running, known_pids)
  end

  defp identity(process), do: {process.pid, process.started_at}

  @spec running() :: [running()]
  defp running do
    {output, 0} =
      System.cmd("ps", ["axo", "pid=,ppid=,pgid=,stat=,lstart="], env: @env)

    for line <- String.split(output, "\n", trim: true),
        [pid, parent, group, state | started_at] = String.split(line),
        # A process that ended, but that its parent has not noticed yet.
        not String.starts_with?(state, "Z") do
      %{
        pid: String.to_integer(pid),
        parent: String.to_integer(parent),
        group: String.to_integer(group),
        started_at: Enum.join(started_at, " ")
      }
    end
  end

  defp now, do: System.monotonic_time(:millisecond)
end
