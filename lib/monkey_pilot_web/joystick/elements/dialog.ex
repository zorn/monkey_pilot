defmodule MonkeyPilotWeb.Joystick.Elements.Dialog do
  @moduledoc """
  A question over the whole window, which the user has to answer first.

  Render it only while it is open. It takes the focus, starting with its first
  button, so put "Cancel" first. It gives the focus back when it closes. The Escape
  key does the same as `on_cancel`.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :on_cancel, JS, required: true, doc: "What closes the dialog"

  slot :inner_block, required: true, doc: "The explanation, as paragraphs"
  slot :action, required: true, doc: "A button. The first one cancels"

  @spec dialog(Socket.assigns()) :: Rendered.t()
  def dialog(assigns) do
    ~H"""
    <div
      id={@id}
      class="joystick-veil"
      phx-mounted={JS.push_focus() |> JS.focus_first(to: "##{@id}-actions")}
      phx-remove={JS.pop_focus()}
      phx-window-keydown={@on_cancel}
      phx-key="escape"
    >
      <.focus_wrap
        id={"#{@id}-box"}
        class="joystick-dialog"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby={"#{@id}-title"}
      >
        <h2 id={"#{@id}-title"}>{@title}</h2>
        {render_slot(@inner_block)}
        <div id={"#{@id}-actions"} class="mt-2 flex flex-wrap items-center justify-end gap-2">
          {render_slot(@action)}
        </div>
      </.focus_wrap>
    </div>
    """
  end
end
