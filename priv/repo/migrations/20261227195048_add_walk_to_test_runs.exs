defmodule MonkeyPilot.Repo.Migrations.AddWalkToTestRuns do
  use Ecto.Migration

  def change do
    alter table(:test_runs) do
      add :walk_started_at, :utc_datetime
      add :seconds, :integer
      add :usage_usd, :float
      add :model, :text
      add :viewport_width, :integer
      add :viewport_height, :integer
      add :current_step, :integer
    end

    # Only a copy run from source has such runs, from before MonkeyPilot could follow a
    # test plan.
    execute "UPDATE test_runs SET state = 'failed', cause = 'crashed' WHERE cause = 'no_walk_yet'",
            "SELECT 1"

    create table(:expected_results) do
      add :test_run_id, references(:test_runs, on_delete: :delete_all), null: false
      add :number, :integer, null: false
      add :step, :integer
      add :text, :text, null: false
      add :status, :text
      add :observed, :text

      timestamps(type: :utc_datetime)
    end

    create unique_index(:expected_results, [:test_run_id, :number])

    create table(:actions) do
      add :test_run_id, references(:test_runs, on_delete: :delete_all), null: false
      add :step, :integer
      add :type, :text, null: false
      add :box, :map
      add :pointer, :map
      add :text, :text
      add :url, :text
      add :before, :text
      add :after, :text
      add :error, :text
      add :console_errors, {:array, :text}, null: false
      add :page_errors, {:array, :text}, null: false
      add :failed_requests, {:array, :text}, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create index(:actions, [:test_run_id])

    create table(:findings) do
      add :test_run_id, references(:test_runs, on_delete: :delete_all), null: false
      add :action_id, references(:actions, on_delete: :nilify_all)
      add :type, :text, null: false
      add :step, :integer
      add :expected_result, :integer
      add :title, :text, null: false
      add :expected, :text, null: false
      add :happened, :text, null: false
      add :steps_to_reproduce, {:array, :text}, null: false
      add :reproduction, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:findings, [:test_run_id])
    create index(:findings, [:action_id])
  end
end
