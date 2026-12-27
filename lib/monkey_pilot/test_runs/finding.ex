defmodule MonkeyPilot.TestRuns.Finding do
  @moduledoc """
  Something the persona reported during a test run: a bug, a suggestion, or a plan
  correction.

  `expected_result` is the number of the expected result that a bug broke, or `nil`.
  `action` is the one whose screenshots show the finding, as the persona said. It is `nil`
  when the walk has no screenshots.
  """

  use Ecto.Schema

  alias MonkeyPilot.TestRuns.Action
  alias MonkeyPilot.TestRuns.TestRun

  @types [:bug, :suggestion, :plan_correction]
  @reproductions [:reproduced, :tried_and_failed, :seen_once, :not_applicable]

  @type t() :: %__MODULE__{
          type: :bug | :suggestion | :plan_correction | nil,
          step: pos_integer() | nil,
          expected_result: pos_integer() | nil,
          title: String.t() | nil,
          expected: String.t() | nil,
          happened: String.t() | nil,
          steps_to_reproduce: [String.t()],
          reproduction: :reproduced | :tried_and_failed | :seen_once | :not_applicable | nil
        }

  schema "findings" do
    field :type, Ecto.Enum, values: @types
    field :step, :integer
    field :expected_result, :integer
    field :title, :string
    field :expected, :string
    field :happened, :string
    field :steps_to_reproduce, {:array, :string}, default: []
    field :reproduction, Ecto.Enum, values: @reproductions

    belongs_to :test_run, TestRun
    belongs_to :action, Action

    timestamps(type: :utc_datetime)
  end
end
