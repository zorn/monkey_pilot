defmodule MonkeyPilotWeb.TargetAppLive do
  @moduledoc """
  The screen of one target app, which says what it still needs before a test run.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilotWeb.CommandTester
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(%{"id" => id}, _session, socket) do
    target_app = TargetApps.get_target_app!(id)

    {:ok,
     assign(socket,
       page_title: target_app.name,
       target_app: target_app,
       missing: TargetApps.missing_to_run(target_app)
     )}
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
        <Joystick.message
          :if={@missing != []}
          kind={:warn}
          title={gettext("MonkeyPilot can't run this target app yet")}
        >
          {gettext("Still missing: %{settings}.",
            settings: Enum.map_join(@missing, ", ", &setting_name/1)
          )}
        </Joystick.message>
        <div class="flex flex-wrap items-center gap-2">
          <.live_component module={CommandTester} id="command-tester" target_app={@target_app} />
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl Phoenix.LiveView
  @spec handle_info({TargetApps, Preparation.t()}, Socket.t()) :: {:noreply, Socket.t()}
  def handle_info({TargetApps, preparation}, socket) do
    {:noreply, CommandTester.report(socket, "command-tester", preparation)}
  end

  defp setting_name(:shell), do: gettext("shell")
  defp setting_name(:start_command), do: gettext("start command")
  defp setting_name(:reset_command), do: gettext("reset command")
end
