defmodule MonkeyPilotWeb.Joystick.Elements.Status do
  @moduledoc """
  How something is going, in words. The mark and the color only repeat the words, so
  that nobody has to tell colors apart to read it.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :kind, :atom,
    required: true,
    values: [:waiting, :now, :met, :problem, :stopped],
    doc: "`:waiting` is for what did not happen yet, and `:met` for what went well"

  slot :inner_block, required: true, doc: "The status, such as \"Done\""

  @spec status(Socket.assigns()) :: Rendered.t()
  def status(assigns) do
    ~H"""
    <span class={["joystick-status", "joystick-status-#{@kind}"]}>{render_slot(@inner_block)}</span>
    """
  end
end
