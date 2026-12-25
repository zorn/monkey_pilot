defmodule AgentWalk.Run do
  @moduledoc "PROTOTYPE. One whole run: reset, start, walk, find sources, stop, summarize."
  alias AgentWalk.{Browser, Claude, MCP, Report, TargetApp}

  def go(app, plan_file, model, name) do
    dir = Path.expand("runs/#{name}")
    File.rm_rf!(dir)
    File.mkdir_p!(dir)
    {:ok, _} = Playwright.Supervisor.start_link()
    {:ok, _} = Report.start_link(dir)

    server = TargetApp.start(app, dir)

    try do
      {:ok, _} = Browser.start_link(dir: dir, base: app.url)
      {:ok, bandit} = Bandit.start_link(plug: MCP, port: 0, ip: :loopback, startup_log: false)
      {:ok, {_, mcp_port}} = ThousandIsland.listener_info(bandit)

      t0 = System.monotonic_time(:millisecond)
      walk = Claude.walk(File.read!(plan_file), app.url, mcp_port, model, dir)
      walk_ms = System.monotonic_time(:millisecond) - t0
      video = Browser.call(:close)

      report = Report.get()
      bugs = Enum.filter(report.findings, &(&1["type"] == "bug"))

      source =
        if bugs != [] do
          numbered =
            bugs |> Enum.with_index(1) |> Enum.map(fn {b, i} -> Map.put(b, "bug_number", i) end)

          Claude.find_sources(numbered, app.dir, model, dir)
        end

      summary = %{
        name: name,
        model: model,
        finished: report.finish != [],
        results: Enum.frequencies_by(report.results, & &1["status"]),
        findings: Enum.map(report.findings, &Map.take(&1, ["type", "title", "reproduction"])),
        sources: source && source.result["structured_output"],
        walk: usage(walk, walk_ms),
        source: source && usage(source, source.result["duration_ms"]),
        tools: tools(walk),
        init_tools: Enum.find_value(walk.events, &(&1["subtype"] == "init" && &1["tools"])),
        video: video,
        lifecycle: Map.take(server, [:reset_ms, :start_ms])
      }

      stop = TargetApp.stop(server)
      summary = put_in(summary.lifecycle, Map.merge(summary.lifecycle, stop))
      File.write!(Path.join(dir, "summary.json"), Jason.encode!(summary, pretty: true))
      summary
    after
      TargetApp.stop(server)
      Supervisor.stop(Playwright)
    end
  end

  defp usage(run, ms) do
    r = run.result

    %{
      seconds: ms && round(ms / 1000),
      usd: r["total_cost_usd"],
      turns: r["num_turns"],
      subtype: r["subtype"],
      models: r["modelUsage"]
    }
  end

  defp tools(run) do
    for(
      %{"type" => "assistant", "message" => %{"content" => c}} <- run.events,
      %{"type" => "tool_use", "name" => n} <- c,
      do: n
    )
    |> Enum.frequencies()
  end
end
