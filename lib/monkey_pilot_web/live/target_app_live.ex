defmodule MonkeyPilotWeb.TargetAppLive do
  @moduledoc """
  The screen of one target app, where the user changes its settings, points it at
  another folder, or removes it. It also says what is still missing before a test run.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TestRuns
  alias MonkeyPilotWeb.CommandTester
  alias MonkeyPilotWeb.FolderChooser
  alias MonkeyPilotWeb.Frame
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    target_app = TargetApps.get_target_app!(id)

    # `mistakes` holds what the user typed but MonkeyPilot can't save, by field.
    {:ok,
     socket
     |> assign(mistakes: %{}, removing: false)
     |> assign_target_app(target_app)
     |> check_folder()
     |> Frame.on_change(&refresh/1)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    assigns = assign(assigns, :test_plan_count, test_plan_count(assigns))

    ~H"""
    <Layouts.app
      flash={@flash}
      target_apps={@target_apps}
      current={{:target_app, @target_app.id}}
    >
      <div class="flex max-w-[720px] flex-none flex-col gap-3">
        <h1>{@target_app.name}</h1>
        <p class="text-text-quiet">{gettext("Changes are saved as you make them.")}</p>
        <Joystick.message
          :if={@missing != []}
          kind={:warn}
          title={gettext("MonkeyPilot can't run this target app yet")}
        >
          {gettext("Still missing: %{settings}.",
            settings: Enum.map_join(@missing, ", ", &setting_name/1)
          )}
        </Joystick.message>
        <.live_component
          module={FolderChooser}
          id="folder"
          folder={@target_app.folder}
          problem={@folder_problem}
        />
        <%!-- Recovery would send the first field again after a lost connection, and undo
        what another window saved since. --%>
        <.form
          for={@form}
          id="target-app-form"
          phx-change="change"
          phx-auto-recover="ignore"
          autocomplete="off"
        >
          <Joystick.target_app_fields form={@form} />
        </.form>
        <div class="flex flex-wrap items-center gap-2">
          <%!-- It tests what is saved, not a mistake that a field still shows. --%>
          <.live_component module={CommandTester} id="command-tester" target_app={@target_app} />
          <Joystick.button phx-click={JS.push_focus() |> JS.push("ask_remove")}>
            {gettext("Remove target app")}
          </Joystick.button>
        </div>
      </div>
      <Joystick.dialog
        :if={@removing}
        id="remove-target-app"
        title={gettext("Remove %{name} from MonkeyPilot?", name: @target_app.name)}
        on_cancel={JS.push("keep")}
        alert
      >
        <p :if={@test_plan_count > 0}>
          {deleted_with_it(@test_plan_count, @run_count.runs)}
          <b :if={@run_count.labeled > 0} class="text-text-strong">
            {ngettext(
              "Includes %{count} labeled run.",
              "Includes %{count} labeled runs.",
              @run_count.labeled
            )}
          </b>
        </p>
        <p class="text-text-quiet">
          {gettext("You can't undo it. Your repo is not touched.")}
        </p>
        <:actions>
          <Joystick.button phx-click="keep">{gettext("Cancel")}</Joystick.button>
          <Joystick.button variant={:stop} phx-click="remove">
            {gettext("Remove target app")}
          </Joystick.button>
        </:actions>
      </Joystick.dialog>
    </Layouts.app>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  # Saves only the setting that the user just changed. Another field can hold a mistake,
  # or an old value that another window has changed since.
  def handle_event("change", %{"_target" => ["target_app", key], "target_app" => params}, socket) do
    attrs = Map.take(params, [key])

    case TargetApps.update_target_app(socket.assigns.target_app, attrs) do
      {:ok, target_app} ->
        mistakes = Map.delete(socket.assigns.mistakes, key)
        {:noreply, socket |> assign(:mistakes, mistakes) |> assign_target_app(target_app)}

      {:error, _changeset} ->
        mistakes = Map.merge(socket.assigns.mistakes, attrs)
        {:noreply, socket |> assign(:mistakes, mistakes) |> assign_form()}
    end
  end

  def handle_event("ask_remove", _params, socket), do: {:noreply, assign(socket, :removing, true)}
  def handle_event("keep", _params, socket), do: {:noreply, assign(socket, :removing, false)}

  # Every window that shows the target app leaves this screen in `refresh/1`, and so does
  # this one.
  def handle_event("remove", _params, socket) do
    :ok = TestRuns.remove_target_app(socket.assigns.target_app)
    {:noreply, socket}
  end

  @impl Phoenix.LiveView
  @spec handle_info({FolderChooser, map()} | {TargetApps, Preparation.t()}, Socket.t()) ::
          {:noreply, Socket.t()}
  def handle_info({FolderChooser, %{folder: folder}}, socket) do
    case TargetApps.update_target_app(socket.assigns.target_app, %{"folder" => folder}) do
      {:ok, target_app} ->
        {:noreply, socket |> assign_target_app(target_app) |> check_folder()}

      {:error, changeset} ->
        {:noreply, assign(socket, :folder_problem, TargetApps.folder_problem(changeset))}
    end
  end

  def handle_info({TargetApps, preparation}, socket) do
    {:noreply, CommandTester.report(socket, "command-tester", preparation)}
  end

  defp refresh(%{assigns: %{target_app: before}} = socket) do
    case TargetApps.get_target_app(before.id) do
      nil ->
        Frame.leave_removed(socket, before)

      # Asking Git takes a moment, so this skips it while the user types in a field.
      %{folder: folder} = target_app when folder == before.folder ->
        assign_target_app(socket, target_app)

      target_app ->
        socket |> assign_target_app(target_app) |> check_folder()
    end
  end

  defp check_folder(socket) do
    problem =
      case TargetApps.inspect_folder(socket.assigns.target_app.folder) do
        {:ok, _folder} -> nil
        {:error, problem} -> problem
      end

    assign(socket, :folder_problem, problem)
  end

  defp assign_target_app(socket, target_app) do
    socket
    |> assign(
      page_title: target_app.name,
      target_app: target_app,
      missing: TargetApps.missing_to_run(target_app),
      run_count: TestRuns.count(target_app)
    )
    |> assign_form()
  end

  defp assign_form(%{assigns: %{target_app: target_app, mistakes: mistakes}} = socket) do
    changeset = TargetApps.change_target_app(target_app, mistakes)
    assign(socket, :form, to_form(changeset, action: :validate))
  end

  defp deleted_with_it(test_plans, 0) do
    ngettext(
      "This deletes its %{count} test plan.",
      "This deletes its %{count} test plans.",
      test_plans
    )
  end

  defp deleted_with_it(test_plans, runs) do
    gettext(
      "This deletes its %{test_plans} and %{runs}, with their reports, screenshots, and videos.",
      test_plans: ngettext("%{count} test plan", "%{count} test plans", test_plans),
      runs: ngettext("%{count} run", "%{count} runs", runs)
    )
  end

  # The sidebar's list is always current.
  defp test_plan_count(%{target_apps: target_apps, target_app: %{id: id}}) do
    Enum.find_value(target_apps, 0, &(&1.id == id && length(&1.test_plans)))
  end

  @doc "Names a setting that `MonkeyPilot.TargetApps.missing_to_run/1` returns."
  @spec setting_name(:shell | :start_command | :reset_command) :: String.t()
  def setting_name(:shell), do: gettext("shell")
  def setting_name(:start_command), do: gettext("start command")
  def setting_name(:reset_command), do: gettext("reset command")
end
