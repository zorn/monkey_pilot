defmodule MonkeyPilotWeb.Frame do
  @moduledoc """
  Loads what the app's frame shows around every screen, which is the list of
  target apps in the sidebar, each with its test plans. The list stays current
  while the screen is open. It also assigns the test run in progress, or `nil`, as
  `:run_in_progress`.

  The router runs it before each screen mounts, and the screen passes the result
  on:

      <Layouts.app flash={@flash} target_apps={@target_apps}>

  Each entry has only what the sidebar shows, as `Joystick.sidebar` takes it. A
  screen that needs a target app itself asks `MonkeyPilot.TargetApps`.

  A screen that shows more about a target app or a test plan keeps that current with
  `on_change/2`.
  """

  use MonkeyPilotWeb, :verified_routes
  use Gettext, backend: MonkeyPilotWeb.Gettext

  import Phoenix.Component, only: [assign: 3]

  import Phoenix.LiveView,
    only: [attach_hook: 4, connected?: 1, push_navigate: 2, put_flash: 3, put_private: 3]

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilotWeb.TestPlanStatus
  alias MonkeyPilotWeb.TestRunText
  alias Phoenix.LiveView.Socket

  @tick_ms 1_000

  @spec on_mount(:default, map() | :not_mounted_at_router, map(), Socket.t()) ::
          {:cont, Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    # Before the list is loaded, so that no change falls between the two.
    _ =
      if connected?(socket) do
        :ok = TargetApps.subscribe()
        :ok = TestPlans.subscribe()
        :ok = TestRuns.subscribe()
      end

    {:cont, socket |> load() |> attach_hook(:frame, :handle_info, &handle_info/2)}
  end

  @doc """
  Calls `refresh` with the socket after each change to the target apps, the test plans, or
  the test runs, in this window or another one. The screen calls this once, when it mounts.
  """
  @spec on_change(Socket.t(), (Socket.t() -> Socket.t())) :: Socket.t()
  def on_change(socket, refresh), do: put_private(socket, :frame_refresh, refresh)

  @doc "Opens the first screen, because `target_app` is gone, and says so."
  @spec leave_removed(Socket.t(), TargetApps.TargetApp.t()) :: Socket.t()
  def leave_removed(socket, target_app) do
    socket
    |> put_flash(:info, gettext("%{name} was removed from MonkeyPilot.", name: target_app.name))
    # Going back would lead to a screen that is gone.
    |> push_navigate(to: ~p"/", replace: true)
  end

  @doc "Opens the screen of `target_app`, because its test plan is gone, and says so."
  @spec leave_deleted(Socket.t(), TargetApps.TargetApp.t()) :: Socket.t()
  def leave_deleted(socket, target_app) do
    socket
    |> put_flash(:info, gettext("The test plan was deleted."))
    |> push_navigate(to: ~p"/target-apps/#{target_app}", replace: true)
  end

  # Halts, because a screen without a `handle_info/2` of its own would crash.
  defp handle_info({context, :changed}, socket)
       when context in [TargetApps, TestPlans, TestRuns] do
    refresh = Map.get(socket.private, :frame_refresh, & &1)
    {:halt, socket |> load() |> refresh.()}
  end

  # The clock of a walk goes on without a change to it.
  defp handle_info({__MODULE__, :tick}, socket) do
    refresh = Map.get(socket.private, :frame_refresh, & &1)
    {:halt, socket |> put_private(:frame_ticking, false) |> load() |> refresh.()}
  end

  defp handle_info(_message, socket), do: {:cont, socket}

  defp load(socket) do
    last_runs = TestRuns.last_test_runs()

    test_plans =
      Enum.group_by(TestPlans.list_test_plans(), & &1.target_app_id, &entry(&1, last_runs))

    target_apps =
      for %{id: id, name: name} <- TargetApps.list_target_apps() do
        %{id: id, name: name, test_plans: Map.get(test_plans, id, [])}
      end

    socket
    |> assign(:target_apps, target_apps)
    |> assign(:run_in_progress, TestRuns.in_progress())
    |> tick()
  end

  defp tick(%{assigns: %{run_in_progress: %{state: :running}}} = socket) do
    if connected?(socket) and not Map.get(socket.private, :frame_ticking, false) do
      _timer = Process.send_after(self(), {__MODULE__, :tick}, @tick_ms)
      put_private(socket, :frame_ticking, true)
    else
      socket
    end
  end

  defp tick(socket), do: socket

  defp entry(test_plan, last_runs) do
    last_run = last_runs[test_plan.id]

    %{
      id: test_plan.id,
      title: TestPlans.title(test_plan),
      status: TestPlanStatus.line(test_plan.text, last_run && TestRunText.facts(last_run))
    }
  end
end
