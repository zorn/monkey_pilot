defmodule MonkeyPilot.TargetApps.TargetApp do
  @moduledoc """
  A web app that MonkeyPilot tests, and how to start and reset it.

  `folder` is a full path. The shell, the two commands, and the starting state can
  be `nil`. See `MonkeyPilot.TargetApps.missing_to_run/1`.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias MonkeyPilot.TargetApps.LocalURL

  @type t() :: %__MODULE__{
          id: integer() | nil,
          name: String.t() | nil,
          folder: Path.t() | nil,
          url: String.t() | nil,
          expected_branch: String.t() | nil,
          shell: String.t() | nil,
          start_command: String.t() | nil,
          reset_command: String.t() | nil,
          starting_state: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @required [:name, :folder, :url, :expected_branch]
  @optional [:shell, :start_command, :reset_command, :starting_state]

  schema "target_apps" do
    field :name, :string
    field :folder, :string
    field :url, :string
    field :expected_branch, :string
    field :shell, :string
    field :start_command, :string
    field :reset_command, :string
    field :starting_state, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(target_app, attrs) do
    changeset = cast(target_app, attrs, @required ++ @optional)

    # A folder's name may really start or end with a space.
    (@required ++ (@optional -- [:folder]))
    |> Enum.reduce(changeset, &update_change(&2, &1, fn text -> text && String.trim(text) end))
    |> validate_required(@required)
    |> validate_change(:url, fn :url, url ->
      if LocalURL.local?(url),
        do: [],
        else: [url: "Use an address on this computer, such as http://localhost:4000."]
    end)
  end
end
