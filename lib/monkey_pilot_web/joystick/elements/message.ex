defmodule MonkeyPilotWeb.Joystick.Elements.Message do
  @moduledoc """
  Something the user should know about the screen, with an optional action on the
  right. For something that just happened, use a flash instead.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :kind, :atom, default: :info, values: [:info, :warn, :error]
  attr :title, :string, required: true
  attr :rest, :global

  slot :inner_block, required: true, doc: "The explanation, as one paragraph"
  slot :action, doc: "A button"

  @spec message(Socket.assigns()) :: Rendered.t()
  def message(assigns) do
    ~H"""
    <div class={["joystick-message", kind_class(@kind)]} {@rest}>
      <div>
        <h2 class="mb-1 text-[20px] leading-[1.15]">{@title}</h2>
        <p>{render_slot(@inner_block)}</p>
      </div>
      {render_slot(@action)}
    </div>
    """
  end

  defp kind_class(:info), do: nil
  defp kind_class(:warn), do: "joystick-message-warn"
  defp kind_class(:error), do: "joystick-message-error"
end
