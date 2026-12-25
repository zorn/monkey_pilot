[dir, port, name | rest] = System.argv()
{:ok, _} = Application.ensure_all_started([:playwright, :bandit])
env = "POSTGRES_PORT=5419 PORT=#{port} DEV_DATABASE_NAME=flick_walk_#{port}"

app = %{
  dir: Path.expand(dir),
  url: "http://localhost:#{port}",
  reset: "env #{env} mix ecto.reset",
  start: "exec env #{env} mix phx.server"
}

model = List.first(rest) || "sonnet"
summary = AgentWalk.Run.go(app, "plans/ballot.md", model, name)
IO.puts(Jason.encode!(Map.drop(summary, [:walk, :source]), pretty: true))
