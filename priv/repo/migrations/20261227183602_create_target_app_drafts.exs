defmodule MonkeyPilot.Repo.Migrations.CreateTargetAppDrafts do
  use Ecto.Migration

  def change do
    create table(:target_app_drafts) do
      add :attrs, :map, null: false

      timestamps(type: :utc_datetime)
    end
  end
end
