defmodule MonkeyPilot.Repo.Migrations.CreateStartedProcesses do
  use Ecto.Migration

  def change do
    create table(:started_processes, primary_key: false) do
      add :pid, :integer, primary_key: true
      add :started_at, :text, null: false
    end
  end
end
