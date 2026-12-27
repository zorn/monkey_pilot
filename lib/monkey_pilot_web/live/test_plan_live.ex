defmodule MonkeyPilotWeb.TestPlanLive do
  @moduledoc """
  The screen of one test plan, where the user edits it as Markdown.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    test_plan = TestPlans.get_test_plan!(id)

    {:ok,
     assign(socket,
       page_title: TestPlans.title(test_plan),
       target_app: TargetApps.get_target_app!(test_plan.target_app_id),
       test_plan: test_plan
     )}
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
        <Joystick.plan_column test_plan_path={~p"/test-plans/#{@test_plan}"} />
      </:column>
      <div class="flex flex-none items-start justify-between gap-6 border-b-3 border-line px-7 py-4.5">
        <div>
          <h1>{gettext("Test plan")}</h1>
          <p class="max-w-[74ch] text-pretty text-text-quiet">
            {gettext(
              "MonkeyPilot follows these steps in %{target_app} each time you press Run, then reports whether each Expect line was met. Edit the plan here, in Markdown.",
              target_app: @target_app.name
            )}
          </p>
        </div>
      </div>
      <Joystick.markdown_editor
        id="test-plan-text"
        name="text"
        label={gettext("Test plan, in Markdown")}
        value={@test_plan.text}
        saved={@test_plan.text}
      />
    </Layouts.app>
    """
  end
end
