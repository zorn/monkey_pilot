defmodule MonkeyPilot.DataCase do
  @moduledoc """
  The test case for a context's public API.

  Each test gets its own data folder with a migrated, empty database, so
  `use MonkeyPilot.DataCase, async: true` always works. The context has the folder
  as `:data_folder`, and `:tmp_dir` for other files.

  Prefer `MonkeyPilotWeb.FeatureCase` when a screen can show the behavior.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.TestDataFolder]

  use ExUnit.CaseTemplate

  using do
    quote do
      import TinyMaps

      @moduletag :tmp_dir
    end
  end

  setup {MonkeyPilot.TestDataFolder, :open}
end
