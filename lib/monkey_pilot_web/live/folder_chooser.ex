defmodule MonkeyPilotWeb.FolderChooser do
  @moduledoc """
  Lets the user choose a target app's folder, with the system's picker in the Tauri
  shell and by typing a path in a plain browser.

      <.live_component module={FolderChooser} id="folder" folder={@folder} />

  It explains why a folder is refused. When one is accepted, the screen gets the
  message `{MonkeyPilotWeb.FolderChooser, folder}`, with the result of
  `MonkeyPilot.TargetApps.inspect_folder/1`. The screen then passes the new path
  back in as `folder`.

  Pass `problem` to show what is wrong with the folder that the screen has. It stays
  until the screen passes another one.
  """

  use MonkeyPilotWeb, :live_component

  alias MonkeyPilot.TargetApps
  alias MonkeyPilotWeb.FolderPicker
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveComponent
  @spec mount(Socket.t()) :: {:ok, Socket.t()}
  def mount(socket),
    do: {:ok, assign(socket, typing: false, typed: "", problem: nil, refused: nil)}

  @impl Phoenix.LiveComponent
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <div id={@id} class="flex flex-col gap-3">
      <Joystick.folder_row
        path_display={@folder && display(@folder)}
        errors={if @typing, do: [], else: errors(@refused || @problem)}
      >
        <Joystick.button phx-click="choose" phx-target={@myself}>
          {if @folder, do: gettext("Choose another folder"), else: gettext("Choose folder")}
        </Joystick.button>
      </Joystick.folder_row>

      <form
        :if={@typing}
        id={"#{@id}-path-form"}
        phx-change="type"
        phx-submit="use_typed"
        phx-target={@myself}
        class="flex flex-col gap-3"
      >
        <Joystick.field
          id={"#{@id}-path"}
          name="path"
          label={gettext("Folder")}
          value={@typed}
          errors={errors(@refused)}
          code
          help={gettext("The path of a folder in a Git repo, such as ~/code/flick.")}
          autocomplete="off"
          phx-mounted={JS.focus()}
        />
        <div class="flex justify-end gap-2">
          <Joystick.button phx-click="cancel" phx-target={@myself}>
            {gettext("Cancel")}
          </Joystick.button>
          <Joystick.button type="submit">{gettext("Use this folder")}</Joystick.button>
        </div>
      </form>
    </div>
    """
  end

  @impl Phoenix.LiveComponent
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("choose", _params, socket) do
    if FolderPicker.available?() do
      {:noreply, start_async(socket, :pick, &FolderPicker.pick/0)}
    else
      typed = if socket.assigns.folder, do: display(socket.assigns.folder), else: ""
      {:noreply, assign(socket, typing: true, typed: typed, refused: nil)}
    end
  end

  def handle_event("cancel", _params, socket) do
    {:noreply, assign(socket, typing: false, refused: nil)}
  end

  def handle_event("type", %{"path" => path}, socket) do
    {:noreply, assign(socket, typed: path, refused: nil)}
  end

  def handle_event("use_typed", %{"path" => path}, socket) do
    {:noreply, socket |> assign(:typed, path) |> use_folder(String.trim(path))}
  end

  @impl Phoenix.LiveComponent
  @spec handle_async(:pick, {:ok, {:ok, Path.t()} | :cancelled} | {:exit, term()}, Socket.t()) ::
          {:noreply, Socket.t()}
  def handle_async(:pick, {:ok, {:ok, path}}, socket), do: {:noreply, use_folder(socket, path)}
  def handle_async(:pick, _cancelled, socket), do: {:noreply, socket}

  defp use_folder(socket, path) do
    case TargetApps.inspect_folder(path) do
      {:ok, folder} ->
        send(self(), {__MODULE__, folder})
        assign(socket, typing: false, refused: nil)

      {:error, problem} ->
        assign(socket, :refused, problem)
    end
  end

  # Shortened with `~`, as developers write it.
  defp display(folder) do
    home = System.user_home()

    if home && String.starts_with?(folder, home <> "/"),
      do: "~" <> String.replace_prefix(folder, home, ""),
      else: folder
  end

  defp errors(nil), do: []
  defp errors(problem), do: [explain(problem)]

  defp explain(:not_a_full_path), do: gettext("Type the whole path, starting with / or ~.")
  defp explain(:missing), do: gettext("There is no folder at this path.")

  defp explain(:not_in_a_git_repo) do
    gettext(
      "This folder is not in a Git repo. MonkeyPilot needs one to know which commit it tests."
    )
  end

  defp explain(:git_not_found),
    do: gettext("MonkeyPilot can't find Git. Install it, then try again.")

  defp explain({:git, output}) do
    gettext("Git can't read this folder. It said: %{output}", output: output)
  end
end
