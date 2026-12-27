defmodule MonkeyPilotWeb.TestRunBlock do
  @moduledoc """
  Says why a test run can't start, and offers what helps. A screen that uses it handles
  the event `check_again`.
  """
  use MonkeyPilotWeb, :html

  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilotWeb.AiToolReadiness
  alias MonkeyPilotWeb.TargetAppLive
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :block, :any, required: true, doc: "As `t:MonkeyPilot.TestRuns.block/0`"
  attr :target_app, TargetApp, required: true
  attr :run_in_progress, :any, required: true, doc: "The `TestRun` or `nil`"

  @spec block(Socket.assigns()) :: Rendered.t()
  def block(assigns) do
    {title, text} = explain(assigns.block, assigns.target_app)
    assigns = assign(assigns, title: title, text: text)

    ~H"""
    <Joystick.message kind={:error} title={@title}>
      {@text}
      <:action>
        <%= case @block do %>
          <% :run_in_progress -> %>
            <Joystick.button :if={@run_in_progress} navigate={~p"/test-runs/#{@run_in_progress}"}>
              {gettext("Show run")}
            </Joystick.button>
          <% {:ai_tool, _readiness} -> %>
            <Joystick.button navigate={~p"/settings/ai-tool"}>{gettext("Set up AI tool")}</Joystick.button>
            <Joystick.button phx-click="check_again">{gettext("Check again")}</Joystick.button>
          <% reason when reason in [:folder_missing, :shell_not_found] or elem(reason, 0) == :missing -> %>
            <Joystick.button navigate={~p"/target-apps/#{@target_app}"}>
              {gettext("Change target app")}
            </Joystick.button>
          <% _reason -> %>
            <Joystick.button variant={:main} phx-click="check_again">
              {gettext("Check again")}
            </Joystick.button>
        <% end %>
      </:action>
    </Joystick.message>
    """
  end

  defp explain(:run_in_progress, _target_app) do
    {gettext("Another run is in progress"), gettext("Only one run happens at a time.")}
  end

  defp explain(:busy, _target_app) do
    {gettext("MonkeyPilot is testing the commands of a target app"),
     gettext("Wait until it is done, then check again.")}
  end

  defp explain({:missing, settings}, target_app) do
    {gettext("MonkeyPilot can't run %{name} yet", name: target_app.name),
     gettext("Still missing: %{settings}.",
       settings: Enum.map_join(settings, ", ", &TargetAppLive.setting_name/1)
     )}
  end

  defp explain(:already_answers, target_app) do
    uri = URI.parse(target_app.url)

    {gettext("Something is already running at %{address}", address: "#{uri.host}:#{uri.port}"),
     gettext("MonkeyPilot only stops what it started. Stop the other app, then check again.")}
  end

  defp explain(:folder_missing, target_app) do
    {gettext("The folder of %{name} is gone", name: target_app.name),
     gettext("Choose where it is now.")}
  end

  defp explain(:shell_not_found, target_app) do
    {gettext("MonkeyPilot can't find the shell %{shell}", shell: target_app.shell),
     gettext("Use a shell on this computer, such as zsh, or its full path.")}
  end

  defp explain(:git_not_found, _target_app) do
    {gettext("MonkeyPilot can't find Git"), gettext("Install Git, then check again.")}
  end

  defp explain({:git, message}, _target_app) do
    {gettext("Git can't say which release this is"), message}
  end

  defp explain({:ai_tool, readiness}, _target_app) do
    {gettext("Your AI tool isn't ready"), AiToolReadiness.summary(readiness)}
  end

  # This screen is about to close.
  defp explain(:test_plan_deleted, _target_app) do
    {gettext("This test plan was deleted"), gettext("There is nothing to run.")}
  end
end
