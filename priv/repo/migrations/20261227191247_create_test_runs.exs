defmodule MonkeyPilot.Repo.Migrations.CreateTestRuns do
  use Ecto.Migration

  def change do
    create table(:test_runs) do
      add :test_plan_id, references(:test_plans, on_delete: :delete_all), null: false
      add :test_plan_text, :text, null: false
      add :label, :text
      add :release_at_start, :map, null: false
      add :release_at_end, :map
      add :steps, {:array, :map}, null: false
      add :state, :text, null: false
      add :cause, :text
      add :cause_detail, :text
      add :command, :text
      add :output, :text
      add :ended_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:test_runs, [:test_plan_id])
  end
end
