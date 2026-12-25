# PROTOTYPE. What survives if the target app's main process is force-killed?
alias AgentWalk.TargetApp
[dir, port] = System.argv()
env = "POSTGRES_PORT=5419 PORT=#{port} DEV_DATABASE_NAME=flick_walk_#{port}"

app = %{
  dir: dir,
  url: "http://localhost:#{port}",
  reset: "env #{env} mix ecto.reset",
  start: "exec env #{env} mix phx.server"
}

out = Path.expand("runs/forcekill")
File.mkdir_p!(out)
s = TargetApp.start(app, out)
Process.sleep(4000)
tree = TargetApp.descendants(s.pid)
System.cmd("/bin/kill", ["-KILL", "--", "-#{s.pid}"])
Process.sleep(2000)
left = TargetApp.alive(tree)
IO.puts("children #{length(tree)}, still running 2 s after KILL: #{length(left)}")

for p <- left do
  IO.write(elem(System.cmd("ps", ["-o", "pid=,comm=", "-p", "#{p}"]), 0))
  System.cmd("/bin/kill", ["-TERM", "#{p}"])
end
