defmodule MonkeyPilot.TestDataFolder do
  @moduledoc """
  Gives each test a data folder of its own, with a real SQLite database.

  Migrating a database for every test would be slow, so `create_template!/0`
  migrates one for the whole test run, and `open/1` writes a copy of it into each
  test's `:tmp_dir`. ExUnit empties that folder before the test and leaves it
  afterward, so the database of a failed test is there to read.

  Use it through `MonkeyPilot.DataCase`, `MonkeyPilotWeb.ConnCase`, or
  `MonkeyPilotWeb.FeatureCase`.
  """

  use Boundary,
    top_level?: true,
    deps: [MonkeyPilot.DataFolder, MonkeyPilot.Repo, MonkeyPilot.TargetApps, MonkeyPilot.TestRuns]

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestRuns

  @doc "Migrates the template database. `test_helper.exs` calls it once."
  @spec create_template!() :: :ok
  def create_template! do
    # In a process of its own, so that no test finds the template's data folder
    # by looking through the processes above it.
    template = Task.await(Task.async(&migrate_template!/0), :infinity)
    :persistent_term.put(__MODULE__, template)
  end

  defp migrate_template! do
    path = Path.join(System.tmp_dir!(), "monkey_pilot_template_#{System.pid()}")
    # In case a killed test run left one behind under the same process id.
    _ = File.rm_rf!(path)
    folder = DataFolder.new(path)
    {:ok, supervisor} = DataFolder.start_link(folder)
    :ok = DataFolder.adopt(folder)

    # Moves everything out of the write-ahead log and into the one file.
    %{rows: [[0, _, _]]} = Repo.query!("PRAGMA wal_checkpoint(TRUNCATE)")
    :ok = Supervisor.stop(supervisor)

    template = File.read!(database(path))
    _ = File.rm_rf!(path)
    template
  end

  @doc """
  A setup callback that opens the test's own data folder, `tmp_dir/data`, and
  returns it as `:data_folder`. The process that starts and stops its target apps
  runs too, as `:lifecycle`, and stops them when the test ends. So does the supervisor
  of its test runs, as `:test_runs`.
  """
  @spec open(%{tmp_dir: Path.t()}) :: %{
          data_folder: DataFolder.t(),
          lifecycle: pid(),
          test_runs: pid()
        }
  def open(%{tmp_dir: tmp_dir}) do
    path = Path.join(tmp_dir, "data")
    File.mkdir_p!(path)
    File.write!(database(path), :persistent_term.get(__MODULE__))

    folder = DataFolder.new(path, repo: unique_repo())
    _ = ExUnit.Callbacks.start_supervised!({DataFolder, folder})
    :ok = DataFolder.adopt(folder)

    # Temporary, so that a test can crash it and look at what is left.
    lifecycle = Supervisor.child_spec({TargetApps, [folder]}, restart: :temporary)
    lifecycle = ExUnit.Callbacks.start_supervised!(lifecycle)
    _ = ExUnit.Callbacks.start_supervised!({TargetApps.SettingsSuggester, [folder]})

    test_runs = Supervisor.child_spec({TestRuns, [folder]}, restart: :temporary)
    test_runs = ExUnit.Callbacks.start_supervised!(test_runs)
    %{data_folder: folder, lifecycle: lifecycle, test_runs: test_runs}
  end

  @doc "A name for the database process of one more data folder."
  @spec unique_repo() :: atom()
  # An atom is never freed, but a test run makes only a few hundred of these.
  # credo:disable-for-next-line Credo.Check.Warning.UnsafeToAtom
  def unique_repo, do: Module.concat(Repo, "Test#{System.unique_integer([:positive])}")

  defp database(path), do: Path.join(path, "monkey_pilot.db")
end
