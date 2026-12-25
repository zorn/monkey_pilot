defmodule AgentWalk.MCP do
  @moduledoc "PROTOTYPE. The smallest MCP server Claude Code accepts, over HTTP."
  use Plug.Router

  alias AgentWalk.{Browser, Report}

  plug(:match)
  plug(Plug.Parsers, parsers: [:json], json_decoder: Jason)
  plug(:dispatch)

  @str %{type: "string"}

  @tools [
    {"read_page", "Read the current page as text. Elements you can use have a [ref=...].", %{},
     []},
    {"screenshot", "See the current page as an image. Use it to judge how the page looks.", %{},
     []},
    {"navigate", "Go to a URL or path in the app.", %{url: @str}, ["url"]},
    {"go_back", "Use the browser's back button.", %{}, []},
    {"click", "Click an element. Refs come from the newest page text.", %{ref: @str}, ["ref"]},
    {"fill", "Replace the text in a field.", %{ref: @str, text: @str}, ["ref", "text"]},
    {"select_option", "Choose an option in a dropdown, by its visible text.",
     %{ref: @str, value: @str}, ["ref", "value"]},
    {"press_key", "Press a key, such as Enter or Tab.", %{key: @str}, ["key"]},
    {"wait", "Wait up to 10 seconds, then read the page again.", %{seconds: %{type: "number"}},
     ["seconds"]},
    {"start_step", "Say which step of the plan you are starting.",
     %{step: %{type: "integer"}, note: @str}, ["step"]},
    {"record_result", "Record one expected result of the plan.",
     %{
       step: %{type: "integer"},
       expected: @str,
       status: %{type: "string", enum: ["met", "not_met", "not_reached"]},
       observed: @str
     }, ["step", "expected", "status", "observed"]},
    {"report_finding", "Report a bug, a suggestion, or a plan correction.",
     %{
       type: %{type: "string", enum: ["bug", "suggestion", "plan_correction"]},
       step: %{type: "integer"},
       title: @str,
       expected: @str,
       happened: @str,
       steps_to_reproduce: %{type: "array", items: @str},
       reproduction: %{
         type: "string",
         enum: ["reproduced", "tried_and_failed", "seen_once", "not_applicable"],
         description: "seen_once means you did not try again."
       }
     }, ["type", "title", "expected", "happened", "steps_to_reproduce", "reproduction"]},
    {"finish_run", "End the run, after every expected result is recorded.", %{summary: @str},
     ["summary"]}
  ]

  def tool_names, do: Enum.map(@tools, &elem(&1, 0))

  post "/mcp" do
    case conn.body_params do
      %{"id" => id, "method" => method} = msg ->
        body = Map.merge(%{jsonrpc: "2.0", id: id}, answer(method, msg["params"] || %{}))
        conn |> put_resp_content_type("application/json") |> send_resp(200, Jason.encode!(body))

      _notification ->
        send_resp(conn, 202, "")
    end
  end

  match _ do
    send_resp(conn, 405, "")
  end

  defp answer("initialize", params) do
    %{
      result: %{
        protocolVersion: params["protocolVersion"] || "2025-06-18",
        capabilities: %{tools: %{}},
        serverInfo: %{name: "browser", version: "0.0.1"}
      }
    }
  end

  defp answer("ping", _), do: %{result: %{}}

  defp answer("tools/list", _) do
    tools =
      for {name, description, props, required} <- @tools do
        %{
          name: name,
          description: description,
          inputSchema: %{type: "object", properties: props, required: required}
        }
      end

    %{result: %{tools: tools}}
  end

  defp answer("tools/call", %{"name" => name} = params) do
    case run(name, params["arguments"] || %{}) do
      {:image, bytes} ->
        %{
          result: %{
            content: [%{type: "image", mimeType: "image/jpeg", data: Base.encode64(bytes)}]
          }
        }

      {:error, text} ->
        %{result: %{isError: true, content: [%{type: "text", text: text}]}}

      text ->
        %{result: %{content: [%{type: "text", text: text}]}}
    end
  end

  defp answer(method, _), do: %{error: %{code: -32601, message: "no method #{method}"}}

  defp run("read_page", _), do: Browser.call(:read)
  defp run("screenshot", _), do: Browser.call(:screenshot)
  defp run("navigate", %{"url" => url}), do: Browser.call({:navigate, url})
  defp run("go_back", _), do: Browser.call(:back)
  defp run("click", %{"ref" => ref}), do: Browser.call({:click, ref})
  defp run("fill", %{"ref" => ref, "text" => text}), do: Browser.call({:fill, ref, text})
  defp run("select_option", %{"ref" => ref, "value" => v}), do: Browser.call({:select, ref, v})
  defp run("press_key", %{"key" => key}), do: Browser.call({:press, key})
  defp run("wait", %{"seconds" => s}), do: Browser.call({:wait, s})

  defp run("start_step", %{"step" => step}) do
    Browser.call({:step, step})
    Report.add(:steps, %{step: step})
    "Step #{step} started."
  end

  defp run("record_result", args), do: Report.add(:results, args)

  defp run("report_finding", args),
    do: Report.add(:findings, Map.put(args, "url", Browser.call(:url)))

  defp run("finish_run", args), do: Report.add(:finish, args)
  defp run(name, _), do: {:error, "Unknown tool, or a missing argument: #{name}"}
end

defmodule AgentWalk.Report do
  @moduledoc "PROTOTYPE. What the runner reported, held in memory and written as it grows."
  use Agent

  def start_link(dir),
    do:
      Agent.start_link(fn -> {dir, %{steps: [], results: [], findings: [], finish: []}} end,
        name: __MODULE__
      )

  def add(key, item) do
    Agent.update(__MODULE__, fn {dir, data} ->
      data = Map.update!(data, key, &(&1 ++ [Map.new(item)]))
      File.write!(Path.join(dir, "report.json"), Jason.encode!(data, pretty: true))
      {dir, data}
    end)

    "Recorded."
  end

  def get, do: Agent.get(__MODULE__, &elem(&1, 1))
end
