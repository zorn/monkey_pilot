defmodule MonkeyPilotWeb.TargetAppLive do
  @moduledoc """
  The screen of one target app, which says what it still needs before a test run.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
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
     |> assign(:mistakes, %{})
     |> assign_target_app(target_app)
     |> check_folder()
     |> Frame.on_change(&refresh/1)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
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
        <.form for={@form} id="target-app-form" phx-change="change" autocomplete="off">
          <Joystick.target_app_fields form={@form} />
        </.form>
      </div>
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

  @impl Phoenix.LiveView
  @spec handle_info({FolderChooser, map()}, Socket.t()) :: {:noreply, Socket.t()}
  def handle_info({FolderChooser, %{folder: folder}}, socket) do
    case TargetApps.update_target_app(socket.assigns.target_app, %{"folder" => folder}) do
      {:ok, target_app} ->
        {:noreply, socket |> assign_target_app(target_app) |> check_folder()}

      {:error, changeset} ->
        {:noreply, assign(socket, :folder_problem, TargetApps.folder_problem(changeset))}
    end
  end

  defp refresh(socket) do
    before = socket.assigns.target_app
    target_app = TargetApps.get_target_app!(before.id)
    socket = assign_target_app(socket, target_app)

    # Asking Git takes a moment, so this skips it while the user types in a field.
    if target_app.folder == before.folder, do: socket, else: check_folder(socket)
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
      missing: TargetApps.missing_to_run(target_app)
    )
    |> assign_form()
  end

  defp assign_form(%{assigns: %{target_app: target_app, mistakes: mistakes}} = socket) do
    changeset = TargetApps.change_target_app(target_app, mistakes)
    assign(socket, :form, to_form(changeset, action: :validate))
  end

  defp setting_name(:shell), do: gettext("shell")
  defp setting_name(:start_command), do: gettext("start command")
  defp setting_name(:reset_command), do: gettext("reset command")
end
