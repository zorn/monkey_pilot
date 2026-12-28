defmodule MonkeyPilot.TestTargetApp.Plain do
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
    <button onclick="tellHanging(); while (true) {}">Hang</button>
    <script>
      // Waits for the answer, so the page hangs right after the test knows.
      const tellHanging = () => {
        const request = new XMLHttpRequest()
        request.open("GET", "/hanging", false)
        request.send()
      }
    </script>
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

  @spec hanging(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def hanging(conn, _params) do
    :ok = MonkeyPilot.TestTargetApp.tell(:hanging)
    text(conn, "")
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
