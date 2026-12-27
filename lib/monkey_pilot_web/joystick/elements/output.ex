defmodule MonkeyPilotWeb.Joystick.Elements.Output do
  @moduledoc """
  A command, and what it said, as a terminal shows them.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :command, :string, required: true
  attr :text, :string, required: true

  @spec output(Socket.assigns()) :: Rendered.t()
  def output(assigns) do
    # The template must not add any space, because all of it shows.
    ~H"""
    <pre class="joystick-output" tabindex="0" phx-no-format>$ {@command}
    {@text}</pre>
    """
  end
end
