defmodule MonkeyPilot.AiTool.McpServer do
  @moduledoc false
  # The MCP server through which Claude Code reaches the tools of one walk, and nothing
  # else. Each walk has a server of its own, on a port of its own, which ends with it.
  #
  # Any program on this computer can open a connection to it, and so can a page in a
  # browser. So it answers only a request that has the secret of this walk. It keeps only a
  # hash of that secret, and it refuses a request that comes from a page.
  #
  # It speaks the part of MCP's Streamable HTTP transport that a server without a stream
  # needs: https://modelcontextprotocol.io/specification/2025-06-18/basic/transports

  @behaviour Plug

  import Plug.Conn

  alias MonkeyPilot.AiTool

  @protocol_version "2025-06-18"

  # Far more than any call of a tool needs.
  @longest_request 1_000_000

  # Nobody waits for the answers when a walk ends.
  @shutdown_ms 500

  @type t() :: %{process: pid(), url: String.t(), secret: String.t()}

  @doc "Starts a server for the tools of `walk`, linked to the caller."
  @spec start_link(AiTool.walk()) :: t()
  def start_link(walk) do
    secret = 32 |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)
    options = %{tools: walk.tools, call_tool: walk.call_tool, secret_hash: hash(secret)}

    {:ok, process} =
      Bandit.start_link(
        plug: {__MODULE__, options},
        ip: :loopback,
        port: 0,
        startup_log: false,
        thousand_island_options: [shutdown_timeout: @shutdown_ms]
      )

    {:ok, {_address, port}} = ThousandIsland.listener_info(process)
    %{process: process, url: "http://127.0.0.1:#{port}/mcp", secret: secret}
  end

  @impl Plug
  def init(options), do: options

  @impl Plug
  def call(conn, options) do
    cond do
      # Another host name can lead here only when a page made it do so.
      conn.host != "127.0.0.1" or get_req_header(conn, "origin") != [] ->
        send_resp(conn, 403, "")

      not secret?(conn, options.secret_hash) ->
        send_resp(conn, 401, "")

      conn.method != "POST" ->
        send_resp(conn, 405, "")

      true ->
        answer(conn, options)
    end
  end

  defp secret?(conn, secret_hash) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> secret] -> Plug.Crypto.secure_compare(hash(secret), secret_hash)
      _none -> false
    end
  end

  defp hash(secret), do: :crypto.hash(:sha256, secret)

  defp answer(conn, options) do
    with {:ok, body, conn} <- read_body(conn, length: @longest_request),
         {:ok, %{"method" => method} = message} when is_binary(method) <- Jason.decode(body) do
      answer(conn, message, options)
    else
      _unreadable -> send_resp(conn, 400, "")
    end
  end

  defp answer(conn, %{"id" => id, "method" => method} = message, options) do
    params = if is_map(message["params"]), do: message["params"], else: %{}

    answer =
      case handle(method, params, options) do
        {:ok, result} -> %{result: result}
        :error -> %{error: %{code: -32_601, message: "Method not found"}}
      end

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, Jason.encode!(Map.merge(answer, %{jsonrpc: "2.0", id: id})))
  end

  # A notification.
  defp answer(conn, _message, _options), do: send_resp(conn, 202, "")

  defp handle("initialize", params, _options) do
    {:ok,
     %{
       protocolVersion: params["protocolVersion"] || @protocol_version,
       capabilities: %{tools: %{}},
       serverInfo: %{name: "monkey_pilot", version: "1"}
     }}
  end

  defp handle("ping", _params, _options), do: {:ok, %{}}

  defp handle("tools/list", _params, %{tools: tools}) do
    {:ok,
     %{
       tools:
         for tool <- tools do
           %{name: tool.name, description: tool.description, inputSchema: tool.input_schema}
         end
     }}
  end

  defp handle("tools/call", %{"name" => name} = params, options) when is_binary(name) do
    case options.call_tool.(name, params["arguments"] || %{}) do
      {:ok, content} -> {:ok, %{isError: false, content: Enum.map(content, &content/1)}}
      {:error, message} -> {:ok, %{isError: true, content: [content({:text, message})]}}
    end
  end

  defp handle(_method, _params, _options), do: :error

  defp content({:text, text}), do: %{type: "text", text: text}

  defp content({:jpeg, image}),
    do: %{type: "image", data: Base.encode64(image), mimeType: "image/jpeg"}
end
