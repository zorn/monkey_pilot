# PROTOTYPE. Can we stop, reset, start, and run the target app twice in a row?
alias AgentWalk.{Shell, TargetApp}
[dir, port] = System.argv()
env = "POSTGRES_PORT=5419 PORT=#{port} DEV_DATABASE_NAME=flick_walk_#{port}"

app = %{
  dir: dir,
  url: "http://localhost:#{port}",
  reset: "env #{env} mix ecto.reset",
  start: "exec env #{env} mix phx.server"
}

out = Path.expand("runs/lifecycle")
File.mkdir_p!(out)
IO.puts("login shell: #{Shell.login_shell()}")

for i <- 1..2 do
  s = TargetApp.start(app, out)
  {:ok, {{_, code, _}, _, _}} = :httpc.request(:get, {~c"http://localhost:#{port}/", []}, [], [])
  # Give the watchers time to start, so stop has children to find.
  Process.sleep(4000)

  for p <- TargetApp.descendants(s.pid),
      do: IO.write(elem(System.cmd("ps", ["-o", "pid=,ppid=,pgid=,comm=", "-p", "#{p}"]), 0))

  again =
    try do
      TargetApp.start(app, out)
    rescue
      e -> Exception.message(e)
    end

  IO.inspect(%{
    round: i,
    http: code,
    second_start: again,
    start: Map.drop(s, [:pid]),
    stop: TargetApp.stop(s)
  })
end
