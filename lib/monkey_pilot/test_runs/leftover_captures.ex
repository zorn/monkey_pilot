defmodule MonkeyPilot.TestRuns.LeftoverCaptures do
  @moduledoc """
  Deletes the captures of test runs that are gone.

  Deleting a test run removes its row first and its captures after that, so a crash in
  between leaves the captures behind. This runs once in the background each time the app
  starts, and it can safely overlap with a new test run.

  Nothing can bring a deleted capture back. When the test runs can't be read, this crashes
  before it deletes anything, and nothing else stops with it.
  """

  use Task, restart: :temporary

  import Ecto.Query

  alias MonkeyPilot.Captures
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.TestRun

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
    # The captures come first. A test run is saved before its first capture, so each run
    # with captures in this list has its row by the time that the rows are read.
    case for(owner <- Captures.owners(), id = run_id(owner), do: id) do
      [] -> :ok
      ids -> TestRuns.delete_captures(gone(ids))
    end
  end

  defp run_id(owner) do
    case Integer.parse(owner) do
      {id, ""} when id > 0 -> if TestRuns.capture_owner(id) == owner, do: id
      _other -> nil
    end
  end

  # The database never gives out an id twice. A higher id than it ever gave out belongs to
  # a newer copy of the database, for example while the user looks at a backup.
  defp gone(ids) do
    given_out =
      Repo.one(from s in "sqlite_sequence", where: s.name == "test_runs", select: s.seq) || 0

    kept = MapSet.new(Repo.all(from run in TestRun, select: run.id))
    Enum.filter(ids, &(&1 <= given_out and &1 not in kept))
  end
end
