defmodule MonkeyPilotWeb.Joystick.Elements.Card do
  @moduledoc """
  Something the user can start, with its button on the right.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :title, :string, required: true

  slot :inner_block, required: true, doc: "The explanation, as one paragraph"
  slot :action, required: true, doc: "The button"

  @spec card(Socket.assigns()) :: Rendered.t()
  def card(assigns) do
    ~H"""
    <div class="flex items-center gap-5 border-3 border-line bg-card py-3 pr-3.5 pl-4">
      <div class="flex-1">
        <h2 class="mb-0.75 text-[20px]">{@title}</h2>
        <p>{render_slot(@inner_block)}</p>
      </div>
      {render_slot(@action)}
    </div>
    """
  end
end
