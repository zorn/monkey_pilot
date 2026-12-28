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
        <div class="flex max-w-[860px] flex-none flex-col gap-3.5" aria-live="polite">
          <.getting_ready
            :if={@run.state == :getting_ready}
            run={@run}
            target_app={@target_app}
            stopping={@stopping}
          />
          <.running
            :if={@run.state == :running}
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
      <.stop_button stopping={@stopping} />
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
  attr :stopping, :boolean, required: true

  defp running(assigns) do
    ~H"""
    <div class="flex items-start justify-between gap-3">
      <div>
        <h1>{gettext("Running now")}</h1>
        <p class="text-text-quiet">{TestRunText.subject(@run, @target_app.name)}</p>
        <%!-- It changes every second, which a screen reader should not read out. --%>
        <p class="mt-2" aria-live="off">
          <b>{gettext("Whole run:")}</b>
          {gettext("%{took}. It stops itself at %{limits}.",
            took: TestRunText.took(@run),
            limits: TestRunText.limits(TestRuns.limits())
          )}
        </p>
        <p class="mt-2 text-text-quiet">{gettext("You can leave this screen while it runs.")}</p>
      </div>
      <.stop_button stopping={@stopping} />
    </div>
    <Joystick.walk_progress
      steps={TestRuns.PlanOutline.parse(@run.test_plan_text).steps}
      current={@run.current_step}
      results={@run.expected_results}
    />
    <.section title={gettext("Findings so far")}>
      <p :if={@run.findings == []}>{gettext("None.")}</p>
      <p :for={finding <- @run.findings}>
        <b>{TestRunText.finding_type(finding)}</b> {finding.title}
      </p>
    </.section>
    """
  end

  attr :stopping, :boolean, required: true

  defp stop_button(assigns) do
    ~H"""
    <Joystick.button variant={:stop} disabled={@stopping} phx-click="stop">
      {if @stopping, do: gettext("Stopping"), else: gettext("Stop")}
    </Joystick.button>
    """
  end

  attr :title, :string, required: true
  slot :inner_block, required: true

  defp section(assigns) do
    ~H"""
    <h2 class="mt-1.5 border-t-3 border-line pt-3.5 text-[20px]">{@title}</h2>
    {render_slot(@inner_block)}
    """
  end

  attr :run, TestRuns.TestRun, required: true
  attr :target_app, TargetApps.TargetApp, required: true

  defp report(assigns) do
    ~H"""
    <div>
      <h1>{TestRunText.opening(@run)}</h1>
      <p class="text-text-quiet">{TestRunText.subject(@run, @target_app.name)}</p>
    </div>
    <.findings :if={@run.walk_started_at} run={@run} />
    <p :if={!@run.walk_started_at}>{TestRunText.nothing_tested(@run, @target_app.name)}</p>
    <p :if={!@run.walk_started_at && TestRunText.detail(@run)}>{TestRunText.detail(@run)}</p>
    <%= if @run.command do %>
      <h2>{gettext("What the command said")}</h2>
      <Joystick.output command={@run.command} text={@run.output || ""} />
    <% end %>
    <div :if={@run.state != :finished} class="flex flex-wrap items-center gap-2">
      <Joystick.button variant={:main} navigate={~p"/test-plans/#{@run.test_plan_id}/runs/new"}>
        {gettext("Try again")}
      </Joystick.button>
      <Joystick.button
        :if={@run.state == :failed and !@run.walk_started_at}
        navigate={~p"/target-apps/#{@target_app}"}
      >
        {gettext("Change commands")}
      </Joystick.button>
    </div>
    <.section title={gettext("Run details")}>
      <Joystick.details>
        <:item label={gettext("Started")}>{TestRunText.started(@run)}</:item>
        <:item label={gettext("Release")}>
          {TestRunText.release(@run)}. {TestRunText.uncommitted(@run.release_at_start)}
        </:item>
        <:item label={gettext("Repo")}>{TestRunText.repo_change(@run)}</:item>
        <:item :if={@run.walk_started_at} label={gettext("Took")}>{TestRunText.took(@run)}</:item>
        <:item :if={@run.viewport_width} label={gettext("Viewport")}>
          {@run.viewport_width} × {@run.viewport_height}
        </:item>
        <:item :if={@run.model} label={gettext("Model")}>{@run.model}</:item>
        <:item :if={@run.walk_started_at} label={gettext("Persona")}>{gettext("QA tester")}</:item>
      </Joystick.details>
    </.section>
    """
  end

  attr :run, TestRuns.TestRun, required: true

  # The parts of a report that only a walk fills.
  defp findings(assigns) do
    by_type = Enum.group_by(assigns.run.findings, & &1.type)

    assigns =
      assign(assigns,
        facts: TestRunText.facts(assigns.run),
        # A bug that broke an expected result matters more than one beside the plan.
        bugs: Enum.sort_by(by_type[:bug] || [], &(&1.expected_result == nil)),
        suggestions: by_type[:suggestion] || [],
        plan_corrections: by_type[:plan_correction] || []
      )

    ~H"""
    <Joystick.counts>
      <:item count={@facts.bugs} kind={:problem}>{ngettext("bug", "bugs", @facts.bugs)}</:item>
      <:item count={@facts.met} kind={:met}>{gettext("met")}</:item>
      <:item count={@facts.not_met} kind={:problem}>{gettext("not met")}</:item>
      <:item count={@facts.not_reached}>{gettext("not reached")}</:item>
    </Joystick.counts>
    <p :if={TestRunText.detail(@run)} class="wrap-anywhere">{TestRunText.detail(@run)}</p>
    <h2>{gettext("Bugs")}</h2>
    <p :if={@bugs == []}>{gettext("None found.")}</p>
    <Joystick.bug
      :for={bug <- @bugs}
      title={bug.title}
      mark_display={TestRunText.reproduction(bug)}
      expected={bug.expected}
      happened={bug.happened}
      steps_to_reproduce={bug.steps_to_reproduce}
      screenshots={screenshots(bug.action)}
    />
    <.section title={gettext("Expected results")}>
      <p :if={@run.expected_results == []}>{gettext("The test plan has none.")}</p>
      <Joystick.expected_results :if={@run.expected_results != []} results={@run.expected_results} />
    </.section>
    <.section title={gettext("Suggestions")}>
      <p :if={@suggestions == []}>{gettext("None.")}</p>
      <Joystick.note :for={finding <- @suggestions} title={finding.title}>
        {finding.happened}
      </Joystick.note>
    </.section>
    <.section title={gettext("Plan corrections")}>
      <p :if={@plan_corrections == []}>{gettext("None.")}</p>
      <Joystick.note :for={finding <- @plan_corrections} title={finding.title}>
        {finding.happened}
        <:action>
          <Joystick.button navigate={~p"/test-plans/#{@run.test_plan_id}"}>
            {gettext("Edit test plan")}
          </Joystick.button>
        </:action>
      </Joystick.note>
    </.section>
    """
  end

  defp screenshots(nil), do: []

  defp screenshots(action) do
    for {path, alt} <- [
          {action.before, gettext("Before the last action")},
          {action.after, gettext("After the last action")}
        ],
        path != nil,
        do: {"/" <> path, alt}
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
