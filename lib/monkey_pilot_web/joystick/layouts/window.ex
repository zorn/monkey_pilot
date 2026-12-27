defmodule MonkeyPilotWeb.Joystick.Layouts.Window do
  @moduledoc """
  Everything inside the app's window: the sidebar on the left, the content on the
  right, and an optional column between them. The title bar is not part of it, because macOS draws that.

  It fills its parent, and each column scrolls on its own. Next to a middle column,
  the content has no padding and does not scroll as a whole, so that it can keep
  a bar in place around a part that scrolls.

  The window also decides which column shows the yellow brackets of the keyboard
  focus. Until something takes the focus, that is the last column before the
  content.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  slot :sidebar, required: true, doc: "The first column, a `Joystick.sidebar`"
  slot :column, doc: "The middle column, such as a `Joystick.plan_column`"
  slot :inner_block, required: true, doc: "The content of the screen"

  @spec window(Socket.assigns()) :: Rendered.t()
  def window(assigns) do
    ~H"""
    <div class="joystick-window">
      {render_slot(@sidebar)}
      {render_slot(@column)}
      <main class="joystick-content">{render_slot(@inner_block)}</main>
    </div>
    """
  end
end
