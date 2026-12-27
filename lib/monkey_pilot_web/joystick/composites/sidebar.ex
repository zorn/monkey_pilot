defmodule MonkeyPilotWeb.Joystick.Composites.Sidebar do
  @moduledoc """
  The sidebar, the first column of the window.

  It lists the target apps and ends with "Add target app", and "Settings" sits at
  the bottom. An entry without a path is dimmed and does nothing.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :target_apps, :list,
    default: [],
    doc: "The target apps to list, each with an `id` and a `name`"

  attr :target_app_path, :any,
    default: nil,
    doc: "A function that returns the path of a target app"

  attr :add_target_app_path, :string, default: nil
  attr :settings_path, :string, default: nil

  attr :current, :any,
    default: nil,
    doc: "The entry whose screen is shown: `:add_target_app`, `:settings`, or `{:target_app, id}`"

  @spec sidebar(Socket.assigns()) :: Rendered.t()
  def sidebar(assigns) do
    ~H"""
    <nav aria-label={gettext("Sidebar")} class="joystick-sidebar">
      <Joystick.sidebar_entry
        :for={target_app <- @target_apps}
        navigate={@target_app_path && @target_app_path.(target_app)}
        current={@current == {:target_app, target_app.id}}
      >
        {target_app.name}
      </Joystick.sidebar_entry>
      <Joystick.sidebar_entry
        navigate={@add_target_app_path}
        current={@current == :add_target_app}
      >
        {gettext("Add target app")}
      </Joystick.sidebar_entry>
      <div class="mt-auto">
        <Joystick.sidebar_entry navigate={@settings_path} current={@current == :settings}>
          {gettext("Settings")}
        </Joystick.sidebar_entry>
      </div>
    </nav>
    """
  end
end
