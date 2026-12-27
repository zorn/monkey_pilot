defmodule MonkeyPilotWeb.Joystick.Composites.PlanColumn do
  @moduledoc """
  The column beside the sidebar, for the selected test plan and its test runs.

  It goes into the `column` slot of `MonkeyPilotWeb.Joystick.Layouts.Window`.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :test_plan_path, :string,
    required: true,
    doc: "`nil` dims the entry, for a test plan that is gone"

  attr :ask_first, :boolean,
    default: false,
    doc: "Whether its entries ask before they leave the screen, as in `Joystick.sidebar_entry`"

  @spec plan_column(Socket.assigns()) :: Rendered.t()
  def plan_column(assigns) do
    ~H"""
    <nav aria-label={gettext("Test plan and runs")} class="joystick-column">
      <Joystick.sidebar_entry navigate={@test_plan_path} ask_first={@ask_first} current>
        <svg
          aria-hidden="true"
          width="16"
          height="18"
          viewBox="0 0 16 18"
          fill="none"
          stroke="currentColor"
          stroke-width="1.4"
        >
          <path d="M1.5 1.5h8.5l4.5 4.5v10.5h-13z M4.5 8.5h7 M4.5 12h7" />
        </svg>
        {gettext("Test plan")}
      </Joystick.sidebar_entry>
      <div class="flex items-center justify-between pt-3 pb-1.5 pl-2.5">
        <h2>{gettext("Runs")}</h2>
      </div>
      <p class="px-3 text-[12.5px] text-text-quiet">{gettext("No runs yet.")}</p>
      <img
        src="/images/joystick/parked.svg"
        alt=""
        width="222"
        height="114"
        class="mt-auto flex-none self-center"
      />
    </nav>
    """
  end
end
