defmodule MonkeyPilotWeb.Frame do
  @moduledoc """
  Loads what the app's frame shows around every screen, which is the list of
  target apps in the sidebar. The list stays current while the screen is open.

  The router runs it before each screen mounts, and the screen passes the result
  on:

      <Layouts.app flash={@flash} target_apps={@target_apps}>

  A screen that shows more about a target app than its name keeps that current with
  `on_change/2`.
  """

  import Phoenix.Component, only: [assign: 3]
  import Phoenix.LiveView, only: [attach_hook: 4, connected?: 1, put_private: 3]

  alias MonkeyPilot.TargetApps
  alias Phoenix.LiveView.Socket

  @spec on_mount(:default, map() | :not_mounted_at_router, map(), Socket.t()) ::
          {:cont, Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    # Before the list is loaded, so that no change falls between the two.
    if connected?(socket), do: TargetApps.subscribe()

    {:cont, socket |> load() |> attach_hook(:frame, :handle_info, &handle_info/2)}
  end

  @doc """
  Calls `refresh` with the socket after each change to the target apps, in this window
  or another one. The screen calls this once, when it mounts.
  """
  @spec on_change(Socket.t(), (Socket.t() -> Socket.t())) :: Socket.t()
  def on_change(socket, refresh), do: put_private(socket, :frame_refresh, refresh)

  # Halts, because a screen without a `handle_info/2` of its own would crash.
  defp handle_info({TargetApps, :changed}, socket) do
    refresh = Map.get(socket.private, :frame_refresh, & &1)
    {:halt, socket |> load() |> refresh.()}
  end

  defp handle_info(_message, socket), do: {:cont, socket}

  defp load(socket), do: assign(socket, :target_apps, TargetApps.list_target_apps())
end
