defmodule MonkeyPilot.TestTargetApp.Layout do
  @moduledoc false
  use Phoenix.Component

  @spec root(map()) :: Phoenix.LiveView.Rendered.t()
  def root(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <title>Test target app</title>
        <.scripts />
      </head>
      <body>{@inner_content}</body>
    </html>
    """
  end

  @spec scripts(map()) :: Phoenix.LiveView.Rendered.t()
  def scripts(assigns) do
    ~H"""
    <script src="/phoenix/phoenix.min.js">
    </script>
    <script src="/live_view/phoenix_live_view.min.js">
    </script>
    <script>
      addEventListener("DOMContentLoaded", () =>
        new LiveView.LiveSocket("/live", Phoenix.Socket).connect())
    </script>
    """
  end
end
