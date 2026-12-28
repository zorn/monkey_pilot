defmodule MonkeyPilot.Repo.MigrationsTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.Repo.Migrations.AddWalkToTestRuns

  # Older code can't read the test runs that a walk saved. `test_helper.exs` loaded the
  # migration when it made the template database.
  test "the migration that added walks can't be undone, and says why" do
    options = [log: false, dynamic_repo: DataFolder.current().repo]

    assert_raise Ecto.MigrationError, ~r/older MonkeyPilot can't read/, fn ->
      Ecto.Migrator.down(Repo, 20_261_227_195_048, AddWalkToTestRuns, options)
    end

    assert %{rows: [[_count]]} = Repo.query!("select count(*) from findings")
  end
end
