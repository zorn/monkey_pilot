defmodule MonkeyPilot.TestRuns.ExpectedResult do
  @moduledoc """
  One expected result of a test plan, and how it turned out in one test run.

  A run copies them from its test plan when the walk begins. `number` counts them from 1,
  and `step` is the number of the plan's step it belongs to. `status` is `nil` until the
  persona records one, so an expected result without one was not reached. `observed` is
  what the persona saw.
  """

  use Ecto.Schema

  alias MonkeyPilot.TestRuns.TestRun

  @type status() :: :met | :not_met | :not_reached

  @type t() :: %__MODULE__{
          number: pos_integer() | nil,
          step: pos_integer() | nil,
          text: String.t() | nil,
          status: status() | nil,
          observed: String.t() | nil
        }

  schema "expected_results" do
    field :number, :integer
    field :step, :integer
    field :text, :string
    field :status, Ecto.Enum, values: [:met, :not_met, :not_reached]
    field :observed, :string

    belongs_to :test_run, TestRun

    timestamps(type: :utc_datetime)
  end
end
