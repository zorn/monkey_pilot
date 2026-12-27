defmodule MonkeyPilot.TestPlans.TestPlan do
  @moduledoc """
  A test plan for a target app, as the Markdown text that the user wrote.

  The text is all there is. `MonkeyPilot.TestPlans.title/1` reads the title from
  it.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias MonkeyPilot.TargetApps.TargetApp

  @type t() :: %__MODULE__{
          id: integer() | nil,
          target_app_id: integer() | nil,
          text: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "test_plans" do
    field :text, :string
    belongs_to :target_app, TargetApp

    timestamps(type: :utc_datetime)
  end

  @doc false
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(test_plan, attrs) do
    # The user may save an empty text, and it stays as they typed it.
    cast(test_plan, attrs, [:text], empty_values: [])
  end
end
