defmodule MonkeyPilotWeb.SettingsSuggestionStatus do
  @moduledoc """
  Says above the form for a new target app what the AI tool is doing for it, or why it
  suggests nothing.

      <SettingsSuggestionStatus.status
        readiness={@readiness}
        folder={@attrs["folder"]}
        suggestion={@suggestion}
      />

  The screen handles the events `"stop_suggesting"` and `"suggest_again"`.
  """

  use MonkeyPilotWeb, :html

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :readiness, :atom, required: true, doc: "`:checking`, or a readiness of the AI tool"
  attr :folder, :string, required: true, doc: "The folder's path, or `nil`"
  attr :suggestion, :any, required: true, doc: "As `MonkeyPilot.TargetApps.get_draft/0` has it"

  @spec status(Socket.assigns()) :: Rendered.t()
  def status(assigns) do
    ~H"""
    <div id="settings-suggestion" aria-live="polite" class="flex flex-col gap-3 empty:hidden">
      <.text state={state(assigns)} />
      <Joystick.message
        :if={erases_data?(@suggestion)}
        kind={:warn}
        title={gettext("A reset erases your own local data")}
      >
        {gettext(
          "Claude Code found no way to run this app with separate data. Each test run erases what you have in it on this computer."
        )}
      </Joystick.message>
    </div>
    """
  end

  # It knows only what its own reset command does.
  defp erases_data?(%{separate_data: false, settings: %{"reset_command" => _command}}), do: true
  defp erases_data?(_suggestion), do: false

  defp state(%{suggestion: :reading}), do: :reading

  defp state(%{suggestion: %{outcome: :suggested, settings: settings}}) when settings == %{},
    do: :nothing_to_fill

  defp state(%{suggestion: %{outcome: :suggested}}), do: :suggested
  defp state(%{readiness: :checking, folder: nil}), do: :nothing_to_say
  defp state(%{readiness: :checking}), do: :checking
  defp state(%{readiness: :ready, suggestion: nil}), do: :nothing_to_say
  defp state(%{readiness: :ready, suggestion: %{outcome: outcome}}), do: outcome
  defp state(_not_ready), do: :not_ready

  attr :state, :atom, required: true

  defp text(%{state: :nothing_to_say} = assigns), do: ~H""

  defp text(%{state: :checking} = assigns) do
    ~H"""
    <p class="text-text-quiet">{gettext("Checking whether Claude Code is ready.")}</p>
    """
  end

  defp text(%{state: :suggested} = assigns) do
    ~H"""
    <p class="text-text-quiet">
      {gettext("Claude Code read the repo and suggested the values below. Change any of them.")}
    </p>
    """
  end

  defp text(%{state: :nothing_to_fill} = assigns) do
    ~H"""
    <p class="text-text-quiet">
      {gettext("Claude Code read the repo, but you filled in every setting that it suggests.")}
    </p>
    """
  end

  defp text(%{state: :not_ready} = assigns) do
    ~H"""
    <Joystick.message title={gettext("Set up your AI tool first, and it can fill this in.")}>
      {gettext("It reads the repo and suggests the URL and commands.")}
      <:action>
        <Joystick.button navigate={~p"/settings/ai-tool"}>{gettext("Set up AI tool")}</Joystick.button>
      </:action>
    </Joystick.message>
    """
  end

  defp text(%{state: :reading} = assigns) do
    ~H"""
    <Joystick.message title={gettext("Claude Code is reading the repo")}>
      {gettext(
        "It suggests the URL and commands when it is done, and keeps what you type. You can fill in the form or leave this screen while it works."
      )}
      <:action>
        <Joystick.button phx-click="stop_suggesting">{gettext("Stop")}</Joystick.button>
      </:action>
    </Joystick.message>
    """
  end

  defp text(assigns) do
    {kind, title} = explain(assigns.state)
    assigns = assign(assigns, kind: kind, title: title)

    ~H"""
    <Joystick.message kind={@kind} title={@title}>
      {gettext("Fill in the form by hand, or let it read the repo again.")}
      <:action>
        <Joystick.button phx-click="suggest_again">{gettext("Try again")}</Joystick.button>
      </:action>
    </Joystick.message>
    """
  end

  defp explain(:stopped), do: {:info, gettext("You stopped Claude Code")}
  defp explain(:nothing_found), do: {:info, gettext("Claude Code found no settings in the repo")}
  defp explain(:time_limit), do: {:warn, gettext("Claude Code took too long, so it was stopped")}
  defp explain(:usage_limit), do: {:warn, gettext("Claude Code reached its usage limit")}
  defp explain(:failed), do: {:error, gettext("Claude Code could not suggest anything")}
end
