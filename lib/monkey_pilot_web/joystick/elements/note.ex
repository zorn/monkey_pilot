defmodule MonkeyPilotWeb.Joystick.Elements.Note do
  @moduledoc """
  A short text on a card, with what the user can do about it beside it.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :title, :string, required: true
  slot :inner_block, doc: "More about it"
  slot :action, doc: "A button"

  @spec note(Socket.assigns()) :: Rendered.t()
  def note(assigns) do
    ~H"""
    <div class="flex items-center gap-2.5 border-3 border-line bg-card py-2 pr-2.5 pl-4">
      <div class="flex-1 wrap-anywhere">
        <p><b>{@title}</b></p>
        <p :if={@inner_block != []}>{render_slot(@inner_block)}</p>
      </div>
      {render_slot(@action)}
    </div>
    """
  end
end
