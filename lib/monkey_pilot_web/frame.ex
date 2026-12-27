defmodule MonkeyPilotWeb.Frame do
  @moduledoc """
  Loads what the app's frame shows around every screen, which is the list of
  target apps in the sidebar.

  The router runs it before each screen mounts, and the screen passes the result
  on:

      <Layouts.app flash={@flash} target_apps={@target_apps}>
  """

  import Phoenix.Component, only: [assign: 3]

  alias MonkeyPilot.TargetApps
  alias Phoenix.LiveView.Socket

  @spec on_mount(:default, map() | :not_mounted_at_router, map(), Socket.t()) ::
          {:cont, Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    {:cont, assign(socket, :target_apps, TargetApps.list_target_apps())}
  end
end
