defmodule MonkeyPilot.TargetApps.Draft do
  @moduledoc """
  The half-filled form for a new target app.

  There is at most one, with the id 1. It keeps what the user typed as it is, so
  it can hold values that a target app could not have.
  """

  use Ecto.Schema

  @type t() :: %__MODULE__{id: integer() | nil, attrs: %{String.t() => String.t()}}

  schema "target_app_drafts" do
    field :attrs, :map

    timestamps(type: :utc_datetime)
  end
end
