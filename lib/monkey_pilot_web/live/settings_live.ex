defmodule MonkeyPilotWeb.SettingsLive do
  @moduledoc """
  The settings that apply to every target app.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilotWeb.AiToolReadiness
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(_params, _session, socket) do
    {:ok, socket |> assign(:page_title, gettext("Settings")) |> AiToolReadiness.check()}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    assigns = assign(assigns, :state, AiToolReadiness.state(assigns.readiness))

    ~H"""
    <Layouts.app flash={@flash} target_apps={@target_apps} current={:settings}>
      <div class="flex max-w-[720px] flex-col gap-3.5">
        <div>
          <h1>{gettext("Settings")}</h1>
          <p class="text-text-quiet">{gettext("These apply to every target app.")}</p>
        </div>
        <section class="flex flex-col gap-3 border-t-3 border-line pt-3.5">
          <h2>{gettext("AI tool")}</h2>
          <div class="flex items-center justify-between gap-4">
            <div>
              <p class="font-bold">{gettext("Claude Code")}</p>
              <p aria-live="polite">{AiToolReadiness.summary(@state)}</p>
            </div>
            <Joystick.button navigate={~p"/settings/ai-tool"}>
              {if AiToolReadiness.needs_setup?(@state),
                do: gettext("Set up AI tool"),
                else: gettext("Change AI tool")}
            </Joystick.button>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
