defmodule MonkeyPilot.TestTargetApp do
  @moduledoc """
  A small web app to point the real browser at. It has LiveView pages, plain pages,
  and links that lead out of it.

  `start/1` serves it on a free port of its own.
  """

  use Boundary, top_level?: true, deps: [], check: [out: false]

  defmodule Page do
    @moduledoc false
    use Phoenix.LiveView

    @impl Phoenix.LiveView
    def mount(_params, _session, socket) do
      if connected?(socket), do: Process.send_after(self(), :late, 1_500)
      {:ok, assign(socket, saved: nil, keys: [], late?: false, count: 0)}
    end

    @impl Phoenix.LiveView
    def handle_params(_params, _uri, socket), do: {:noreply, socket}

    @impl Phoenix.LiveView
    def handle_event("save", params, socket), do: {:noreply, assign(socket, saved: params)}
    def handle_event("key", %{"key" => key}, socket), do: {:noreply, assign(socket, keys: [key])}

    # Slower than the pause between the two times that a page must be settled.
    def handle_event("slow", _params, socket) do
      Process.sleep(700)
      {:noreply, assign(socket, count: socket.assigns.count + 1)}
    end

    def handle_event("slow_leave", _params, socket) do
      Process.sleep(300)
      {:noreply, push_navigate(socket, to: "/other")}
    end

    @impl Phoenix.LiveView
    def handle_info(:late, socket), do: {:noreply, assign(socket, late?: true)}

    @impl Phoenix.LiveView
    def render(assigns) do
      ~H"""
      <h1>{if @live_action == :other, do: "Other page", else: "Test page"}</h1>
      <form :if={@live_action == :home} id="form" phx-submit="save">
        <label>Title <input type="text" name="title" /></label>
        <label>
          Color
          <select name="color">
            <option value="r">Red</option>
            <option value="g">Green</option>
          </select>
        </label>
        <button>Save</button>
      </form>
      <p :if={@saved}>Saved {@saved["title"]} in {@saved["color"]}</p>
      <p>Count {@count}</p>
      <p :if={@late?}>Late news</p>
      <button phx-click="slow">Slow</button>
      <button phx-click="slow_leave">Slow leave</button>
      <.link navigate="/other">Other</.link>
      <a href="/plain">Plain</a>
      """
    end
  end

  defmodule Nested do
    @moduledoc false
    use Phoenix.LiveView

    @impl Phoenix.LiveView
    def render(assigns), do: ~H"<p>Connected: {to_string(connected?(@socket))}</p>"
  end

  defmodule Plain do
    @moduledoc false
    use Phoenix.Controller, formats: []
    import Phoenix.Component, only: [sigil_H: 2, live_render: 2]

    @spec plain(Plug.Conn.t(), map()) :: Plug.Conn.t()
    def plain(conn, _params) do
      html(conn, """
      <title>Plain page</title>
      <h1>Plain page</h1>
      <button onclick="console.error('Broken on purpose')">Log</button>
      <button onclick="console.warn('Only a warning')">Warn</button>
      <button onclick="setTimeout(() => { throw new Error('Thrown on purpose') })">Throw</button>
      <button onclick="fetch('/missing')">Fetch</button>
      <button onclick="while (true) {}">Hang</button>
      <button onclick="this.textContent = confirm('Are you sure?') ? 'Deleted' : 'Kept'">Delete</button>
      <button disabled>Disabled</button>
      <p style="margin-top: 2000px">Far down</p>
      <button id="low" onclick="this.textContent = 'Clicked'">Low</button>
      <a href="http://outside.invalid/page">Outside</a>
      <a href="http://outside.invalid/tab" target="_blank">Outside tab</a>
      <a href="/redirect">Redirect outside</a>
      <a href="/other" target="_blank">New tab</a>
      """)
    end

    @spec framed(Plug.Conn.t(), map()) :: Plug.Conn.t()
    def framed(conn, _params) do
      html(conn, ~s(<iframe src="http://127.0.0.1:#{conn.port}/plain"></iframe>))
    end

    @spec redirect_outside(Plug.Conn.t(), map()) :: Plug.Conn.t()
    def redirect_outside(conn, _params) do
      # The same server under another name, so no request leaves this computer.
      redirect(conn, external: "http://127.0.0.1:#{conn.port}/plain")
    end

    @spec nested(Plug.Conn.t(), map()) :: Plug.Conn.t()
    def nested(conn, _params) do
      assigns = %{conn: conn}

      conn
      |> put_root_layout(false)
      |> html(
        Phoenix.HTML.Safe.to_iodata(~H"""
        <MonkeyPilot.TestTargetApp.Layout.scripts />
        {live_render(@conn, MonkeyPilot.TestTargetApp.Nested)}
        """)
      )
    end

    @spec storage(Plug.Conn.t(), map()) :: Plug.Conn.t()
    def storage(conn, _params) do
      html(conn, """
      <p id="visits"></p>
      <script>
        localStorage.visits = Number(localStorage.visits || 0) + 1;
        visits.textContent = `Visits ${localStorage.visits}, window ${innerWidth} x ${innerHeight}`;
      </script>
      """)
    end
  end

  defmodule Layout do
    @moduledoc false
    use Phoenix.Component

    @spec root(map()) :: Phoenix.LiveView.Rendered.t()
    def root(assigns) do
      ~H"""
      <!DOCTYPE html>
      <html lang="en">
        <head>
          <title>Test target app</title>
          <.scripts />
        </head>
        <body>{@inner_content}</body>
      </html>
      """
    end

    @spec scripts(map()) :: Phoenix.LiveView.Rendered.t()
    def scripts(assigns) do
      ~H"""
      <script src="/phoenix/phoenix.min.js">
      </script>
      <script src="/live_view/phoenix_live_view.min.js">
      </script>
      <script>
        addEventListener("DOMContentLoaded", () =>
          new LiveView.LiveSocket("/live", Phoenix.Socket).connect())
      </script>
      """
    end
  end

  defmodule Router do
    @moduledoc false
    use Phoenix.Router, helpers: false
    import Phoenix.LiveView.Router

    pipeline :browser do
      plug :fetch_session
      plug :put_root_layout, html: {MonkeyPilot.TestTargetApp.Layout, :root}
    end

    scope "/" do
      pipe_through :browser

      live_session :default do
        live "/", Page, :home
        live "/other", Page, :other
      end

      get "/plain", Plain, :plain
      get "/redirect", Plain, :redirect_outside
      get "/framed", Plain, :framed
      get "/nested", Plain, :nested
      get "/storage", Plain, :storage
    end
  end

  defmodule Endpoint do
    @moduledoc false
    use Phoenix.Endpoint, otp_app: :monkey_pilot

    @session [store: :cookie, key: "_test_target_app", signing_salt: "test target"]

    socket "/live", Phoenix.LiveView.Socket

    plug Plug.Static, at: "/phoenix", from: {:phoenix, "priv/static"}
    plug Plug.Static, at: "/live_view", from: {:phoenix_live_view, "priv/static"}
    plug Plug.Session, @session
    plug MonkeyPilot.TestTargetApp.Router
  end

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
