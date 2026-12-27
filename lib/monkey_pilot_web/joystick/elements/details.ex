defmodule MonkeyPilotWeb.Joystick.Elements.Details do
  @moduledoc """
  A list of facts, each with its name on the left.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  slot :item, required: true, doc: "One fact" do
    attr :label, :string, required: true
  end

  @spec details(Socket.assigns()) :: Rendered.t()
  def details(assigns) do
    ~H"""
    <dl>
      <div :for={item <- @item} class="grid grid-cols-[120px_1fr] gap-4 py-0.75">
        <dt class="text-text-quiet">{item.label}</dt>
        <dd>{render_slot(item)}</dd>
      </div>
    </dl>
    """
  end
end
