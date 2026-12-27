defmodule MonkeyPilot.TestRuns.Action do
  @moduledoc """
  One thing that was done in the browser during a test run, with its evidence.

  The fields are those of `MonkeyPilot.Browser.Action`. `step` is the plan's step that the
  persona was at, `url` is the page afterward, and `error` says why the action failed.
  """

  use Ecto.Schema

  alias MonkeyPilot.TestRuns.TestRun

  @types [
    :read,
    :screenshot,
    :navigate,
    :go_back,
    :click,
    :fill,
    :select_option,
    :press_key,
    :wait
  ]

  @type t() :: %__MODULE__{
          step: pos_integer() | nil,
          type: atom(),
          box: map() | nil,
          pointer: map() | nil,
          text: String.t() | nil,
          url: String.t() | nil,
          before: String.t() | nil,
          after: String.t() | nil,
          error: String.t() | nil,
          console_errors: [String.t()],
          page_errors: [String.t()],
          failed_requests: [String.t()]
        }

  schema "actions" do
    field :step, :integer
    field :type, Ecto.Enum, values: @types
    field :box, :map
    field :pointer, :map
    field :text, :string
    field :url, :string
    field :before, :string
    field :after, :string
    field :error, :string
    field :console_errors, {:array, :string}, default: []
    field :page_errors, {:array, :string}, default: []
    field :failed_requests, {:array, :string}, default: []

    belongs_to :test_run, TestRun

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end
end
