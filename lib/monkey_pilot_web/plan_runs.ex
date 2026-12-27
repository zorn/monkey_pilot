defmodule MonkeyPilotWeb.PlanRuns do
  @moduledoc """
  The plan column with the test runs of one test plan, for every screen that has it.

  The screen assigns the runs with `assign_runs/2`, when it mounts and after each change,
  and checks the AI tool with `MonkeyPilotWeb.AiToolReadiness.check/1`.
  """
  use MonkeyPilotWeb, :html

  alias MonkeyPilot.TestPlans.TestPlan
  alias MonkeyPilot.TestRuns
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.TestRunText
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @doc "Assigns the test runs of `test_plan` as `:runs`, newest first."
  @spec assign_runs(Socket.t(), TestPlan.t()) :: Socket.t()
  def assign_runs(socket, test_plan) do
    assign(socket, :runs, TestRuns.list_test_runs(test_plan.id))
  end

  attr :test_plan, TestPlan, required: true
  attr :runs, :list, required: true

  attr :run_in_progress, :any,
    required: true,
    doc: "The `TestRun` or `nil` that `MonkeyPilotWeb.Frame` assigns"

  attr :target_apps, :list, required: true, doc: "What `MonkeyPilotWeb.Frame` assigns"
  attr :readiness, :any, required: true, doc: "What `MonkeyPilotWeb.AiToolReadiness` assigns"
  attr :current, :any, required: true, doc: "As `Joystick.plan_column` takes it"
  attr :unsaved, :boolean, default: false
  attr :deleted, :boolean, default: false, doc: "Whether the test plan is gone"

  @spec plan_column(Socket.assigns()) :: Rendered.t()
  def plan_column(assigns) do
    ai_tool_missing? = AiToolReadiness.needs_setup?(AiToolReadiness.state(assigns.readiness))

    assigns =
      assign(assigns,
        ai_tool_missing?: ai_tool_missing?,
        can_run?:
          not (assigns.unsaved or assigns.deleted or ai_tool_missing?) and
            assigns.run_in_progress == nil,
        edited?: edited?(assigns)
      )

    ~H"""
    <Joystick.plan_column
      test_plan_path={if !@deleted, do: ~p"/test-plans/#{@test_plan}"}
      run_path={if @can_run?, do: ~p"/test-plans/#{@test_plan}/runs/new"}
      runs={Enum.map(@runs, &entry/1)}
      current={@current}
      ask_first={@unsaved}
    >
      <:note :if={@unsaved and !@deleted}>
        {gettext("Save or cancel your edit to run this plan.")}
      </:note>
      <:note :if={@edited?}>
        {gettext("You edited this plan, so it needs a rerun. These runs are from before your edit.")}
      </:note>
      <:note :if={other_plan?(@run_in_progress, @test_plan)}>
        {gettext("MonkeyPilot is running \"%{title}\". Only one run happens at a time.",
          title: title(@target_apps, @run_in_progress.test_plan_id)
        )}
      </:note>
      <:note :if={@ai_tool_missing? and !@deleted}>
        <.link {setup_link(@unsaved)} class="underline underline-offset-3">{gettext(
          "Set up your AI tool"
        )}</.link> {gettext("to run this plan.")}
      </:note>
    </Joystick.plan_column>
    """
  end

  # As the entries of the column, it asks first while there is an unsaved edit.
  defp setup_link(true) do
    %{"phx-click": JS.push(JS.push_focus(), "leave", value: %{to: ~p"/settings/ai-tool"})}
  end

  defp setup_link(false), do: %{navigate: ~p"/settings/ai-tool"}

  defp edited?(%{runs: [last | _], test_plan: test_plan, unsaved: false}),
    do: last.ended_at != nil and last.test_plan_text != test_plan.text

  defp edited?(_assigns), do: false

  defp other_plan?(run, test_plan), do: run != nil and run.test_plan_id != test_plan.id

  defp title(target_apps, test_plan_id) do
    Enum.find_value(target_apps, "", fn %{test_plans: test_plans} ->
      Enum.find_value(test_plans, &(&1.id == test_plan_id && &1.title))
    end)
  end

  defp entry(run) do
    %{
      id: run.id,
      path: ~p"/test-runs/#{run}",
      title_display: if(run.ended_at, do: TestRunText.started(run), else: gettext("Running now")),
      status: TestRunText.status(run),
      release_display: TestRunText.release(run)
    }
  end
end
