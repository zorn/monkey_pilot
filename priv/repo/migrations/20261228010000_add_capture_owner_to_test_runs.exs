defmodule MonkeyPilot.Repo.Migrations.AddCaptureOwnerToTestRuns do
  use Ecto.Migration

  def up do
    alter table(:test_runs) do
      add :capture_owner, :text
    end

    # Until now, the id was the name of the folder.
    execute "UPDATE test_runs SET capture_owner = CAST(id AS TEXT)"

    create table(:deleted_captures, primary_key: false) do
      add :owner, :text, primary_key: true
    end

    # A trigger also sees the test runs that go with their test plan or target app.
    execute """
    CREATE TRIGGER keep_capture_owner AFTER DELETE ON test_runs
    WHEN OLD.capture_owner IS NOT NULL
    BEGIN
      INSERT OR IGNORE INTO deleted_captures (owner) VALUES (OLD.capture_owner);
    END
    """
  end

  def down do
    execute "DROP TRIGGER keep_capture_owner"
    drop table(:deleted_captures)

    alter table(:test_runs) do
      remove :capture_owner
    end
  end
end
