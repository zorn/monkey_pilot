defmodule MonkeyPilot.TargetApps do
  @moduledoc """
  The apps that MonkeyPilot tests.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.Repo], exports: [TargetApp]

  import Ecto.Query

  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.TargetApp

  @doc "Lists every target app by name, ignoring capitalization."
  @spec list_target_apps() :: [TargetApp.t()]
  def list_target_apps do
    Repo.all(from app in TargetApp, order_by: [fragment("lower(?)", app.name), app.id])
  end
end
