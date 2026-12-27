defmodule MonkeyPilotWeb.Joystick.Composites.Sidebar do
  @moduledoc """
  The sidebar, the first column of the window.

  It lists each target app with its test plans and "New test plan", then "Add
  target app", and "Settings" sits at the bottom. An entry without a path is dimmed
  and does nothing.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :target_apps, :list,
    default: [],
    doc: """
    The target apps to list, each with an `id`, a `name`, and `test_plans`. A test
    plan has an `id`, a `title`, and a `status`, which is the kind and the words of a
    `Joystick.status`
    """

  attr :target_app_path, :any,
    default: nil,
    doc: "A function that returns the path of a target app"

  attr :test_plan_path, :any, default: nil, doc: "A function that returns the path of a test plan"

  attr :new_test_plan_path, :any,
    default: nil,
    doc: "A function that returns the path to a new test plan for a target app"

  attr :add_target_app_path, :string, default: nil
  attr :settings_path, :string, default: nil

  attr :current, :any,
    default: nil,
    doc: """
    The entry whose screen is shown: `:add_target_app`, `:settings`,
    `{:target_app, id}`, `{:test_plan, id}`, or `{:new_test_plan, target_app_id}`
    """

  attr :ask_first, :boolean,
    default: false,
    doc: "Whether its entries ask before they leave the screen, as in `Joystick.sidebar_entry`"

  @spec sidebar(Socket.assigns()) :: Rendered.t()
  def sidebar(assigns) do
    ~H"""
    <nav aria-label={gettext("Sidebar")} class="joystick-sidebar">
      <div :for={target_app <- @target_apps} class="flex flex-col gap-0.75">
        <Joystick.sidebar_entry
          ask_first={@ask_first}
          navigate={@target_app_path && @target_app_path.(target_app)}
          current={@current == {:target_app, target_app.id}}
        >
          {target_app.name}
        </Joystick.sidebar_entry>
        <Joystick.sidebar_entry
          :for={%{status: {kind, words}} = test_plan <- target_app.test_plans}
          ask_first={@ask_first}
          variant={:test_plan}
          navigate={@test_plan_path && @test_plan_path.(test_plan)}
          current={@current == {:test_plan, test_plan.id}}
        >
          {test_plan.title}
          <Joystick.status kind={kind}>{words}</Joystick.status>
        </Joystick.sidebar_entry>
        <Joystick.sidebar_entry
          ask_first={@ask_first}
          variant={:test_plan}
          navigate={@new_test_plan_path && @new_test_plan_path.(target_app)}
          current={@current == {:new_test_plan, target_app.id}}
        >
          {gettext("New test plan")}
        </Joystick.sidebar_entry>
      </div>
      <Joystick.sidebar_entry
        ask_first={@ask_first}
        navigate={@add_target_app_path}
        current={@current == :add_target_app}
      >
        {gettext("Add target app")}
      </Joystick.sidebar_entry>
      <div class="mt-auto">
        <Joystick.sidebar_entry
          ask_first={@ask_first}
          navigate={@settings_path}
          current={@current == :settings}
        >
          {gettext("Settings")}
        </Joystick.sidebar_entry>
      </div>
    </nav>
    """
  end
end
