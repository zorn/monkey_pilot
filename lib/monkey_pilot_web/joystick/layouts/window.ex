defmodule MonkeyPilotWeb.Joystick.Layouts.Window do
  @moduledoc """
  Everything inside the app's window: the sidebar on the left, and the content
  beside it. The title bar is not part of it, because macOS draws that.

  It fills its parent, and each column scrolls on its own.

  The window also decides which column shows the yellow brackets of the keyboard
  focus. That is the sidebar, until something in the content takes the focus.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  slot :sidebar, required: true, doc: "The first column, a `Joystick.sidebar`"
  slot :inner_block, required: true, doc: "The content of the screen"

  @spec window(Socket.assigns()) :: Rendered.t()
  def window(assigns) do
    ~H"""
    <div class="joystick-window">
      {render_slot(@sidebar)}
      <main class="joystick-content">{render_slot(@inner_block)}</main>
    </div>
    """
  end
end
