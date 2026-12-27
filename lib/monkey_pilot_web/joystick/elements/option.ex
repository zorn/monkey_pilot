defmodule MonkeyPilotWeb.Joystick.Elements.Option do
  @moduledoc """
  One choice out of several, as a card with a radio button.

  Give every option of a group the same `name`, and put them next to each other in
  an element with `role="radiogroup"`. Neighbors then share the line between them.

  Whatever goes inside sits below the description. It is not part of the label, so
  the user can select its text.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :name, :string, required: true, doc: "The name that the group shares"
  attr :value, :string, required: true
  attr :label, :string, required: true
  attr :description, :string, required: true, doc: "One line below the label"
  attr :checked, :boolean, default: false
  attr :disabled, :boolean, default: false

  slot :inner_block, doc: "More about the option, such as what to do next"

  @spec option(Socket.assigns()) :: Rendered.t()
  def option(assigns) do
    ~H"""
    <div class="joystick-option">
      <input
        type="radio"
        id={@id}
        name={@name}
        value={@value}
        checked={@checked}
        disabled={@disabled}
      />
      <div class="min-w-0 flex-1">
        <label for={@id}>
          <span class="block font-heading text-[20px] leading-[1.1]">{@label}</span>
          <span class="mt-1 block" aria-live="polite">{@description}</span>
        </label>
        <div :if={@inner_block != []} class="mt-3">{render_slot(@inner_block)}</div>
      </div>
    </div>
    """
  end
end
