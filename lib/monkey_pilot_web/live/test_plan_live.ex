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
     |> assign(leaving_to: nil, deleting: false)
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
      ask_first={@unsaved}
    >
      <:column>
        <Joystick.plan_column test_plan_path={~p"/test-plans/#{@test_plan}"} ask_first={@unsaved} />
      </:column>
      <div class="flex flex-none items-start justify-between gap-6 border-b-3 border-line px-7 py-4.5">
        <div>
          <h1>{gettext("Test plan")}</h1>
          <p class="max-w-[74ch] text-pretty text-text-quiet">
            {gettext(
              "MonkeyPilot follows these steps in %{target_app} each time you press Run, then reports whether each",
              target_app: @target_app.name
            )}
            <b class="text-text-strong">Expect</b>
            {gettext("line was met. Edit the plan here, in Markdown.")}
          </p>
        </div>
        <Joystick.button phx-click={JS.push_focus() |> JS.push("ask_delete")}>
          {gettext("Delete test plan")}
        </Joystick.button>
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
        <%!-- LiveView does not change the text of a field that has the focus. --%>
        <Joystick.button disabled={!@unsaved} phx-click={JS.focus() |> JS.push("cancel")}>
          {gettext("Cancel")}
        </Joystick.button>
        <Joystick.button
          type="submit"
          variant={if @unsaved, do: :main, else: :plain}
          disabled={!@unsaved}
        >
          {gettext("Save")}
        </Joystick.button>
      </Joystick.markdown_editor>
      <Joystick.dialog
        :if={@leaving_to}
        id="unsaved-edit"
        title={gettext("Save your edit to this test plan?")}
        on_cancel={JS.push("keep_editing")}
      >
        <p>{gettext("If you discard it, the plan goes back to the last saved version.")}</p>
        <:actions>
          <Joystick.button phx-click="keep_editing">{gettext("Keep editing")}</Joystick.button>
          <Joystick.button phx-click="discard_and_leave">{gettext("Discard")}</Joystick.button>
          <Joystick.button variant={:main} phx-click="save_and_leave">{gettext("Save")}</Joystick.button>
        </:actions>
      </Joystick.dialog>
      <Joystick.dialog
        :if={@deleting}
        id="delete-test-plan"
        title={gettext("Delete this test plan?")}
        on_cancel={JS.push("keep_test_plan")}
        alert
      >
        <p class="text-text-quiet">{gettext("You can't undo it.")}</p>
        <:actions>
          <Joystick.button phx-click="keep_test_plan">{gettext("Cancel")}</Joystick.button>
          <Joystick.button variant={:stop} phx-click="delete">{gettext("Delete test plan")}</Joystick.button>
        </:actions>
      </Joystick.dialog>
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

  def handle_event("leave", %{"to" => path}, socket) do
    {:noreply, assign(socket, :leaving_to, path)}
  end

  def handle_event("keep_editing", _params, socket) do
    {:noreply, assign(socket, :leaving_to, nil)}
  end

  def handle_event("discard_and_leave", _params, socket), do: {:noreply, leave(socket)}

  def handle_event("save_and_leave", _params, socket) do
    {:noreply, socket |> save(socket.assigns.text) |> leave()}
  end

  def handle_event("ask_delete", _params, socket), do: {:noreply, assign(socket, :deleting, true)}

  def handle_event("keep_test_plan", _params, socket) do
    {:noreply, assign(socket, :deleting, false)}
  end

  def handle_event("delete", _params, socket) do
    :ok = TestPlans.delete_test_plan(socket.assigns.test_plan)
    {:noreply, push_navigate(socket, to: ~p"/target-apps/#{socket.assigns.target_app}")}
  end

  defp leave(socket), do: push_navigate(socket, to: socket.assigns.leaving_to)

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
