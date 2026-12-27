defmodule MonkeyPilotWeb.AddTargetAppLive do
  @moduledoc """
  The screen that adds a target app.

  Every change is kept as a draft, so the user can leave the form half-filled and
  come back to it.

  Once there is a folder, the AI tool reads the repo and suggests the settings. The
  screen first checks that it is ready, and says so when it is not. Its suggestion goes
  into the draft, even when the user left the screen.

  Every window shows the same draft. When another one changes the folder or creates the
  target app, the screen shows what is left and says why.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.CommandTester
  alias MonkeyPilotWeb.FolderChooser
  alias MonkeyPilotWeb.SettingsSuggestionStatus
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(_params, _session, socket) do
    _ = if connected?(socket), do: TargetApps.subscribe_to_draft()

    {:ok,
     socket
     |> assign(page_title: gettext("Add target app"), changed_elsewhere: false, created: false)
     |> load_draft()
     |> check_ai_tool()}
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
        <div :if={@changed_elsewhere} role="alert">
          <Joystick.message kind={:warn} title={gettext("This form changed in another window")}>
            {if @attrs["folder"],
              do: gettext("It has another folder now. Check it before you create the target app."),
              else: gettext("The target app was created there, so this form is empty again.")}
          </Joystick.message>
        </div>
        <p :if={!@attrs["folder"]} class="text-text-quiet">
          {gettext("Pick the folder of an app in a Git repo on this computer.")}
          <%= if not AiToolReadiness.needs_setup?(@readiness) do %>
            {gettext("Your AI tool then reads the repo and suggests the rest.")}
          <% end %>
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
          <%!-- What the user sees when they press the button. The server can know of
          another folder already. --%>
          <input type="hidden" name={@form[:folder].name} value={@attrs["folder"]} />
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
    attrs = params |> Map.take([field]) |> TargetApps.change_draft()
    {:noreply, socket |> assign(:changed_elsewhere, false) |> show_draft(attrs, :validate)}
  end

  def handle_event("create", %{"target_app" => params}, socket) do
    attrs = Map.reject(params, &unused?/1)

    case TargetApps.create_from_draft(attrs) do
      {:ok, target_app} ->
        path = ~p"/target-apps/#{target_app}/test-plans/new"
        {:noreply, socket |> assign(:created, true) |> push_navigate(to: path)}

      {:error, :draft_changed} ->
        {:noreply, socket |> load_draft() |> assign(:changed_elsewhere, true)}

      {:error, changeset} ->
        attrs = attrs |> Map.delete("folder") |> TargetApps.change_draft()
        {:noreply, show_draft(socket, attrs, changeset)}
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
          {FolderChooser, map()}
          | {TargetApps, :draft_changed | Preparation.t()}
          | CommandTester.down(),
          Socket.t()
        ) :: {:noreply, Socket.t()}
  def handle_info({FolderChooser, folder}, socket) do
    :ok = TargetApps.choose_draft_folder(folder)

    {:noreply, socket |> load_draft() |> assign(:changed_elsewhere, false) |> check_ai_tool()}
  end

  # The new target app's screen is about to open.
  def handle_info({TargetApps, :draft_changed}, %{assigns: %{created: true}} = socket),
    do: {:noreply, socket}

  def handle_info({TargetApps, :draft_changed}, socket), do: {:noreply, load_draft(socket)}

  def handle_info({TargetApps, preparation}, socket) do
    {:noreply, CommandTester.report(socket, "command-tester", preparation)}
  end

  def handle_info({:DOWN, _monitor, :process, _pid, _reason} = down, socket) do
    {:noreply, CommandTester.report(socket, "command-tester", down)}
  end

  defp load_draft(socket) do
    %{attrs: attrs, suggestion: suggestion} = TargetApps.get_draft()
    socket |> assign(:suggestion, suggestion) |> show_draft(attrs, :validate)
  end

  defp show_draft(socket, attrs, changeset) do
    shown = Map.get(socket.assigns, :attrs, attrs)["folder"]
    socket = assign_form(socket, attrs, changeset)
    if attrs["folder"] == shown, do: socket, else: assign(socket, :changed_elsewhere, true)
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
