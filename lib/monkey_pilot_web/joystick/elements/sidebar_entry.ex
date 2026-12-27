defmodule MonkeyPilotWeb.Joystick.Elements.SidebarEntry do
  @moduledoc """
  One entry in the sidebar, which opens a screen.

  Without `navigate`, the entry stays in its place but is dimmed and does nothing.
  Use that for a screen that does not exist yet.

  The entry for the current screen keeps its gray-blue corner brackets. They turn
  yellow while the sidebar is the column with the keyboard focus. See
  `MonkeyPilotWeb.Joystick.Layouts.Window`.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :navigate, :string, default: nil, doc: "The path of the screen to open"
  attr :current, :boolean, default: false, doc: "Whether its screen is the one shown"
  attr :rest, :global

  slot :inner_block, required: true, doc: "The label"

  @spec sidebar_entry(Socket.assigns()) :: Rendered.t()
  def sidebar_entry(%{navigate: nil} = assigns) do
    ~H"""
    <a role="link" aria-disabled="true" class="joystick-entry" {@rest}>
      {render_slot(@inner_block)}
    </a>
    """
  end

  def sidebar_entry(assigns) do
    ~H"""
    <.link navigate={@navigate} aria-current={@current && "page"} class="joystick-entry" {@rest}>
      {render_slot(@inner_block)}
    </.link>
    """
  end
end
