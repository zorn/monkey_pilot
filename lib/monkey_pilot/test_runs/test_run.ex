defmodule MonkeyPilot.TestRuns.TestRun do
  @moduledoc """
  One pass of a test plan against one release of its target app.

  `test_plan_text` is the run's own copy of the test plan. The run is in progress
  until it has an `ended_at`. From then on, `cause` says why it ended, `cause_detail`
  completes some causes, and `command` and `output` belong to a command that failed.
  """

  use Ecto.Schema

  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TestPlans.TestPlan
  alias MonkeyPilot.TestRuns.Step

  @typedoc """
  Why a test run ended.

  It was `:stopped` because of:

    * `:user` - the user asked
    * `:quit` - the user quit MonkeyPilot
    * `:no_walk_yet` - the target app was ready, but MonkeyPilot can't follow a test plan yet

  It `:failed` because of:

    * `:busy` - MonkeyPilot was testing the commands of a target app
    * `:folder_missing`, `:shell_not_found`, and `:already_answers` - as in
      `t:MonkeyPilot.TargetApps.Preparation.failure/0`
    * `:reset_failed` and `:start_failed` - the command ended with the exit status in
      `cause_detail`
    * `:no_answer` - the target app did not answer within the seconds in `cause_detail`
    * `:no_browser` and `:browser_failed` - the browser could not be installed or opened.
      `cause_detail` is a sentence for the user
    * `:crashed` - MonkeyPilot itself broke, or was cut off
  """
  @type cause() ::
          :user
          | :quit
          | :no_walk_yet
          | :busy
          | :folder_missing
          | :shell_not_found
          | :already_answers
          | :reset_failed
          | :start_failed
          | :no_answer
          | :no_browser
          | :browser_failed
          | :crashed

  @type t() :: %__MODULE__{
          id: integer() | nil,
          test_plan_id: integer() | nil,
          test_plan_text: String.t() | nil,
          label: String.t() | nil,
          release_at_start: Release.t() | nil,
          release_at_end: Release.t() | nil,
          steps: [Step.t()],
          state: :getting_ready | :stopped | :failed | nil,
          cause: cause() | nil,
          cause_detail: String.t() | nil,
          command: String.t() | nil,
          output: String.t() | nil,
          ended_at: DateTime.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "test_runs" do
    field :test_plan_text, :string
    field :label, :string
    field :state, Ecto.Enum, values: [:getting_ready, :stopped, :failed]

    field :cause, Ecto.Enum,
      values: [
        :user,
        :quit,
        :no_walk_yet,
        :busy,
        :folder_missing,
        :shell_not_found,
        :already_answers,
        :reset_failed,
        :start_failed,
        :no_answer,
        :no_browser,
        :browser_failed,
        :crashed
      ]

    field :cause_detail, :string
    field :command, :string
    field :output, :string
    field :ended_at, :utc_datetime

    embeds_one :release_at_start, Release, on_replace: :update
    embeds_one :release_at_end, Release, on_replace: :update
    embeds_many :steps, Step, on_replace: :delete

    belongs_to :test_plan, TestPlan

    timestamps(type: :utc_datetime)
  end
end
