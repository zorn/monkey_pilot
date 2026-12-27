defmodule MonkeyPilot.Repo.Migrations.AddTargetAppSettings do
  use Ecto.Migration

  # SQLite can't add a required column to a table, so this makes the table again.
  # Nothing is lost, because no screen could add a target app before.
  def up do
    drop table(:target_apps)

    create table(:target_apps) do
      add :name, :text, null: false
      add :folder, :text, null: false
      add :url, :text, null: false
      add :expected_branch, :text, null: false
      add :shell, :text
      add :start_command, :text
      add :reset_command, :text
      add :starting_state, :text

      timestamps(type: :utc_datetime)
    end
  end

  def down do
    alter table(:target_apps) do
      remove :folder
      remove :url
      remove :expected_branch
      remove :shell
      remove :start_command
      remove :reset_command
      remove :starting_state
    end
  end
end
