defmodule MonkeyPilot.AppServer do
  @moduledoc """
  Serves MonkeyPilot's own screens to a real browser, with their real JavaScript.

  `start/0` serves them on a free port, from the data folder of the test that calls it.
  The app's own endpoint can't do that, because no test started it.
  """

  use Boundary, top_level?: true, deps: [], check: [out: false]

  use Phoenix.Endpoint, otp_app: :monkey_pilot

  @session [store: :cookie, key: "_monkey_pilot_test", signing_salt: "app server"]

  socket "/live", Phoenix.LiveView.Socket, websocket: [connect_info: [session: @session]]

  plug Plug.Static, at: "/", from: :monkey_pilot, only: MonkeyPilotWeb.static_paths()
  plug Plug.Parsers, parsers: [:urlencoded]
  plug Plug.Session, @session
  plug MonkeyPilotWeb.Router

  @doc "Starts the server under the test's supervisor, and returns its URL."
  @spec start() :: String.t()
  def start do
    :ok =
      Application.put_env(:monkey_pilot, __MODULE__,
        adapter: Bandit.PhoenixAdapter,
        check_origin: false,
        http: [ip: {127, 0, 0, 1}, port: 0],
        live_view: [signing_salt: "app server"],
        pubsub_server: MonkeyPilot.PubSub,
        secret_key_base: String.duplicate("a", 64),
        server: true,
        url: [host: "localhost"]
      )

    _ = ExUnit.Callbacks.start_supervised!(__MODULE__)
    {:ok, {_address, port}} = server_info(:http)
    "http://localhost:#{port}"
  end
end
