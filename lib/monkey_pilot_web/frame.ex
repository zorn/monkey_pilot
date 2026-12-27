defmodule MonkeyPilotWeb.Frame do
  @moduledoc """
  Loads what the app's frame shows around every screen, which is the list of
  target apps in the sidebar, each with its test plans. The list stays current
  while the screen is open.

  The router runs it before each screen mounts, and the screen passes the result
  on:

      <Layouts.app flash={@flash} target_apps={@target_apps}>

  Each entry has only what the sidebar shows, as `Joystick.sidebar` takes it. A
  screen that needs a target app itself asks `MonkeyPilot.TargetApps`.
  """

  import Phoenix.Component, only: [assign: 3]
  import Phoenix.LiveView, only: [attach_hook: 4, connected?: 1]

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilotWeb.TestPlanStatus
  alias Phoenix.LiveView.Socket

  @spec on_mount(:default, map() | :not_mounted_at_router, map(), Socket.t()) ::
          {:cont, Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    # Before the list is loaded, so that no change falls between the two.
    if connected?(socket) do
      :ok = TargetApps.subscribe()
      :ok = TestPlans.subscribe()
    end

    {:cont, socket |> load() |> attach_hook(:frame, :handle_info, &handle_info/2)}
  end

  # Halts, because a screen without a `handle_info/2` of its own would crash.
  defp handle_info({context, :changed}, socket) when context in [TargetApps, TestPlans],
    do: {:halt, load(socket)}

  defp handle_info(_message, socket), do: {:cont, socket}

  defp load(socket) do
    test_plans = Enum.group_by(TestPlans.list_test_plans(), & &1.target_app_id, &entry/1)

    target_apps =
      for %{id: id, name: name} <- TargetApps.list_target_apps() do
        %{id: id, name: name, test_plans: Map.get(test_plans, id, [])}
      end

    assign(socket, :target_apps, target_apps)
  end

  # There are no test runs yet, so no test plan has a last run.
  defp entry(test_plan) do
    %{
      id: test_plan.id,
      title: TestPlans.title(test_plan),
      status: TestPlanStatus.line(test_plan.text, nil)
    }
  end
end
