defmodule MonkeyPilot.TestTargetApp.Page do
  @moduledoc false
  use Phoenix.LiveView

  @impl Phoenix.LiveView
  def mount(_params, _session, socket) do
    if connected?(socket), do: MonkeyPilot.TestTargetApp.subscribe()
    {:ok, assign(socket, saved: nil, late?: false, count: 0)}
  end

  @impl Phoenix.LiveView
  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  @impl Phoenix.LiveView
  def handle_event("save", params, socket), do: {:noreply, assign(socket, saved: params)}
  def handle_event("change", _params, socket), do: {:noreply, socket}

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
  def handle_info(:news, socket), do: {:noreply, assign(socket, late?: true)}
  def handle_info(:hanging, socket), do: {:noreply, socket}

  @impl Phoenix.LiveView
  def render(assigns) do
    ~H"""
    <h1>{if @live_action == :other, do: "Other page", else: "Test page"}</h1>
    <form :if={@live_action == :home} id="form" phx-change="change" phx-submit="save">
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
