defmodule MonkeyPilot.Repo.Migrations.AddSuggestionToTargetAppDrafts do
  use Ecto.Migration

  def change do
    alter table(:target_app_drafts) do
      add :suggestion, :map
    end
  end
end
