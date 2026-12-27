defmodule MonkeyPilotWeb.Joystick.Composites.TargetAppFields do
  @moduledoc """
  The fields with a target app's settings, for the form that adds one and the form
  that changes one. The folder is not a field. See
  `MonkeyPilotWeb.Joystick.Composites.FolderRow`.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :form, Phoenix.HTML.Form, required: true
  attr :name_help, :string, default: nil, doc: "A short explanation below the name"

  @spec target_app_fields(Socket.assigns()) :: Rendered.t()
  def target_app_fields(assigns) do
    ~H"""
    <div class="flex flex-col gap-3">
      <Joystick.field field={@form[:name]} label={gettext("Name")} help={@name_help} />
      <Joystick.field
        field={@form[:url]}
        label={gettext("URL")}
        help={gettext("Only addresses on this computer.")}
        code
      />
      <Joystick.field field={@form[:expected_branch]} label={gettext("Expected branch")} code />
      <h2 class="mt-1.5 border-t-3 border-line pt-3.5 text-[20px]">
        {gettext("Before every run, MonkeyPilot stops, resets, and starts the app")}
      </h2>
      <Joystick.field field={@form[:shell]} label={gettext("Shell")} code />
      <Joystick.field field={@form[:start_command]} label={gettext("Start command")} code />
      <Joystick.field
        field={@form[:reset_command]}
        label={gettext("Reset command")}
        help={gettext("This erases the local data of the app.")}
        code
      />
      <Joystick.field
        field={@form[:starting_state]}
        label={gettext("Starting state")}
        help={gettext("What the app looks like right after a reset.")}
      />
    </div>
    """
  end
end
