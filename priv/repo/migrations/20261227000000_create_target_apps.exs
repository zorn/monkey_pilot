defmodule MonkeyPilot.Repo.Migrations.CreateTargetApps do
  use Ecto.Migration

  def change do
    create table(:target_apps) do
      add :name, :text, null: false

      timestamps(type: :utc_datetime)
    end
  end
end
