defmodule MonkeyPilot.TestRuns.TestRun do
  @moduledoc """
  One pass of a test plan against one release of its target app.

  `test_plan_text` is the run's own copy of the test plan. The run is in progress
  until it has an `ended_at`. From then on, `cause` says why it ended, `cause_detail`
  completes some causes, and `command` and `output` belong to a command that failed.

  The walk begins once the target app is ready. These fields describe it:

    * `walk_started_at` - when it began, or `nil` when nothing was tested
    * `seconds` - how long it took. During the walk, `MonkeyPilot.TestRuns` sets it to
      the time so far
    * `usage_usd` - what it used so far at list price, which is an estimate, not a charge
    * `current_step` - the number of the plan's step that the persona is at

  Two fields are not stored, and only `MonkeyPilot.TestRuns` sets them:

    * `counts` - how the expected results turned out, and how many bugs there are. An
      expected result without a record counts as not reached
    * `plan_changed` - whether the test plan has another text now
  """

  use Ecto.Schema

  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TestPlans.TestPlan
  alias MonkeyPilot.TestRuns.ExpectedResult
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.Step

  @typedoc """
  Why a test run ended. One that `:finished` has no cause.

  It was `:stopped` because of:

    * `:user` - the user asked
    * `:quit` - the user quit MonkeyPilot
    * `:time_limit` - the walk took the minutes in `cause_detail`
    * `:usage_limit` - the walk used the dollars in `cause_detail`
    * `:failed_actions` - as many actions in the browser failed in a row as `cause_detail` says

  It `:failed` because of:

    * `:busy` - MonkeyPilot was testing the commands of a target app
    * `:folder_missing`, `:shell_not_found`, and `:already_answers` - as in
      `t:MonkeyPilot.TargetApps.Preparation.failure/0`
    * `:reset_failed` and `:start_failed` - the command ended with the exit status in
      `cause_detail`
    * `:no_answer` - the target app did not answer within the seconds in `cause_detail`
    * `:no_browser` and `:browser_failed` - the browser could not be installed or opened.
      `cause_detail` is a sentence for the user
    * `:browser_lost` - the browser was gone during the walk
    * `:ai_tool_failed` - the AI tool broke during the walk. `cause_detail` is what it said,
      or `nil`
    * `:ai_tool_unfinished` - the AI tool ended the walk without finishing the test plan
    * `:crashed` - MonkeyPilot itself broke, or was cut off
  """
  @type cause() ::
          :user
          | :quit
          | :time_limit
          | :usage_limit
          | :failed_actions
          | :busy
          | :folder_missing
          | :shell_not_found
          | :already_answers
          | :reset_failed
          | :start_failed
          | :no_answer
          | :no_browser
          | :browser_failed
          | :browser_lost
          | :ai_tool_failed
          | :ai_tool_unfinished
          | :crashed

  @type counts() :: %{
          met: non_neg_integer(),
          not_met: non_neg_integer(),
          not_reached: non_neg_integer(),
          bugs: non_neg_integer()
        }

  @type t() :: %__MODULE__{
          id: integer() | nil,
          test_plan_id: integer() | nil,
          expected_results: [ExpectedResult.t()] | Ecto.Association.NotLoaded.t(),
          findings: [Finding.t()] | Ecto.Association.NotLoaded.t(),
          test_plan_text: String.t() | nil,
          capture_owner: String.t() | nil,
          label: String.t() | nil,
          release_at_start: Release.t() | nil,
          release_at_end: Release.t() | nil,
          steps: [Step.t()],
          state: :getting_ready | :running | :finished | :stopped | :failed | nil,
          cause: cause() | nil,
          cause_detail: String.t() | nil,
          command: String.t() | nil,
          output: String.t() | nil,
          walk_started_at: DateTime.t() | nil,
          seconds: non_neg_integer() | nil,
          usage_usd: float() | nil,
          model: String.t() | nil,
          viewport_width: pos_integer() | nil,
          viewport_height: pos_integer() | nil,
          current_step: pos_integer() | nil,
          counts: counts() | nil,
          plan_changed: boolean() | nil,
          ended_at: DateTime.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "test_runs" do
    field :test_plan_text, :string

    # Not the id, because ids repeat after the user goes back to an older copy of the
    # database, and the captures of both copies share a folder.
    field :capture_owner, :string, autogenerate: {Ecto.UUID, :generate, []}
    field :label, :string
    field :state, Ecto.Enum, values: [:getting_ready, :running, :finished, :stopped, :failed]

    field :cause, Ecto.Enum,
      values: [
        :user,
        :quit,
        :time_limit,
        :usage_limit,
        :failed_actions,
        :busy,
        :folder_missing,
        :shell_not_found,
        :already_answers,
        :reset_failed,
        :start_failed,
        :no_answer,
        :no_browser,
        :browser_failed,
        :browser_lost,
        :ai_tool_failed,
        :ai_tool_unfinished,
        :crashed
      ]

    field :cause_detail, :string
    field :command, :string
    field :output, :string
    field :walk_started_at, :utc_datetime
    field :seconds, :integer
    field :usage_usd, :float
    field :model, :string
    field :viewport_width, :integer
    field :viewport_height, :integer
    field :current_step, :integer
    field :ended_at, :utc_datetime
    field :counts, :map, virtual: true
    field :plan_changed, :boolean, virtual: true

    embeds_one :release_at_start, Release, on_replace: :update
    embeds_one :release_at_end, Release, on_replace: :update
    embeds_many :steps, Step, on_replace: :delete

    belongs_to :test_plan, TestPlan
    has_many :expected_results, ExpectedResult, preload_order: [asc: :number]
    has_many :findings, Finding, preload_order: [asc: :id]

    timestamps(type: :utc_datetime)
  end
end
