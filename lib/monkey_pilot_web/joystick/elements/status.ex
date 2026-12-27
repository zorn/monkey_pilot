defmodule MonkeyPilotWeb.Joystick.Elements.Status do
  @moduledoc """
  How something is doing, in a few words with a mark in front.

  The words carry the meaning. The mark and its color only repeat it.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :kind, :atom,
    required: true,
    values: [:never, :now, :met, :problem, :stopped],
    doc: "The mark: nothing to show yet, going on now, all good, something wrong, or cut short"

  slot :inner_block, required: true, doc: "The words"

  @spec status(Socket.assigns()) :: Rendered.t()
  def status(assigns) do
    ~H"""
    <span class="joystick-status" data-kind={@kind}>{render_slot(@inner_block)}</span>
    """
  end
end
