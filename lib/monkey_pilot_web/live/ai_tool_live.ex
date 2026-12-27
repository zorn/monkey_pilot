defmodule MonkeyPilotWeb.AiToolLive do
  @moduledoc """
  The screen that says whether the AI tool is ready, and what to do when it is not.
  """
  use MonkeyPilotWeb, :live_view

  alias MonkeyPilotWeb.AiToolReadiness
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec mount(map(), map(), Socket.t()) :: {:ok, Socket.t()}
  def mount(_params, _session, socket) do
    {:ok,
     socket |> assign(:page_title, gettext("Set up your AI tool")) |> AiToolReadiness.check()}
  end

  @impl Phoenix.LiveView
  @spec handle_event(String.t(), map(), Socket.t()) :: {:noreply, Socket.t()}
  def handle_event("check_again", _params, socket) do
    {:noreply, AiToolReadiness.check(socket)}
  end

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    assigns = assign(assigns, :state, AiToolReadiness.state(assigns.readiness))

    ~H"""
    <Layouts.app flash={@flash} target_apps={@target_apps} current={:settings}>
      <div class="flex max-w-[720px] flex-col gap-3">
        <div>
          <Joystick.button navigate={~p"/settings"}>&lsaquo; {gettext("Settings")}</Joystick.button>
        </div>
        <h1 id="ai-tool-title">{gettext("Set up your AI tool")}</h1>
        <p>
          {gettext(
            "Choose what MonkeyPilot uses to walk your app and write reports. You can change it later in Settings."
          )}
        </p>
        <div role="radiogroup" aria-labelledby="ai-tool-title">
          <Joystick.option
            id="ai-tool-claude-code"
            name="ai_tool"
            value="claude_code"
            label={gettext("Claude Code")}
            description={AiToolReadiness.summary(@state)}
            checked
          >
            <:more :if={AiToolReadiness.needs_setup?(@state)}><.next_step state={@state} /></:more>
          </Joystick.option>
          <Joystick.option
            id="ai-tool-openai"
            name="ai_tool"
            value="openai"
            label={gettext("OpenAI")}
            description={gettext("Not available yet.")}
            disabled
          />
          <Joystick.option
            id="ai-tool-local-model"
            name="ai_tool"
            value="local_model"
            label={gettext("Local model")}
            description={gettext("Not available yet.")}
            disabled
          />
        </div>
        <div class="flex flex-wrap items-center gap-2">
          <Joystick.button :if={@state == :ready} variant={:main} navigate={~p"/settings"}>
            {gettext("Use Claude Code")}
          </Joystick.button>
          <Joystick.button
            id="check-again"
            variant={if AiToolReadiness.needs_setup?(@state), do: :main, else: :plain}
            disabled={@state == :checking}
            phx-click="check_again"
          >
            {gettext("Check again")}
          </Joystick.button>
        </div>
      </div>
    </Layouts.app>
    """
  end

  attr :state, :atom, required: true

  defp next_step(assigns) do
    {instructions, command} = next_step_for(assigns.state)
    assigns = assign(assigns, instructions: instructions, command: command)

    ~H"""
    <p>{@instructions}</p>
    <code class="mt-2.5 block border-3 border-line bg-field px-3.5 py-2 font-code text-[13px] wrap-anywhere select-all">{@command}</code>
    """
  end

  defp next_step_for(:not_installed) do
    {gettext("To install it, run this command in a terminal. Then check again."),
     "curl -fsSL https://claude.ai/install.sh | bash"}
  end

  defp next_step_for(:not_signed_in) do
    {gettext(
       "To sign in, run this command in a terminal. Then check again. MonkeyPilot never sees your password."
     ), "claude auth login"}
  end

  defp next_step_for(:could_not_check) do
    {gettext(
       "MonkeyPilot got no usable answer. To see what is wrong, run this command in a terminal. If the command fails, update Claude Code. Then check again."
     ), "claude auth status"}
  end
end
