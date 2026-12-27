defmodule MonkeyPilot.TestTargetApp.Nested do
  @moduledoc false
  use Phoenix.LiveView

  @impl Phoenix.LiveView
  def render(assigns), do: ~H"<p>Connected: {to_string(connected?(@socket))}</p>"
end
