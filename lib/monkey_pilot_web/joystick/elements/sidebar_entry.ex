defmodule MonkeyPilotWeb.Joystick.Elements.SidebarEntry do
  @moduledoc """
  One entry in a list of screens at the side of the window, which opens its screen.

  Without `navigate`, the entry stays in its place but is dimmed and does nothing.
  Use that for a screen that does not exist yet.

  The entry for the current screen keeps its gray-blue corner brackets. They turn
  yellow while its column is the one with the keyboard focus. See
  `MonkeyPilotWeb.Joystick.Layouts.Window`.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :navigate, :string, default: nil, doc: "The path of the screen to open"
  attr :current, :boolean, default: false, doc: "Whether its screen is the one shown"

  attr :variant, :atom,
    default: :title,
    values: [:title, :small, :lines],
    doc: """
    `:small` is smaller and indented, for an entry below another one. `:lines` has several
    lines, one below the other
    """

  attr :ask_first, :boolean,
    default: false,
    doc: """
    Sends the event `leave` with the path as `to`, instead of opening the screen. Use
    it while the user has something unsaved
    """

  attr :rest, :global

  slot :inner_block, required: true, doc: "The label"

  @spec sidebar_entry(Socket.assigns()) :: Rendered.t()
  def sidebar_entry(%{navigate: nil} = assigns) do
    ~H"""
    <a role="link" aria-disabled="true" class={entry_class(@variant)} {@rest}>
      {render_slot(@inner_block)}
    </a>
    """
  end

  def sidebar_entry(%{ask_first: true} = assigns) do
    ~H"""
    <.link
      phx-click={JS.push_focus() |> JS.push("leave", value: %{to: @navigate})}
      aria-current={@current && "page"}
      class={entry_class(@variant)}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.link>
    """
  end

  def sidebar_entry(assigns) do
    ~H"""
    <.link
      navigate={@navigate}
      aria-current={@current && "page"}
      class={entry_class(@variant)}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.link>
    """
  end

  defp entry_class(:title), do: "joystick-entry"
  defp entry_class(:small), do: ["joystick-entry", "joystick-entry-small"]
  defp entry_class(:lines), do: ["joystick-entry", "joystick-entry-lines"]
end
