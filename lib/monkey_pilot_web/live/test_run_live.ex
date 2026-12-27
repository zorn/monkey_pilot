defmodule MonkeyPilotWeb.TestRunLive do
  @moduledoc """
  The screen of one test run. It shows how the run is going, and then its report.

  The run goes on in a process of its own, so the user can leave and come back.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.Frame
  alias MonkeyPilotWeb.PlanRuns
  alias MonkeyPilotWeb.TestRunText
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    run = TestRuns.get_test_run!(id)
    test_plan = TestPlans.get_test_plan!(run.test_plan_id)

    {:ok,
     socket
     |> assign(
       run: run,
       test_plan: test_plan,
       target_app: TargetApps.get_target_app!(test_plan.target_app_id),
       stopping: false,
       page_title: TestPlans.title(test_plan)
     )
     |> PlanRuns.assign_runs(test_plan)
     |> AiToolReadiness.check()
     |> Frame.on_change(&refresh/1)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      target_apps={@target_apps}
      current={{:test_plan, @test_plan.id}}
    >
      <:column>
        <PlanRuns.plan_column
          test_plan={@test_plan}
          runs={@runs}
          run_in_progress={@run_in_progress}
          target_apps={@target_apps}
          readiness={@readiness}
          current={{:run, @run.id}}
        />
      </:column>
      <div class="flex min-h-0 flex-1 flex-col overflow-auto px-7 py-5.5">
        <div class="flex max-w-[720px] flex-none flex-col gap-3.5" aria-live="polite">
          <.getting_ready
            :if={@run.state == :getting_ready}
            run={@run}
            target_app={@target_app}
            stopping={@stopping}
          />
          <.report :if={@run.ended_at} run={@run} target_app={@target_app} />
        </div>
      </div>
    </Layouts.app>
    """
  end

  attr :run, TestRuns.TestRun, required: true
  attr :target_app, TargetApps.TargetApp, required: true
  attr :stopping, :boolean, required: true

  defp getting_ready(assigns) do
    ~H"""
    <div class="flex items-start justify-between gap-3">
      <div>
        <h1>{gettext("Getting ready")}</h1>
        <p class="text-text-quiet">{TestRunText.subject(@run, @target_app.name)}</p>
      </div>
      <Joystick.button variant={:stop} disabled={@stopping} phx-click="stop">
        {if @stopping, do: gettext("Stopping"), else: gettext("Stop")}
      </Joystick.button>
    </div>
    <Joystick.preparation_steps
      name={@target_app.name}
      steps={Enum.map(@run.steps, &{&1.name, &1.status})}
      progress_display={Enum.find_value(@run.steps, &progress/1)}
    />
    <p class="text-text-quiet">
      {gettext("You can leave this screen while it runs. Leave the repo alone until the run ends.")}
    </p>
    """
  end

  defp progress(%{status: :now, percent: percent, item: item}) when percent != nil,
    do: gettext("%{item} %{percent}%", item: item, percent: percent)

  defp progress(_step), do: nil

  attr :run, TestRuns.TestRun, required: true
  attr :target_app, TargetApps.TargetApp, required: true

  defp report(assigns) do
    ~H"""
    <div>
      <h1>{TestRunText.headline(@run)}</h1>
      <p class="text-text-quiet">{TestRunText.subject(@run, @target_app.name)}</p>
    </div>
    <p>{TestRunText.nothing_tested(@run, @target_app.name)}</p>
    <p :if={detail = TestRunText.detail(@run)}>{detail}</p>
    <%= if @run.command do %>
      <h2>{gettext("What the command said")}</h2>
      <Joystick.output command={@run.command} text={@run.output || ""} />
    <% end %>
    <div class="flex flex-wrap items-center gap-2">
      <Joystick.button variant={:main} navigate={~p"/test-plans/#{@run.test_plan_id}/runs/new"}>
        {gettext("Try again")}
      </Joystick.button>
      <Joystick.button :if={@run.state == :failed} navigate={~p"/target-apps/#{@target_app}"}>
        {gettext("Change commands")}
      </Joystick.button>
    </div>
    <h2 class="mt-1.5 border-t-3 border-line pt-3.5 text-[20px]">{gettext("Run details")}</h2>
    <Joystick.details>
      <:item label={gettext("Started")}>{TestRunText.started(@run)}</:item>
      <:item label={gettext("Release")}>
        {TestRunText.release(@run)}. {TestRunText.uncommitted(@run.release_at_start)}
      </:item>
      <:item label={gettext("Repo")}>{TestRunText.repo_change(@run)}</:item>
    </Joystick.details>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("stop", _params, socket) do
    :ok = TestRuns.stop(socket.assigns.run)
    {:noreply, assign(socket, :stopping, true)}
  end

  defp refresh(%{assigns: %{target_app: before, test_plan: test_plan, run: run}} = socket) do
    target_app = TargetApps.get_target_app(before.id)
    test_plan = TestPlans.get_test_plan(test_plan.id)

    cond do
      target_app == nil ->
        Frame.leave_removed(socket, before)

      test_plan == nil ->
        Frame.leave_deleted(socket, target_app)

      true ->
        socket
        |> assign(target_app: target_app, test_plan: test_plan)
        |> assign(:run, TestRuns.get_test_run(run.id) || run)
        |> PlanRuns.assign_runs(test_plan)
    end
  end
end
