defmodule MonkeyPilotWeb.Joystick.Elements.Dialog do
  @moduledoc """
  A question that the user has to answer before anything else.

  It covers the whole window and keeps the keyboard focus inside. The focus starts
  on the main button, or on the first button when there is none. Escape does what
  `on_cancel` says.

  To give the focus back afterward, the button that opens the dialog calls
  `JS.push_focus()` first:

      <Joystick.button phx-click={JS.push_focus() |> JS.push("ask_delete")}>
  """

  use Phoenix.Component

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :title, :string, required: true, doc: "The question"
  attr :on_cancel, JS, required: true, doc: "What the answer that changes nothing does"

  attr :alert, :boolean,
    default: false,
    doc: "Whether an answer erases something, so that a screen reader reads it all at once"

  slot :inner_block, required: true, doc: "What each answer means"
  slot :actions, required: true, doc: "The buttons"

  @spec dialog(Socket.assigns()) :: Rendered.t()
  def dialog(assigns) do
    ~H"""
    <div class="joystick-veil" phx-remove={JS.pop_focus()}>
      <.focus_wrap
        id={@id}
        role={if @alert, do: "alertdialog", else: "dialog"}
        aria-modal="true"
        aria-labelledby={"#{@id}-title"}
        class="joystick-dialog"
        phx-mounted={JS.focus(to: {:inner, ".joystick-button-main"})}
        phx-window-keydown={@on_cancel}
        phx-key="Escape"
      >
        <h2 id={"#{@id}-title"}>{@title}</h2>
        {render_slot(@inner_block)}
        <div class="mt-2 flex flex-wrap items-center justify-end gap-2">{render_slot(@actions)}</div>
      </.focus_wrap>
    </div>
    """
  end
end
