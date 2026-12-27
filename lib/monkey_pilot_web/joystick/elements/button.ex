defmodule MonkeyPilotWeb.Joystick.Elements.Button do
  @moduledoc """
  A button that stands up from the page, and goes down when pressed.

  Pass `navigate` when the action opens another screen. It then renders a real
  link with the same look. A link can't be disabled, so a disabled button always
  renders as a `<button>`.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :variant, :atom,
    default: :plain,
    values: [:plain, :main, :stop],
    doc: """
    `:main` is the screen's main action. `:stop` stops a run or confirms that
    something gets erased. The button that only opens that question is `:plain`.
    """

  attr :type, :string,
    default: "button",
    doc: ~s(The `type` attribute. The default never submits a form by accident)

  attr :navigate, :string, default: nil, doc: "The path to open, when the button is a link"
  attr :disabled, :boolean, default: false
  attr :rest, :global, include: ~w(form name value)

  slot :inner_block, required: true, doc: "The label"

  @spec button(Socket.assigns()) :: Rendered.t()
  def button(%{navigate: path, disabled: false} = assigns) when is_binary(path) do
    ~H"""
    <.link navigate={@navigate} class={["joystick-button", variant_class(@variant)]} {@rest}>
      {render_slot(@inner_block)}
    </.link>
    """
  end

  def button(assigns) do
    ~H"""
    <button
      type={@type}
      disabled={@disabled}
      class={["joystick-button", variant_class(@variant)]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  defp variant_class(:plain), do: nil
  defp variant_class(:main), do: "joystick-button-main"
  defp variant_class(:stop), do: "joystick-button-stop"
end
