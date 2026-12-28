defmodule MonkeyPilotWeb.CommandTester do
  @moduledoc """
  The "Test commands" button, the question it asks first, and how the test goes.

      <div class="flex flex-wrap items-center gap-2">
        <.live_component module={CommandTester} id="command-tester" target_app={@target_app} />
      </div>

  It puts its button in the row around it, and everything else on a row below. The
  target app need not be saved.

  The test runs exactly what the question showed. When the settings change before the
  user answers, the question closes and the component says why.

  The screen hears how the test goes, and when the process that runs it crashes, so it
  passes both on:

      def handle_info({TargetApps, preparation}, socket) do
        {:noreply, CommandTester.report(socket, "command-tester", preparation)}
      end

      def handle_info({:DOWN, _monitor, :process, _pid, _reason} = down, socket) do
        {:noreply, CommandTester.report(socket, "command-tester", down)}
      end
  """

  use MonkeyPilotWeb, :live_component

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TestRuns
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @typedoc "The message of a monitor."
  @type down() :: {:DOWN, reference(), :process, pid(), term()}

  @doc "Shows the latest news about the test in the component `id`."
  @spec report(Socket.t(), String.t(), Preparation.t() | down()) :: Socket.t()
  def report(socket, id, %Preparation{} = preparation) do
    _ = send_update(__MODULE__, id: id, preparation: preparation)
    socket
  end

  def report(socket, id, {:DOWN, monitor, :process, _pid, _reason}) do
    _ = send_update(__MODULE__, id: id, down: monitor)
    socket
  end

  # What a test uses, so another one of these needs another question.
  @tested_settings [:folder, :url, :shell, :start_command, :reset_command]

  # `asking` is the target app that the question shows, or `nil` without a question.
  @impl Phoenix.LiveComponent
  @spec mount(Socket.t()) :: {:ok, Socket.t()}
  def mount(socket) do
    {:ok,
     assign(socket,
       asking: nil,
       changed: false,
       busy: false,
       crashed: false,
       preparation: nil,
       monitor: nil
     )}
  end

  @impl Phoenix.LiveComponent
  @spec update(map(), Socket.t()) :: {:ok, Socket.t()}
  def update(%{down: monitor}, %{assigns: %{monitor: monitor}} = socket) do
    {:ok, assign(socket, crashed: true, preparation: nil, monitor: nil)}
  end

  # Of a test that ended.
  def update(%{down: _monitor}, socket), do: {:ok, socket}

  def update(%{preparation: %{result: nil}} = assigns, socket),
    do: {:ok, assign(socket, assigns)}

  def update(%{preparation: _ended} = assigns, socket),
    do: {:ok, socket |> assign(assigns) |> stop_watching()}

  def update(assigns, socket), do: {:ok, socket |> assign(assigns) |> check_question()}

  defp check_question(%{assigns: %{asking: nil}} = socket), do: socket

  defp check_question(%{assigns: %{asking: asked, target_app: target_app}} = socket) do
    if Map.take(asked, @tested_settings) == Map.take(target_app, @tested_settings) do
      socket
    else
      # The result of an earlier test would contradict "nothing ran".
      preparation = if running?(socket.assigns.preparation), do: socket.assigns.preparation

      assign(socket,
        asking: nil,
        changed: true,
        busy: false,
        crashed: false,
        preparation: preparation
      )
    end
  end

  @impl Phoenix.LiveComponent
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <div id={@id} class="contents">
      <Joystick.button
        phx-click={JS.push_focus() |> JS.push("ask", target: @myself)}
        disabled={not testable?(@target_app) or running?(@preparation)}
      >
        {gettext("Test commands")}
      </Joystick.button>

      <Joystick.dialog
        :if={@asking}
        id={"#{@id}-question"}
        title={gettext("This erases the local data of %{name}", name: name(@asking))}
        on_cancel={JS.push("cancel", target: @myself)}
        alert
      >
        <p>
          {gettext("MonkeyPilot runs these commands, and then stops %{name} again:",
            name: name(@asking)
          )}
        </p>
        <p><code class="wrap-anywhere">{@asking.reset_command}</code></p>
        <p><code class="wrap-anywhere">{@asking.start_command}</code></p>
        <p class="text-text-quiet">{gettext("You can't undo the reset.")}</p>
        <:actions>
          <Joystick.button phx-click="cancel" phx-target={@myself}>
            {gettext("Cancel")}
          </Joystick.button>
          <Joystick.button variant={:main} phx-click="test" phx-target={@myself}>
            {gettext("Reset and test")}
          </Joystick.button>
        </:actions>
      </Joystick.dialog>

      <div
        :if={@changed or @busy or @crashed or @preparation}
        id={"#{@id}-progress"}
        aria-live="polite"
        class="order-last mt-1 flex basis-full flex-col gap-3"
      >
        <Joystick.message
          :if={@changed}
          kind={:warn}
          title={gettext("The settings changed, so nothing ran")}
        >
          {gettext("Check them, then test the commands again.")}
        </Joystick.message>
        <Joystick.message
          :if={@busy}
          kind={:warn}
          title={gettext("MonkeyPilot is already starting a target app")}
        >
          {gettext("It starts one at a time. Try again when it is done.")}
        </Joystick.message>
        <Joystick.message :if={@crashed} kind={:error} title={gettext("The test broke off")}>
          {gettext("Something went wrong in MonkeyPilot. Test the commands again.")}
        </Joystick.message>
        <.progress :if={@preparation} preparation={@preparation} myself={@myself} />
      </div>
    </div>
    """
  end

  attr :preparation, Preparation, required: true
  attr :myself, :any, required: true

  defp progress(assigns) do
    ~H"""
    <div :if={running?(@preparation)} class="flex items-center justify-between gap-3">
      <h2>{gettext("Testing the commands")}</h2>
      <Joystick.button variant={:stop} phx-click="stop" phx-target={@myself}>
        {gettext("Stop")}
      </Joystick.button>
    </div>
    <.result preparation={@preparation} />
    <Joystick.preparation_steps
      :if={running?(@preparation) or @preparation.steps[:stop] != :not_reached}
      name={name(@preparation.target_app)}
      steps={@preparation.steps}
    />
    <%= if @preparation.output != "" do %>
      <h2>{gettext("What the command said")}</h2>
      <Joystick.output command={@preparation.command} text={@preparation.output} />
    <% end %>
    """
  end

  attr :preparation, Preparation, required: true

  defp result(%{preparation: %{result: nil}} = assigns), do: ~H""

  defp result(%{preparation: %{result: :ready}} = assigns) do
    ~H"""
    <Joystick.message title={gettext("The commands work")}>
      {gettext("%{name} answered at %{url}. MonkeyPilot stopped it again.",
        name: name(@preparation.target_app),
        url: @preparation.target_app.url
      )}
    </Joystick.message>
    """
  end

  defp result(%{preparation: %{result: :stopped}} = assigns) do
    ~H"""
    <Joystick.message title={gettext("You stopped the test")}>
      {gettext("MonkeyPilot also stopped what the commands started.")}
    </Joystick.message>
    """
  end

  defp result(%{preparation: %{result: {:failed, failure}, target_app: target_app}} = assigns) do
    {title, text} = explain(failure, target_app)
    assigns = assign(assigns, title: title, text: text)

    ~H"""
    <Joystick.message kind={:error} title={@title}>{@text}</Joystick.message>
    """
  end

  defp explain(:already_answers, target_app) do
    {gettext("Something is already running at %{address}", address: address(target_app)),
     gettext("MonkeyPilot only stops what it started. Stop the other app, then test again.")}
  end

  defp explain(:shell_not_found, target_app) do
    {gettext("MonkeyPilot can't find the shell %{shell}", shell: target_app.shell),
     gettext("Use a shell on this computer, such as zsh, or its full path.")}
  end

  defp explain(:folder_missing, _target_app) do
    {gettext("The folder is gone"), gettext("Choose where it is now, then test again.")}
  end

  defp explain({:command_failed, :reset, status}, _target_app) do
    {gettext("The reset command didn't work"),
     gettext("It ended with exit status %{status}.", status: status)}
  end

  defp explain({:command_failed, :start, status}, target_app) do
    {gettext("The start command didn't work"),
     gettext("It ended with exit status %{status} before anything answered at %{url}.",
       status: status,
       url: target_app.url
     )}
  end

  defp explain({:no_answer, limit_ms}, target_app) do
    seconds = div(limit_ms, 1_000)

    {gettext("%{name} didn't answer", name: name(target_app)),
     ngettext(
       "The start command ran for %{count} second, but nothing answered at %{url}.",
       "The start command ran for %{count} seconds, but nothing answered at %{url}.",
       seconds,
       url: target_app.url
     )}
  end

  @impl Phoenix.LiveComponent
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("ask", _params, %{assigns: %{target_app: target_app}} = socket) do
    asking = if testable?(target_app), do: target_app
    {:noreply, assign(socket, asking: asking, changed: false)}
  end

  def handle_event("cancel", _params, socket), do: {:noreply, assign(socket, :asking, nil)}

  # A click can arrive after the dialog closed.
  def handle_event("test", _params, %{assigns: %{asking: nil}} = socket), do: {:noreply, socket}

  def handle_event("test", _params, %{assigns: %{asking: asked}} = socket) do
    # From before the test starts, so that no crash falls in between.
    socket = assign(socket, asking: nil, crashed: false, monitor: TargetApps.monitor())

    # A test run needs its target app for as long as it goes on.
    result =
      if TestRuns.in_progress(),
        do: {:error, :busy},
        else: TargetApps.test_commands(asked)

    case result do
      {:ok, preparation} ->
        {:noreply, assign(socket, preparation: preparation, busy: false)}

      {:error, :busy} ->
        {:noreply, socket |> assign(preparation: nil, busy: true) |> stop_watching()}
    end
  end

  def handle_event("stop", _params, socket) do
    :ok = TargetApps.stop_preparing(socket.assigns.preparation)
    {:noreply, socket}
  end

  defp stop_watching(%{assigns: %{monitor: nil}} = socket), do: socket

  defp stop_watching(%{assigns: %{monitor: monitor}} = socket) do
    _ = Process.demonitor(monitor, [:flush])
    assign(socket, :monitor, nil)
  end

  defp running?(preparation), do: preparation != nil and preparation.result == nil

  defp testable?(target_app) do
    target_app.folder != nil and TargetApps.local_url?(target_app.url || "") and
      TargetApps.missing_to_run(target_app) == []
  end

  defp name(target_app), do: target_app.name || Path.basename(target_app.folder)

  defp address(target_app) do
    uri = URI.parse(target_app.url)
    "#{uri.host}:#{uri.port}"
  end
end
