defmodule MonkeyPilotWeb.TestPlanLive do
  @moduledoc """
  The screen of one test plan, where the user edits it as Markdown.

  Another window can remove the test plan, alone or with its target app. The screen
  then closes, unless it holds an unsaved edit that the user may want to copy.

  Another window can also save the test plan. The screen then shows the new text. With an
  unsaved edit it keeps that, and asks which of the two texts the user wants.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.PlanOutline
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.Frame
  alias MonkeyPilotWeb.PlanRuns
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    test_plan = TestPlans.get_test_plan!(id)

    {:ok,
     socket
     |> assign(:target_app, TargetApps.get_target_app!(test_plan.target_app_id))
     |> assign(leaving_to: nil, deleting: false, removed: nil)
     |> assign(conflict: false, replaced: [])
     |> assign_saved(test_plan)
     |> assign_runs()
     |> AiToolReadiness.check()
     |> Frame.on_change(&refresh/1)}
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
        <PlanRuns.plan_column
          test_plan={@test_plan}
          runs={@runs}
          run_in_progress={@run_in_progress}
          target_apps={@target_apps}
          readiness={@readiness}
          current={:test_plan}
          unsaved={@unsaved}
          deleted={@removed != nil}
        />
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
        <Joystick.button
          disabled={@removed != nil or running?(@run_in_progress, @test_plan)}
          phx-click={JS.push_focus() |> JS.push("ask_delete")}
        >
          {gettext("Delete test plan")}
        </Joystick.button>
      </div>
      <div :if={@removed} role="alert" class="flex-none border-b-3 border-line px-7 py-4.5">
        <Joystick.message kind={:warn} title={removed_title(@removed, @target_app)}>
          {gettext("Your edit can't be saved. Copy it if you want to keep it.")}
        </Joystick.message>
      </div>
      <div
        :if={@conflict and @removed == nil}
        role="alert"
        class="flex-none border-b-3 border-line px-7 py-4.5"
      >
        <Joystick.message
          kind={:warn}
          title={gettext("This test plan changed in another window")}
        >
          {gettext(
            "Your edit is still here, but it isn't saved. When you keep it, Save replaces the other version."
          )}
          <:action>
            <div class="flex flex-col gap-2">
              <Joystick.button phx-click="keep_edit">{gettext("Keep my edit")}</Joystick.button>
              <Joystick.button phx-click={JS.focus() |> JS.push("use_other")}>
                {gettext("Use the other version")}
              </Joystick.button>
            </div>
          </:action>
        </Joystick.message>
        <details class="mt-3">
          <summary>{gettext("Show the other version")}</summary>
          <pre
            class="joystick-output mt-2 max-h-48 overflow-auto"
            tabindex="0"
            phx-no-format
          >{@test_plan.text}</pre>
        </details>
      </div>
      <Joystick.test_plan_editor
        id="test-plan-editor"
        form={@form}
        label={gettext("Test plan, in Markdown")}
        saved={@test_plan.text}
        version={version(@test_plan)}
        outline_display={outline(@text)}
        phx-change="edit"
        phx-submit="save"
      >
        <%!-- LiveView does not change the text of a field that has the focus. --%>
        <Joystick.button
          disabled={!@unsaved or @conflict or @removed != nil}
          phx-click={JS.focus() |> JS.push("cancel")}
        >
          {gettext("Cancel")}
        </Joystick.button>
        <Joystick.button
          type="submit"
          variant={if @unsaved, do: :main, else: :plain}
          disabled={!@unsaved or @conflict or @removed != nil}
        >
          {gettext("Save")}
        </Joystick.button>
      </Joystick.test_plan_editor>
      <Joystick.dialog
        :if={@leaving_to}
        id="unsaved-edit"
        title={
          if @removed != nil or @conflict,
            do: gettext("Leave without your edit?"),
            else: gettext("Save your edit to this test plan?")
        }
        on_cancel={JS.push("keep_editing")}
      >
        <p>
          {cond do
            @removed -> gettext("The test plan is gone, so your edit can't be saved.")
            @conflict -> gettext("To save it, keep editing and choose your edit first.")
            true -> gettext("If you discard it, the plan goes back to the last saved version.")
          end}
        </p>
        <:actions>
          <Joystick.button phx-click="keep_editing">{gettext("Keep editing")}</Joystick.button>
          <Joystick.button phx-click="discard_and_leave">{gettext("Discard")}</Joystick.button>
          <Joystick.button
            :if={@removed == nil and not @conflict}
            variant={:main}
            phx-click="save_and_leave"
          >
            {gettext("Save")}
          </Joystick.button>
        </:actions>
      </Joystick.dialog>
      <Joystick.dialog
        :if={@deleting}
        id="delete-test-plan"
        title={delete_title(@run_count.runs)}
        on_cancel={JS.push("keep_test_plan")}
        alert
      >
        <p :if={@run_count.runs > 0}>
          {gettext("This also deletes the reports, screenshots, and videos of its runs.")}
          <b :if={@run_count.labeled > 0} class="text-text-strong">
            {ngettext(
              "Includes %{count} labeled run.",
              "Includes %{count} labeled runs.",
              @run_count.labeled
            )}
          </b>
        </p>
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
  def handle_event("edit", params, socket), do: {:noreply, edit(socket, params)}

  def handle_event("save", params, socket) do
    {_result, socket} = socket |> edit(params) |> save()
    {:noreply, socket}
  end

  def handle_event("cancel", _params, socket) do
    {:noreply, assign_text(socket, socket.assigns.test_plan.text)}
  end

  def handle_event("keep_edit", _params, socket), do: {:noreply, assign(socket, :conflict, false)}

  def handle_event("use_other", _params, socket) do
    {:noreply, assign_saved(socket, socket.assigns.test_plan)}
  end

  def handle_event("leave", %{"to" => path}, socket) do
    {:noreply, assign(socket, :leaving_to, path)}
  end

  def handle_event("keep_editing", _params, socket) do
    {:noreply, assign(socket, :leaving_to, nil)}
  end

  def handle_event("discard_and_leave", _params, socket), do: {:noreply, leave(socket)}

  def handle_event("save_and_leave", _params, socket) do
    case save(socket) do
      {:ok, socket} -> {:noreply, leave(socket)}
      {:error, socket} -> {:noreply, socket}
    end
  end

  def handle_event("ask_delete", _params, socket), do: {:noreply, assign(socket, :deleting, true)}

  def handle_event("keep_test_plan", _params, socket) do
    {:noreply, assign(socket, :deleting, false)}
  end

  # Every window that shows the test plan leaves this screen in `refresh/1`, and so does
  # this one. It has no edit to keep, because the user chose to delete it.
  def handle_event("delete", _params, %{assigns: %{test_plan: test_plan}} = socket) do
    :ok = TestRuns.delete_test_plan(test_plan)
    {:noreply, assign_text(socket, test_plan.text)}
  end

  defp refresh(%{assigns: %{target_app: before, test_plan: test_plan}} = socket) do
    target_app = TargetApps.get_target_app(before.id)
    stored = TestPlans.get_test_plan(test_plan.id)

    cond do
      target_app == nil -> close(socket, :target_app)
      stored == nil -> close(socket, :test_plan)
      true -> socket |> assign(:target_app, target_app) |> take_in(stored) |> assign_runs()
    end
  end

  defp take_in(%{assigns: %{test_plan: %{text: text}}} = socket, %{text: text}), do: socket

  defp take_in(socket, stored) do
    %{test_plan: shown, text: text, replaced: replaced} = socket.assigns

    if text in [shown.text, stored.text] do
      socket |> assign_saved(stored) |> assign(:replaced, [version(shown) | replaced])
    else
      # An open question no longer fits.
      assign(socket,
        page_title: TestPlans.title(stored),
        test_plan: stored,
        conflict: true,
        leaving_to: nil
      )
    end
  end

  # The user knows already.
  defp close(%{assigns: %{removed: removed}} = socket, removed), do: socket

  defp close(%{assigns: %{text: text, test_plan: %{text: saved}}} = socket, removed)
       when text != saved,
       # An open question no longer fits.
       do: assign(socket, removed: removed, leaving_to: nil, deleting: false, runs: [])

  defp close(socket, :target_app), do: Frame.leave_removed(socket, socket.assigns.target_app)

  defp close(socket, :test_plan), do: Frame.leave_deleted(socket, socket.assigns.target_app)

  defp assign_runs(%{assigns: %{test_plan: test_plan}} = socket) do
    socket |> PlanRuns.assign_runs(test_plan) |> assign(:run_count, TestRuns.count(test_plan))
  end

  defp running?(run, test_plan), do: run != nil and run.test_plan_id == test_plan.id

  defp delete_title(0), do: gettext("Delete this test plan?")

  defp delete_title(runs) do
    ngettext(
      "Delete this test plan and its %{count} run?",
      "Delete this test plan and its %{count} runs?",
      runs
    )
  end

  defp removed_title(:test_plan, _target_app) do
    gettext("This test plan was deleted in another window")
  end

  defp removed_title(:target_app, target_app) do
    gettext("%{name} was removed in another window", name: target_app.name)
  end

  defp leave(socket), do: push_navigate(socket, to: socket.assigns.leaving_to)

  # The browser can send an edit just before it shows a text from another window. Without
  # a look at the version, saving that edit would undo the other one without a word.
  defp edit(socket, %{"text" => text, "version" => version}) do
    %{test_plan: saved, replaced: replaced, conflict: conflict} = socket.assigns
    outdated? = version in replaced and version != version(saved)

    socket
    |> assign_text(text)
    |> assign(:conflict, (conflict or outdated?) and text != saved.text)
  end

  defp save(%{assigns: %{conflict: true}} = socket), do: {:error, socket}

  defp save(%{assigns: %{test_plan: test_plan, text: text}} = socket) do
    case TestPlans.update_text(test_plan, text) do
      {:ok, test_plan} -> {:ok, assign_saved(socket, test_plan)}
      # Another window saved or deleted the test plan. The edit stays.
      :error -> {:error, refresh(socket)}
    end
  end

  defp assign_saved(socket, test_plan) do
    socket
    |> assign(
      page_title: TestPlans.title(test_plan),
      test_plan: test_plan,
      conflict: false,
      replaced: []
    )
    |> assign_text(test_plan.text)
  end

  defp assign_text(socket, text), do: assign(socket, text: text, form: to_form(%{"text" => text}))

  defp version(%{text: text}), do: text |> :erlang.phash2() |> Integer.to_string()

  # As a run counts them.
  defp outline(text) do
    %{steps: steps, expected_results: expected_results} = PlanOutline.parse(text)

    Enum.join(
      [
        ngettext("%{count} step", "%{count} steps", length(steps)),
        ngettext(
          "%{count} expected result",
          "%{count} expected results",
          length(expected_results)
        )
      ],
      ", "
    )
  end
end
