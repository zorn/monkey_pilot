defmodule MonkeyPilot.TestTargetApp do
  @moduledoc """
  A small web app to point the real browser at. It has LiveView pages, plain pages,
  and links that lead out of it.

  `start/0` serves it on a free port of its own. A test that calls `subscribe/0` hears from
  the page, and `send_news/0` changes the page while nobody touches it.
  """

  use Boundary, top_level?: true, deps: [], check: [out: false]

  alias MonkeyPilot.TestTargetApp.Endpoint

  @doc "Sends the caller `:hanging` just before a page hangs."
  @spec subscribe() :: :ok
  def subscribe, do: Phoenix.PubSub.subscribe(MonkeyPilot.PubSub, "test_target_app")

  @doc "Shows the late news on every open page."
  @spec send_news() :: :ok
  def send_news, do: tell(:news)

  @doc false
  @spec tell(atom()) :: :ok
  def tell(message),
    do: Phoenix.PubSub.broadcast(MonkeyPilot.PubSub, "test_target_app", message)

  @doc "Starts the app under the test's supervisor, and returns its URL."
  @spec start() :: String.t()
  def start do
    # Phoenix warns about an endpoint without any config of its own.
    :ok =
      Application.put_env(:monkey_pilot, Endpoint,
        adapter: Bandit.PhoenixAdapter,
        check_origin: false,
        http: [ip: {127, 0, 0, 1}, port: 0],
        live_view: [signing_salt: "test target"],
        pubsub_server: MonkeyPilot.PubSub,
        render_errors: [formats: [html: MonkeyPilotWeb.ErrorHTML], layout: false],
        secret_key_base: String.duplicate("a", 64),
        server: true,
        url: [host: "localhost"]
      )

    _ = ExUnit.Callbacks.start_supervised!(Endpoint)
    {:ok, {_address, port}} = Endpoint.server_info(:http)
    "http://localhost:#{port}"
  end
end
