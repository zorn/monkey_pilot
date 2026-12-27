defmodule MonkeyPilot.Repo.Migrations.CreateTestPlans do
  use Ecto.Migration

  def change do
    create table(:test_plans) do
      add :target_app_id, references(:target_apps, on_delete: :delete_all), null: false
      add :text, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:test_plans, [:target_app_id])
  end
end
