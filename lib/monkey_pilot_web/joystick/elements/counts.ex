defmodule MonkeyPilotWeb.Joystick.Elements.Counts do
  @moduledoc """
  A row of large numbers, each with what it counts.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  slot :item, required: true, doc: "What it counts" do
    attr :count, :integer, required: true
    attr :kind, :atom, values: [:met, :problem], doc: "Its color, when the number is not zero"
  end

  @spec counts(Socket.assigns()) :: Rendered.t()
  def counts(assigns) do
    ~H"""
    <p class="flex flex-wrap items-baseline gap-x-7 gap-y-2">
      <span :for={item <- @item}>
        <b class={["font-heading text-[34px]/[1.2] font-normal", color(item)]}>{item.count}</b>
        {render_slot(item)}
      </span>
    </p>
    """
  end

  defp color(%{count: 0}), do: nil
  defp color(%{kind: :met}), do: "text-met"
  defp color(%{kind: :problem}), do: "text-problem"
  defp color(_item), do: nil
end
