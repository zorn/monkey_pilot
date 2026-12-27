defmodule MonkeyPilotWeb.Frame do
  @moduledoc """
  Loads what the app's frame shows around every screen, which is the list of
  target apps in the sidebar. The list stays current while the screen is open.

  The router runs it before each screen mounts, and the screen passes the result
  on:

      <Layouts.app flash={@flash} target_apps={@target_apps}>
  """

  import Phoenix.Component, only: [assign: 3]
  import Phoenix.LiveView, only: [attach_hook: 4, connected?: 1]

  alias MonkeyPilot.TargetApps
  alias Phoenix.LiveView.Socket

  @spec on_mount(:default, map() | :not_mounted_at_router, map(), Socket.t()) ::
          {:cont, Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    # Before the list is loaded, so that no change falls between the two.
    if connected?(socket), do: TargetApps.subscribe()

    {:cont, socket |> load() |> attach_hook(:frame, :handle_info, &handle_info/2)}
  end

  # Halts, because a screen without a `handle_info/2` of its own would crash.
  defp handle_info({TargetApps, :changed}, socket), do: {:halt, load(socket)}
  defp handle_info(_message, socket), do: {:cont, socket}

  defp load(socket), do: assign(socket, :target_apps, TargetApps.list_target_apps())
end
