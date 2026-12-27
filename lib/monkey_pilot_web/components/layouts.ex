defmodule MonkeyPilotWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use MonkeyPilotWeb, :html

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders the app's frame, with the sidebar on the left and the screen's own
  content beside it. Every screen starts with it.

  ## Examples

      <Layouts.app flash={@flash} target_apps={@target_apps}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :target_apps, :list,
    required: true,
    doc: "the target apps, which `MonkeyPilotWeb.Frame` assigns"

  attr :current, :any,
    default: nil,
    doc: "the sidebar entry of this screen, as `Joystick.sidebar` takes it"

  attr :ask_first, :boolean,
    default: false,
    doc: """
    whether the sidebar sends the event `leave` with a path as `to`, instead of
    opening the screen. Use it while the user has something unsaved
    """

  slot :column, doc: "a second column, between the sidebar and the content"
  slot :inner_block, required: true

  @spec app(Socket.assigns()) :: Rendered.t()
  def app(assigns) do
    ~H"""
    <Joystick.window>
      <:sidebar>
        <Joystick.sidebar
          target_apps={@target_apps}
          target_app_path={&~p"/target-apps/#{&1.id}"}
          test_plan_path={&~p"/test-plans/#{&1.id}"}
          new_test_plan_path={&~p"/target-apps/#{&1.id}/test-plans/new"}
          add_target_app_path={~p"/target-apps/new"}
          settings_path={~p"/settings"}
          current={@current}
          ask_first={@ask_first}
        />
      </:sidebar>
      <:column :if={@column != []}>{render_slot(@column)}</:column>
      {render_slot(@inner_block)}
    </Joystick.window>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash messages, and says so when the page loses its connection.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  @spec flash_group(Socket.assigns()) :: Rendered.t()
  def flash_group(assigns) do
    ~H"""
    <div id="flash-group" aria-live="polite" class="fixed top-4 right-4 z-50 grid w-96 gap-3">
      <Joystick.flash kind={:info} flash={@flash} />
      <Joystick.flash kind={:error} flash={@flash} />

      <Joystick.flash
        id="client-error"
        kind={:error}
        title={gettext("Lost the connection to MonkeyPilot")}
        phx-disconnected={JS.remove_attribute("hidden", to: ".phx-client-error #client-error")}
        phx-connected={JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Trying to reconnect")}
      </Joystick.flash>

      <Joystick.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={JS.remove_attribute("hidden", to: ".phx-server-error #server-error")}
        phx-connected={JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Trying to reconnect")}
      </Joystick.flash>
    </div>
    """
  end
end
