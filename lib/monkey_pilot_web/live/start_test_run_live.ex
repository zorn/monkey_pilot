defmodule MonkeyPilotWeb.StartTestRunLive do
  @moduledoc """
  The screen that says what a test run is about to do, and asks before it does it.

  It checks at once whether a run can start, and `MonkeyPilot.TestRuns.start/3` checks
  again. Both can take several seconds, so they happen beside the screen.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.Frame
  alias MonkeyPilotWeb.PlanRuns
  alias MonkeyPilotWeb.TestRunBlock
  alias MonkeyPilotWeb.TestRunText
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    test_plan = TestPlans.get_test_plan!(id)

    {:ok,
     socket
     |> assign(
       page_title: gettext("Start a run"),
       test_plan: test_plan,
       target_app: TargetApps.get_target_app!(test_plan.target_app_id),
       form: label_form(""),
       block: nil,
       starting: false,
       repo_changed: false
     )
     |> read_release()
     |> PlanRuns.assign_runs(test_plan)
     |> AiToolReadiness.check()
     |> check()
     |> Frame.on_change(&refresh/1)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    assigns = assign(assigns, :block_now, block_now(assigns))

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
          current={:new_run}
        />
      </:column>
      <div class="flex min-h-0 flex-1 flex-col overflow-auto px-7 py-5.5">
        <.form
          for={@form}
          id="start-test-run"
          class="flex max-w-[720px] flex-none flex-col gap-3.5"
          autocomplete="off"
          phx-change="change"
          phx-submit="start"
        >
          <h1>{gettext("Start a run")}</h1>
          <div :if={@block_now} role="alert">
            <TestRunBlock.block
              block={@block_now}
              target_app={@target_app}
              run_in_progress={@run_in_progress}
            />
          </div>
          <Joystick.message
            kind={:warn}
            title={gettext("This erases the local data of %{name}", name: @target_app.name)}
          >
            <%= if @target_app.reset_command do %>
              {gettext("MonkeyPilot stops %{name}, runs", name: @target_app.name)}
              <code class="wrap-anywhere">{@target_app.reset_command}</code>{gettext(
                ", and starts it again."
              )}
            <% else %>
              {gettext("MonkeyPilot stops %{name}, resets it, and starts it again.",
                name: @target_app.name
              )}
            <% end %>
          </Joystick.message>
          <Joystick.message
            kind={:warn}
            title={gettext("Check what your local setup connects to")}
          >
            {gettext(
              "MonkeyPilot can't tell which outside services %{name} uses. If it's set up with real ones, such as email, payments, or analytics, a run could send test data to them.",
              name: @target_app.name
            )}
          </Joystick.message>
          <h2>{gettext("Release under test")}</h2>
          <%= if @release do %>
            <Joystick.message
              :if={@release.branch != @target_app.expected_branch}
              kind={:warn}
              title={
                gettext("%{name} is not on %{branch}",
                  name: @target_app.name,
                  branch: @target_app.expected_branch
                )
              }
            >
              {gettext(
                "MonkeyPilot tests what is in the folder now. It never switches the branch for you."
              )}
            </Joystick.message>
            <Joystick.message
              :if={@repo_changed}
              kind={:warn}
              title={gettext("The repo changed since you opened this screen")}
            >
              {gettext("Check the release below, then start the run again.")}
            </Joystick.message>
            <p>
              {place(@release, @target_app.expected_branch)}
              <b class="text-text-strong">{TestRunText.uncommitted(@release)}</b>
            </p>
            <p>
              {gettext(
                "Leave the repo alone until the run ends, so that the report matches the code."
              )}
            </p>
          <% else %>
            <p>{gettext("MonkeyPilot can't read which release this is.")}</p>
          <% end %>
          <Joystick.field
            id="test-run-label"
            field={@form[:label]}
            label={gettext("Label (optional)")}
          />
          <p class="text-text-quiet">
            {gettext(
              "The run keeps its own copy of the test plan. It stops at %{limits} of usage.",
              limits: TestRunText.limits(TestRuns.limits())
            )}
          </p>
          <div class="flex flex-wrap items-center gap-2">
            <Joystick.button
              type="submit"
              variant={:main}
              disabled={@starting or @block_now != nil}
            >
              {if @starting, do: gettext("Checking"), else: gettext("Reset and run")}
            </Joystick.button>
            <Joystick.button navigate={~p"/test-plans/#{@test_plan}"}>
              {gettext("Cancel")}
            </Joystick.button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  # The frame knows about a run in progress, and hears when it ends.
  defp block_now(assigns) do
    readiness = AiToolReadiness.state(assigns.readiness)

    cond do
      assigns.run_in_progress -> :run_in_progress
      assigns.block -> assigns.block
      AiToolReadiness.needs_setup?(readiness) -> {:ai_tool, readiness}
      true -> nil
    end
  end

  defp place(%{branch: nil} = release, _expected) do
    gettext("No branch, at %{commit}.", commit: TestRunText.commit(release))
  end

  defp place(%{branch: branch} = release, branch) do
    gettext("%{branch}, as expected, at %{commit}.",
      branch: branch,
      commit: TestRunText.commit(release)
    )
  end

  defp place(%{branch: branch} = release, _expected) do
    gettext("%{branch} at %{commit}.", branch: branch, commit: TestRunText.commit(release))
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("change", %{"label" => label}, socket),
    do: {:noreply, assign(socket, :form, label_form(label))}

  def handle_event("check_again", _params, socket) do
    {:noreply, socket |> read_release() |> AiToolReadiness.check() |> check()}
  end

  def handle_event("start", %{"label" => label}, %{assigns: %{starting: false}} = socket) do
    before = socket.assigns.release
    socket = socket |> assign(:form, label_form(label)) |> read_release()

    # The user agreed to test the release that the screen showed.
    if socket.assigns.release == before,
      do: {:noreply, start(socket, label)},
      else: {:noreply, assign(socket, :repo_changed, true)}
  end

  # A second click can arrive before the button is disabled.
  def handle_event("start", _params, socket), do: {:noreply, socket}

  @impl Phoenix.LiveView
  @spec handle_async(:check | :start, {:ok, term()} | {:exit, term()}, Socket.t()) ::
          {:noreply, Socket.t()}
  def handle_async(:check, {:ok, result}, socket), do: {:noreply, show_block(socket, result)}

  def handle_async(:start, {:ok, {:ok, run}}, socket) do
    {:noreply, push_navigate(socket, to: ~p"/test-runs/#{run}", replace: true)}
  end

  def handle_async(:start, {:ok, error}, socket) do
    {:noreply, socket |> assign(:starting, false) |> show_block(error)}
  end

  # `start/1` replaced the check.
  def handle_async(:check, {:exit, {:shutdown, :cancel}}, socket), do: {:noreply, socket}
  def handle_async(_name, {:exit, reason}, _socket), do: exit(reason)

  # `block_now/1` shows it.
  defp show_block(socket, {:error, :run_in_progress}), do: assign(socket, :block, nil)
  defp show_block(socket, {:error, block}), do: assign(socket, :block, block)
  defp show_block(socket, :ok), do: assign(socket, :block, nil)

  defp check(%{assigns: %{target_app: target_app}} = socket) do
    start_async(socket, :check, fn -> TestRuns.check(target_app) end)
  end

  defp start(%{assigns: %{test_plan: test_plan, target_app: target_app}} = socket, label) do
    socket
    |> assign(starting: true, repo_changed: false)
    # An earlier check could end later, and would hide what this one finds.
    |> cancel_async(:check)
    |> start_async(:start, fn -> TestRuns.start(test_plan, target_app, label) end)
  end

  defp read_release(%{assigns: %{target_app: target_app}} = socket) do
    case TargetApps.read_release(target_app) do
      {:ok, release} -> assign(socket, :release, release)
      {:error, _problem} -> assign(socket, :release, nil)
    end
  end

  defp refresh(%{assigns: %{target_app: before, test_plan: test_plan}} = socket) do
    target_app = TargetApps.get_target_app(before.id)
    test_plan = TestPlans.get_test_plan(test_plan.id)

    cond do
      target_app == nil ->
        Frame.leave_removed(socket, before)

      test_plan == nil ->
        Frame.leave_deleted(socket, target_app)

      true ->
        socket = socket |> assign(:test_plan, test_plan) |> PlanRuns.assign_runs(test_plan)
        if target_app == before, do: socket, else: use_settings(socket, target_app)
    end
  end

  defp use_settings(socket, target_app) do
    socket = socket |> assign(:target_app, target_app) |> read_release()
    # A check beside the start could end later, and would hide why the start failed.
    if socket.assigns.starting, do: socket, else: check(socket)
  end

  defp label_form(label), do: to_form(%{"label" => label})
end
