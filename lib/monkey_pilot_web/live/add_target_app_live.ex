defmodule MonkeyPilotWeb.AddTargetAppLive do
  @moduledoc """
  The screen that adds a target app.

  Every change is kept as a draft, so the user can leave the form half-filled and
  come back to it.

  Once there is a folder, the AI tool reads the repo and suggests the settings. The
  screen first checks that it is ready, and says so when it is not. Its suggestion goes
  into the draft, also when the user left the screen.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilotWeb.CommandTester
  alias MonkeyPilotWeb.FolderChooser
  alias MonkeyPilotWeb.SettingsSuggestionStatus
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  # What the form suggests before there is a folder to ask.
  @no_folder %{name: "", expected_branch: "main"}

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(_params, _session, socket) do
    if connected?(socket), do: TargetApps.subscribe_to_draft()

    {:ok,
     socket |> assign(:page_title, gettext("Add target app")) |> load_draft() |> check_ai_tool()}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} target_apps={@target_apps} current={:add_target_app}>
      <div class="flex max-w-[720px] flex-none flex-col gap-3">
        <h1>{gettext("Add target app")}</h1>
        <SettingsSuggestionStatus.status
          readiness={@readiness}
          folder={@attrs["folder"]}
          suggestion={@suggestion}
        />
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
            suggested={suggested_settings(@suggestion)}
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

  defp suggested_settings(%{settings: settings}), do: settings
  defp suggested_settings(_none_yet), do: %{}

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  # Keeps only the field that the user changed. The browser sends the others too, and may
  # not know yet that a suggestion filled them.
  def handle_event(
        "change",
        %{"target_app" => params, "_target" => ["target_app", field]},
        socket
      ) do
    {:noreply, save(socket, Map.take(params, [field]))}
  end

  def handle_event("create", %{"target_app" => params}, socket) do
    attrs = params |> Map.reject(&unused?/1) |> TargetApps.change_draft()

    case TargetApps.create_target_app(attrs) do
      {:ok, target_app} ->
        {:noreply, push_navigate(socket, to: ~p"/target-apps/#{target_app}/test-plans/new")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, attrs, changeset)}
    end
  end

  def handle_event("stop_suggesting", _params, socket) do
    :ok = TargetApps.stop_suggesting_settings()
    {:noreply, load_draft(socket)}
  end

  def handle_event("suggest_again", _params, socket) do
    {:noreply, check_ai_tool(socket, again: true)}
  end

  # The browser marks the fields that the user has not used yet.
  defp unused?({name, _value}), do: String.starts_with?(name, "_unused_")

  @impl Phoenix.LiveView
  @spec handle_async(
          :check_ai_tool,
          {:ok, {AiTool.readiness(), keyword()}} | {:exit, term()},
          Socket.t()
        ) :: {:noreply, Socket.t()}
  def handle_async(:check_ai_tool, {:ok, {:ready, options}}, socket) do
    :ok = TargetApps.suggest_settings(options)
    {:noreply, socket |> assign(:readiness, :ready) |> load_draft()}
  end

  def handle_async(:check_ai_tool, {:ok, {readiness, _options}}, socket) do
    {:noreply, assign(socket, :readiness, readiness)}
  end

  def handle_async(:check_ai_tool, {:exit, _reason}, socket) do
    {:noreply, assign(socket, :readiness, :could_not_check)}
  end

  # A sign-in can expire, so this happens before each suggestion.
  defp check_ai_tool(socket, options \\ [again: false]) do
    socket
    |> assign(:readiness, :checking)
    |> start_async(:check_ai_tool, fn -> {AiTool.check_readiness(), options} end)
  end

  @impl Phoenix.LiveView
  @spec handle_info(
          {FolderChooser, map()} | {TargetApps, :draft_changed | Preparation.t()},
          Socket.t()
        ) :: {:noreply, Socket.t()}
  def handle_info({FolderChooser, folder}, socket) do
    attrs = socket.assigns.attrs
    suggested = suggested(attrs["folder"])

    changes =
      attrs
      |> Map.take(["name", "expected_branch"])
      |> Map.put("folder", folder.folder)
      |> suggest("name", suggested.name, folder.name)
      |> suggest("expected_branch", suggested.expected_branch, folder.expected_branch)

    _ = TargetApps.change_draft(changes)
    {:noreply, socket |> load_draft() |> check_ai_tool()}
  end

  def handle_info({TargetApps, :draft_changed}, socket), do: {:noreply, load_draft(socket)}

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

  defp save(socket, changes) do
    assign_form(socket, TargetApps.change_draft(changes), :validate)
  end

  defp load_draft(socket) do
    %{attrs: attrs, suggestion: suggestion} = TargetApps.get_draft()
    socket |> assign(:suggestion, suggestion) |> assign_form(attrs, :validate)
  end

  defp assign_form(socket, attrs, :validate) do
    changeset = TargetApps.change_target_app(%TargetApp{}, attrs)
    assign_form(socket, attrs, Map.put(changeset, :action, :validate))
  end

  defp assign_form(socket, attrs, changeset) do
    assign(socket,
      attrs: attrs,
      form: to_form(changeset),
      typed: Ecto.Changeset.apply_changes(changeset),
      folder_problem: TargetApps.folder_problem(changeset)
    )
  end
end
