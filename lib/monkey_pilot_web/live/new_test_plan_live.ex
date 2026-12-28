defmodule MonkeyPilotWeb.NewTestPlanLive do
  @moduledoc """
  The screen that starts a new test plan for a target app.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.Frame
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"target_app_id" => id}, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, gettext("New test plan"))
     |> assign(:target_app, TargetApps.get_target_app!(id))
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
      current={{:new_test_plan, @target_app.id}}
    >
      <div class="flex max-w-[720px] flex-none flex-col gap-3">
        <h1>{gettext("New test plan")}</h1>
        <p>
          {gettext(
            "A test plan describes one crucial flow in your app, with steps and what to expect. MonkeyPilot follows it on every run."
          )}
        </p>
        <Joystick.message
          :if={AiToolReadiness.needs_setup?(AiToolReadiness.state(@readiness))}
          title={gettext("Set up your AI tool, and it can suggest and draft test plans.")}
        >
          {gettext("You need it to run a plan, too.")}
          <:action>
            <Joystick.button navigate={~p"/settings/ai-tool"}>{gettext("Set up AI tool")}</Joystick.button>
          </:action>
        </Joystick.message>
        <div class="mt-1 border-t-3 border-line pt-3.5">
          <Joystick.card title={gettext("Write your own")}>
            {gettext("Start from an outline and fill it in.")}
            <:action>
              <Joystick.button phx-click="write">{gettext("Write plan")}</Joystick.button>
            </:action>
          </Joystick.card>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("write", _params, socket) do
    test_plan = TestPlans.create_from_outline(socket.assigns.target_app)
    {:noreply, push_navigate(socket, to: ~p"/test-plans/#{test_plan}")}
  end

  defp refresh(%{assigns: %{target_app: target_app}} = socket) do
    if TargetApps.get_target_app(target_app.id),
      do: socket,
      else: Frame.leave_removed(socket, target_app)
  end
end
