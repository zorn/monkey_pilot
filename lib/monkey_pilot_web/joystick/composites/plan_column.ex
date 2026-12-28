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

  attr :run_path, :string,
    default: nil,
    doc: "The path that starts a run. Without it, Run is disabled"

  attr :runs, :list,
    default: [],
    doc: """
    The runs to list, newest first, each with an `id`, a `path`, a `title_display`, a
    `release_display`, and a `status`, which is the kind and the words of a
    `Joystick.status`
    """

  attr :current, :any,
    default: :test_plan,
    doc: "The entry whose screen is shown: `:test_plan`, `:new_run`, or `{:run, id}`"

  attr :ask_first, :boolean,
    default: false,
    doc: "Whether its entries ask before they leave the screen, as in `Joystick.sidebar_entry`"

  slot :note, doc: "Something to know about running the plan now, such as why Run is disabled"

  @spec plan_column(Socket.assigns()) :: Rendered.t()
  def plan_column(assigns) do
    ~H"""
    <nav aria-label={gettext("Test plan and runs")} class="joystick-column">
      <Joystick.sidebar_entry
        navigate={@test_plan_path}
        ask_first={@ask_first}
        current={@current == :test_plan}
      >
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
        <Joystick.button
          variant={if @run_path, do: :main, else: :plain}
          navigate={@run_path}
          disabled={@run_path == nil}
        >
          {gettext("Run")}
        </Joystick.button>
      </div>
      <p :for={note <- @note} class="px-3 text-[12.5px] text-text-quiet">{render_slot(note)}</p>
      <div :if={@current == :new_run} class="joystick-entry joystick-entry-lines" aria-current="page">
        <b>{gettext("New run")}</b>
        <Joystick.status kind={:never}>{gettext("Not started")}</Joystick.status>
      </div>
      <p :if={@runs == [] and @current != :new_run} class="px-3 text-[12.5px] text-text-quiet">
        {gettext("No runs yet.")}
      </p>
      <Joystick.sidebar_entry
        :for={%{status: {kind, words}} = run <- @runs}
        variant={:lines}
        navigate={run.path}
        ask_first={@ask_first}
        current={@current == {:run, run.id}}
      >
        <b>{run.title_display}</b>
        <Joystick.status kind={kind}>{words}</Joystick.status>
        <span>{run.release_display}</span>
      </Joystick.sidebar_entry>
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
