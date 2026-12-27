defmodule MonkeyPilot.Repo.Migrations.IndexTestRunInProgress do
  use Ecto.Migration

  def change do
    # Every open window asks for it each second during a walk.
    create index(:test_runs, [:ended_at],
             where: "ended_at IS NULL",
             name: :test_runs_in_progress_index
           )
  end
end
