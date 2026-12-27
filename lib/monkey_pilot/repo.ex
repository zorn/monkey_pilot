defmodule MonkeyPilot.Repo do
  @moduledoc """
  The database in the data folder.

  Every call goes to the database of the caller's own data folder, so a context
  uses this module like any other Ecto repo. `MonkeyPilot.DataFolder` starts it.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.ProcessConfig]

  use Ecto.Repo, otp_app: :monkey_pilot, adapter: Ecto.Adapters.SQLite3

  alias MonkeyPilot.ProcessConfig

  # Ecto asks this function which database to use before every call. Its own
  # version answers with this module's name until `put_dynamic_repo/1` says
  # otherwise.
  defoverridable get_dynamic_repo: 0

  @impl Ecto.Repo
  @spec get_dynamic_repo() :: atom() | pid()
  def get_dynamic_repo do
    case super() do
      __MODULE__ -> ProcessConfig.fetch!(:data_folder).repo
      repo -> repo
    end
  end
end
