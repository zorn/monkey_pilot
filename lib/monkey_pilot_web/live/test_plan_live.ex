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
     socket
     |> assign(:target_app, TargetApps.get_target_app!(test_plan.target_app_id))
     |> assign_saved(test_plan)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    assigns = assign(assigns, :unsaved, assigns.text != assigns.test_plan.text)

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
        id="test-plan-editor"
        name="text"
        label={gettext("Test plan, in Markdown")}
        value={@text}
        saved={@test_plan.text}
        phx-change="edit"
        phx-submit="save"
      >
        <Joystick.button disabled={!@unsaved} phx-click="cancel">{gettext("Cancel")}</Joystick.button>
        <Joystick.button
          type="submit"
          variant={if @unsaved, do: :main, else: :plain}
          disabled={!@unsaved}
        >
          {gettext("Save")}
        </Joystick.button>
      </Joystick.markdown_editor>
    </Layouts.app>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("edit", %{"text" => text}, socket), do: {:noreply, assign(socket, :text, text)}
  def handle_event("save", %{"text" => text}, socket), do: {:noreply, save(socket, text)}

  def handle_event("cancel", _params, socket) do
    {:noreply, assign(socket, :text, socket.assigns.test_plan.text)}
  end

  defp save(socket, text) do
    assign_saved(socket, TestPlans.update_text(socket.assigns.test_plan, text))
  end

  defp assign_saved(socket, test_plan) do
    assign(socket,
      page_title: TestPlans.title(test_plan),
      test_plan: test_plan,
      text: test_plan.text
    )
  end
end
