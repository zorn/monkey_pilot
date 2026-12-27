defmodule MonkeyPilot.TargetApps.TargetApp do
  @moduledoc """
  A web app that MonkeyPilot tests.
  """

  use Ecto.Schema

  @type t() :: %__MODULE__{
          id: integer() | nil,
          name: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "target_apps" do
    field :name, :string

    timestamps(type: :utc_datetime)
  end
end
