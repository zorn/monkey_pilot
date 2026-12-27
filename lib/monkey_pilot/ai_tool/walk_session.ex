defmodule MonkeyPilot.AiTool.WalkSession do
  @moduledoc false
  # The Claude Code session that walks through a target app: what it may do, and how its
  # events are read.
  #
  # It has the tools of `MonkeyPilot.AiTool.McpServer` and no others, so it can't read a
  # file or run a command. It starts in an empty folder, so it learns nothing about the
  # target app's code either. See ADR 0004.

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.AiTool.McpServer
  alias MonkeyPilot.Command

  @server "monkey_pilot"

  # For artifacts, Claude Code loads a server of its own, whatever `--strict-mcp-config`
  # says.
  @settings %{enableArtifact: false}

  # US dollars per token of Claude Sonnet 5.6, from
  # https://platform.claude.com/docs/en/about-claude/pricing on 2026-12-27. They are only
  # for the estimate during a walk. Claude Code's own total replaces it at the end.
  @input 2.0e-6
  @cache_write_5m 2.5e-6
  @cache_write_1h 4.0e-6
  @cache_read 0.1e-6
  @output 10.0e-6

  # What Claude Code says about a failure can be long.
  @longest_message 500

  # `messages` has the usage of each message of the AI so far, by its id.
  defstruct [:report, :message, messages: %{}, walk_end: {:error, {:failed, nil}}]

  @doc """
  Runs the session with `executable`, and stops everything it started when it ends.
  `env` is what `MonkeyPilot.Command` takes.
  """
  @spec run(AiTool.walk(), Path.t(), [{String.t(), String.t() | nil}]) :: AiTool.walk_end()
  def run(walk, executable, env) do
    {keeper, monitor, server, folder} = prepare(walk)
    config = Path.join(folder, "mcp.json")
    :ok = write_private!(config, Jason.encode!(config(server)))

    session =
      Command.reduce_lines(
        executable,
        arguments(walk, config),
        [env: env, cd: Path.join(folder, "empty")],
        %__MODULE__{report: walk.report},
        &read/2
      )

    _ = send(keeper, :clean_up)
    receive do: ({:DOWN, ^monitor, :process, ^keeper, _reason} -> session.walk_end)
  end

  # Not in the arguments, which every program on this computer can read.
  defp config(%{url: url, secret: secret}) do
    headers = %{Authorization: "Bearer #{secret}"}
    %{mcpServers: %{@server => %{type: "http", url: url, headers: headers}}}
  end

  defp arguments(walk, config) do
    tools = Enum.map_join(walk.tools, ",", &"mcp__#{@server}__#{&1.name}")

    # Nothing of the user's own setup. `--safe-mode` would turn off MonkeyPilot's tools too.
    ["-p", walk.task, "--model", "sonnet", "--system-prompt", walk.instructions] ++
      ["--tools", "", "--mcp-config", config, "--strict-mcp-config", "--allowedTools", tools] ++
      ["--permission-prompts", "none", "--max-budget-usd", "#{walk.usage_limit_usd}"] ++
      ["--output-format", "stream-json", "--verbose", "--include-partial-messages"] ++
      ["--setting-sources", "", "--settings", Jason.encode!(@settings)] ++
      ["--disable-slash-commands", "--no-chrome", "--no-session-persistence"]
  end

  # Starts the process that keeps the MCP server and the folder. It is not linked, so it
  # cleans up even after a caller that is killed, which is how a walk is stopped.
  defp prepare(walk) do
    caller = self()
    {keeper, monitor} = spawn_monitor(fn -> keep(walk, caller) end)

    receive do
      {^keeper, server, folder} -> {keeper, monitor, server, folder}
      {:DOWN, ^monitor, :process, ^keeper, reason} -> exit(reason)
    end
  end

  # sobelow_skip ["Traversal.FileModule"]
  defp keep(walk, caller) do
    monitor = Process.monitor(caller)
    server = McpServer.start_link(walk)
    folder = create_folder!()
    _ = send(caller, {self(), server, folder})

    :ok =
      receive do
        :clean_up -> :ok
        {:DOWN, ^monitor, :process, _pid, _reason} -> :ok
      end

    :ok = Supervisor.stop(server.process)
    _ = File.rm_rf(folder)
  end

  # The folder has the secret, so only the user may open it.
  # sobelow_skip ["Traversal.FileModule"]
  defp create_folder! do
    name = 16 |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)
    folder = Path.join(System.tmp_dir!(), "monkey_pilot-#{name}")
    :ok = File.mkdir!(folder)
    :ok = File.chmod!(folder, 0o700)
    :ok = File.mkdir!(Path.join(folder, "empty"))
    folder
  end

  # sobelow_skip ["Traversal.FileModule"]
  defp write_private!(path, contents) do
    :ok = File.write!(path, "")
    :ok = File.chmod!(path, 0o600)
    File.write!(path, contents)
  end

  # Reads one line of what Claude Code prints. It never raises, because a crash report
  # could log what the line holds.
  defp read(line, session) do
    case Jason.decode(line) do
      {:ok, %{"type" => "result"} = result} -> {:halt, finish(result, session)}
      {:ok, %{"type" => type} = event} -> {:cont, read_event(type, event, session)}
      _something_else -> {:cont, session}
    end
  end

  defp read_event("system", %{"subtype" => "init", "model" => model}, session)
       when is_binary(model) do
    _ = session.report.({:model, model})
    session
  end

  defp read_event("stream_event", %{"event" => event}, session) do
    case event do
      %{"type" => "message_start", "message" => %{"id" => id, "usage" => %{} = usage}} ->
        count(%{session | message: id}, usage)

      %{"type" => "message_delta", "usage" => %{} = usage} ->
        count(session, usage)

      _another ->
        session
    end
  end

  defp read_event(_type, _event, session), do: session

  # A message says how much it used so far, and later events of it may leave numbers out.
  defp count(%{message: id, messages: messages} = session, usage) do
    before = messages |> Map.values() |> Enum.map(&price/1) |> Enum.sum()
    messages = Map.update(messages, id, usage, &Map.merge(&1, usage))
    now = messages |> Map.values() |> Enum.map(&price/1) |> Enum.sum()
    _ = if now > before, do: session.report.({:usage_usd, now})
    %{session | messages: messages}
  end

  defp price(usage) do
    written = usage["cache_creation"]
    written = if is_map(written), do: written, else: %{}

    tokens(usage["input_tokens"]) * @input +
      tokens(written["ephemeral_5m_input_tokens"]) * @cache_write_5m +
      tokens(written["ephemeral_1h_input_tokens"]) * @cache_write_1h +
      tokens(usage["cache_read_input_tokens"]) * @cache_read +
      tokens(usage["output_tokens"]) * @output
  end

  defp tokens(count) when is_integer(count), do: count
  defp tokens(_none), do: 0

  defp finish(result, session) do
    total = result["total_cost_usd"]
    _ = if is_number(total), do: session.report.({:usage_usd, total / 1})
    %{session | walk_end: walk_end(result)}
  end

  defp walk_end(%{"subtype" => "error_max_budget_usd"}), do: {:error, :usage_limit}
  defp walk_end(%{"is_error" => false}), do: :ok

  defp walk_end(%{"result" => message}) when is_binary(message) and message != "",
    do: {:error, {:failed, String.slice(message, 0, @longest_message)}}

  defp walk_end(_result), do: {:error, {:failed, nil}}
end
