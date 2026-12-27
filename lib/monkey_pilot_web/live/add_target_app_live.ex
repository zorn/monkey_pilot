defmodule MonkeyPilotWeb.AddTargetAppLive do
  @moduledoc """
  The screen that adds a target app.

  Every change is kept as a draft, so the user can leave the form half-filled and
  come back to it.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilotWeb.CommandTester
  alias MonkeyPilotWeb.FolderChooser
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  # What the form suggests before there is a folder to ask.
  @no_folder %{name: "", expected_branch: "main"}

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(_params, _session, socket) do
    attrs = TargetApps.get_draft() || %{"expected_branch" => @no_folder.expected_branch}

    {:ok,
     socket |> assign(:page_title, gettext("Add target app")) |> assign_form(attrs, :validate)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} target_apps={@target_apps} current={:add_target_app}>
      <div class="flex max-w-[720px] flex-none flex-col gap-3">
        <h1>{gettext("Add target app")}</h1>
        <Joystick.message title={gettext("Set up your AI tool first, and it can fill this in.")}>
          {gettext("It reads the repo and suggests the URL and commands.")}
          <:action>
            <Joystick.button navigate={~p"/settings/ai-tool"}>{gettext("Set up AI tool")}</Joystick.button>
          </:action>
        </Joystick.message>
        <p :if={!@attrs["folder"]} class="text-text-quiet">
          {gettext("Pick the folder of an app in a Git repo on this computer.")}
        </p>
        <.live_component
          module={FolderChooser}
          id="folder"
          folder={@attrs["folder"]}
          problem={@folder_problem}
        />
        <.form
          for={@form}
          id="target-app-form"
          phx-change="change"
          phx-submit="create"
          autocomplete="off"
          class="flex flex-col gap-3"
        >
          <Joystick.target_app_fields
            form={@form}
            name_help={gettext("Taken from the folder name. Change it to anything you like.")}
          />
          <div class="flex flex-wrap items-center gap-2">
            <.live_component module={CommandTester} id="command-tester" target_app={@typed} />
            <Joystick.button type="submit" variant={:main} disabled={!@attrs["folder"]}>
              {gettext("Create target app")}
            </Joystick.button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("change", %{"target_app" => params}, socket) do
    {:noreply, save(socket, with_folder(params, socket))}
  end

  def handle_event("create", %{"target_app" => params}, socket) do
    attrs = with_folder(params, socket)

    case TargetApps.create_target_app(attrs) do
      {:ok, target_app} ->
        {:noreply, push_navigate(socket, to: ~p"/target-apps/#{target_app}/test-plans/new")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, attrs, changeset)}
    end
  end

  @impl Phoenix.LiveView
  @spec handle_info({FolderChooser, map()} | {TargetApps, Preparation.t()}, Socket.t()) ::
          {:noreply, Socket.t()}
  def handle_info({FolderChooser, folder}, socket) do
    attrs = socket.assigns.attrs
    suggested = suggested(attrs["folder"])

    attrs =
      attrs
      |> Map.put("folder", folder.folder)
      |> suggest("name", suggested.name, folder.name)
      |> suggest("expected_branch", suggested.expected_branch, folder.expected_branch)

    {:noreply, save(socket, attrs)}
  end

  def handle_info({TargetApps, preparation}, socket) do
    {:noreply, CommandTester.report(socket, "command-tester", preparation)}
  end

  defp suggested(nil), do: @no_folder

  defp suggested(path) do
    case TargetApps.inspect_folder(path) do
      {:ok, folder} -> folder
      # The folder is gone, but its name is still known.
      {:error, _problem} -> %{@no_folder | name: Path.basename(path)}
    end
  end

  # Replaces an earlier suggestion, but never what the user typed.
  defp suggest(attrs, key, earlier, suggestion) do
    if attrs[key] in [nil, "", earlier], do: Map.put(attrs, key, suggestion), else: attrs
  end

  # The folder is not a field in the form, so the browser does not send it.
  defp with_folder(params, socket) do
    case socket.assigns.attrs do
      %{"folder" => folder} -> Map.put(params, "folder", folder)
      _no_folder -> Map.delete(params, "folder")
    end
  end

  defp save(socket, attrs) do
    :ok = TargetApps.save_draft(attrs)
    assign_form(socket, attrs, :validate)
  end

  defp assign_form(socket, attrs, :validate) do
    changeset = TargetApps.change_target_app(%TargetApp{}, attrs)
    assign_form(socket, attrs, Map.put(changeset, :action, :validate))
  end

  defp assign_form(socket, attrs, changeset) do
    problem =
      case changeset.errors[:folder] do
        {_message, options} -> options[:problem]
        nil -> nil
      end

    assign(socket,
      attrs: attrs,
      form: to_form(changeset),
      typed: Ecto.Changeset.apply_changes(changeset),
      folder_problem: problem
    )
  end
end
