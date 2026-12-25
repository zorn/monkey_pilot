defmodule AgentWalk.Shell do
  @moduledoc """
  PROTOTYPE. Runs a command the way a desktop app must: with a bare environment,
  through the user's login shell, in its own process group.
  """

  # `perl` ships with macOS and gives us the setpgrp that `sh` lacks.
  @pgrp ~S|setpgrp(0,0); exec @ARGV or die "exec: $!"|

  # The account's registered shell may not be the one the user set up. On the
  # machine this was built on it is zsh, and only fish finds `mix`.
  def login_shell, do: System.get_env("WALK_SHELL") || registered_shell()

  defp registered_shell do
    {out, 0} = System.cmd("dscl", [".", "-read", "/Users/#{System.get_env("USER")}", "UserShell"])
    out |> String.split() |> List.last()
  end

  # `env -i` drops what this BEAM and any parent leak, such as BINDIR and MIX_ENV.
  def argv(command) do
    [
      "-i",
      "HOME=#{System.get_env("HOME")}",
      "USER=#{System.get_env("USER")}",
      "LANG=en_US.UTF-8",
      "TERM=dumb"
    ] ++
      [
        "PATH=/usr/bin:/bin:/usr/sbin:/sbin",
        "/usr/bin/perl",
        "-e",
        @pgrp,
        login_shell(),
        "-l",
        "-c",
        command
      ]
  end

  def run!(command, dir, log) do
    {out, status} = System.cmd("/usr/bin/env", argv(command), cd: dir, stderr_to_stdout: true)
    File.write!(log, out)
    if status != 0, do: raise("#{command} exited with #{status}, see #{log}")
    :ok
  end
end

defmodule AgentWalk.TargetApp do
  @moduledoc "PROTOTYPE. Stops, resets, and starts the target app."
  alias AgentWalk.Shell

  def start(app, dir) do
    if answers?(app.url), do: raise("something already answers at #{app.url}")
    t0 = now()
    Shell.run!(app.reset, app.dir, Path.join(dir, "reset.log"))
    t1 = now()

    me = self()

    owner =
      spawn_link(fn ->
        # A raw file only accepts writes from the process that opened it.
        log = File.open!(Path.join(dir, "server.log"), [:write, :raw])

        port =
          Port.open({:spawn_executable, "/usr/bin/env"}, [
            :binary,
            :exit_status,
            :stderr_to_stdout,
            args: Shell.argv(app.start),
            cd: app.dir
          ])

        send(me, {:os_pid, self(), Port.info(port, :os_pid)})
        drain(port, log)
      end)

    pid =
      receive do
        {:os_pid, ^owner, {:os_pid, pid}} -> pid
      end

    wait_until(fn -> answers?(app.url) end, 60_000) || raise("#{app.url} never answered")
    %{pid: pid, url: app.url, reset_ms: t1 - t0, start_ms: now() - t1}
  end

  # Children can sit in other process groups, so list the tree before killing.
  def stop(%{pid: pid, url: url}) do
    tree = descendants(pid)
    t0 = now()
    System.cmd("/bin/kill", ["-TERM", "--", "-#{pid}"], stderr_to_stdout: true)
    clean? = wait_until(fn -> alive([pid | tree]) == [] end, 8_000)
    left = alive([pid | tree])
    for p <- left, do: System.cmd("/bin/kill", ["-KILL", "#{p}"], stderr_to_stdout: true)

    %{
      tree: length(tree) + 1,
      groups: Enum.count(tree, &(pgid(&1) not in [nil, pid])),
      clean: clean? == true,
      left_after_term: length(left),
      port_free: !answers?(url),
      stop_ms: now() - t0
    }
  end

  def descendants(pid) do
    {out, 0} = System.cmd("ps", ["-axo", "pid=,ppid="])

    kids =
      out
      |> String.split("\n", trim: true)
      |> Enum.map(fn l -> l |> String.split() |> Enum.map(&String.to_integer/1) end)
      |> Enum.group_by(&List.last/1, &hd/1)

    walk = fn walk, p -> Enum.flat_map(Map.get(kids, p, []), &[&1 | walk.(walk, &1)]) end
    walk.(walk, pid)
  end

  def alive(pids) do
    Enum.filter(pids, fn p ->
      {out, _} = System.cmd("ps", ["-o", "stat=", "-p", "#{p}"])
      out = String.trim(out)
      out != "" and not String.starts_with?(out, "Z")
    end)
  end

  defp pgid(pid) do
    case System.cmd("ps", ["-o", "pgid=", "-p", "#{pid}"]) do
      {out, 0} -> out |> String.trim() |> String.to_integer()
      _ -> nil
    end
  end

  def answers?(url) do
    %URI{host: host, port: port} = URI.parse(url)

    case :gen_tcp.connect(String.to_charlist(host), port, [], 500) do
      {:ok, s} -> :gen_tcp.close(s) == :ok
      _ -> false
    end
  end

  defp drain(port, log) do
    receive do
      {^port, {:data, data}} ->
        :file.write(log, data)
        drain(port, log)

      {^port, {:exit_status, _}} ->
        :ok
    end
  end

  defp wait_until(fun, left) do
    cond do
      fun.() -> true
      left <= 0 -> false
      true -> Process.sleep(200) && wait_until(fun, left - 200)
    end
  end

  defp now, do: System.monotonic_time(:millisecond)
end
