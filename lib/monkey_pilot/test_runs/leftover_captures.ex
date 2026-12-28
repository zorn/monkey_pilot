defmodule MonkeyPilot.TestRuns.LeftoverCaptures do
  @moduledoc """
  Deletes the captures of test runs that are gone.

  Deleting a test run removes its row first and its captures after that, so a crash in
  between leaves the captures behind. The database therefore keeps the owner of the captures
  in `deleted_captures` until they are deleted too. This finishes the job once in the
  background each time the app starts, and it can safely overlap with a new test run.

  Nothing can bring a deleted capture back. This deletes only what is in that list, because
  any other folder can belong to another copy of the database, such as a backup.
  """

  use Task, restart: :temporary

  import Ecto.Query

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TestRuns

  @spec start_link(DataFolder.t()) :: {:ok, pid()}
  def start_link(folder) do
    Task.start_link(fn ->
      :ok = DataFolder.adopt(folder)
      delete_all()
    end)
  end

  @doc "Deletes them now."
  @spec delete_all() :: :ok
  def delete_all do
    TestRuns.delete_captures(Repo.all(from d in "deleted_captures", select: d.owner))
  end
end
