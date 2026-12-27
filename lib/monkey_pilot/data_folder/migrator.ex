defmodule MonkeyPilot.DataFolder.Migrator do
  @moduledoc """
  Brings the database up to date before anything else opens it, and backs it up
  first.

  A new database holds nothing to lose, so it gets no backup. A database with a
  migration that this build does not know belongs to a newer MonkeyPilot. This build
  could misread it, so it leaves that database as it is and refuses to open it.
  """

  use GenServer

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo

  # What Ecto calls a migration that the database has and this build does not.
  @unknown "** FILE NOT FOUND **"

  @spec start_link(DataFolder.t()) :: GenServer.on_start()
  def start_link(folder), do: GenServer.start_link(__MODULE__, folder)

  # The work is done once this returns, so no process stays behind.
  @impl GenServer
  def init(folder) do
    # One connection, because several would race to set up a new database file.
    {:ok, repo} = Repo.start_link(DataFolder.repo_options(folder, name: nil, pool_size: 1))
    _ = Repo.put_dynamic_repo(repo)

    result = update(folder)
    :ok = Supervisor.stop(repo)

    with {:error, reason} <- result, do: {:stop, {:shutdown, reason}}
  end

  defp update(folder) do
    migrations = Ecto.Migrator.migrations(Repo, folder.migrations)
    {done, waiting} = Enum.split_with(migrations, fn {status, _, _} -> status == :up end)

    cond do
      List.keymember?(done, @unknown, 2) -> {:error, newer(folder)}
      done != [] and waiting != [] -> back_up_and_migrate(folder, waiting)
      true -> migrate(folder)
    end
  rescue
    error -> {:error, "MonkeyPilot can't open its database: #{Exception.message(error)}"}
  end

  defp newer(folder) do
    "A newer MonkeyPilot has used the data folder #{folder.path}, so this one can't open it. " <>
      "Nothing in it was changed. Open it with the newer MonkeyPilot, or use another data folder."
  end

  defp back_up_and_migrate(folder, waiting) do
    case back_up(folder, waiting) do
      {:ok, backup} ->
        with {:error, reason} <- migrate(folder) do
          {:error, "#{reason}\nThe database from before the update is in #{backup}."}
        end

      {:error, reason} ->
        {:error,
         "MonkeyPilot did not update its database, because it could not back it up first: " <>
           "#{reason}."}
    end
  end

  defp migrate(folder) do
    _ = Ecto.Migrator.run(Repo, folder.migrations, :up, all: true)
    :ignore
  rescue
    error -> {:error, "MonkeyPilot can't update its database: #{Exception.message(error)}"}
  end

  # SQLite makes the copy, because a plain file copy misses recent changes that
  # are still in the write-ahead log. The copy gets its name only once it is
  # whole.
  # sobelow_skip ["Traversal.FileModule"]
  defp back_up(folder, [{_status, version, _name} | _rest]) do
    backups = Path.join(folder.path, "backups")
    time = Calendar.strftime(DateTime.utc_now(), "%Y%m%dT%H%M%S.%fZ")
    backup = Path.join(backups, "#{time}-before-#{version}.db")
    unfinished = backup <> ".unfinished"

    with :ok <- File.mkdir_p(backups),
         {:ok, _result} <- Repo.query("VACUUM INTO ?", [unfinished]),
         :ok <- File.rename(unfinished, backup) do
      {:ok, backup}
    else
      {:error, reason} when is_atom(reason) -> {:error, :file.format_error(reason)}
      {:error, error} -> {:error, Exception.message(error)}
    end
  end
end
