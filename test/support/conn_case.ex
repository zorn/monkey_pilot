defmodule MonkeyPilotWeb.ConnCase do
  @moduledoc """
  The test case for a request and its response, such as a header or a status.

  Each test gets its own data folder, as in `MonkeyPilot.DataCase`. Use
  `MonkeyPilotWeb.FeatureCase` for what a user does and sees.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.TestDataFolder, MonkeyPilotWeb]

  use ExUnit.CaseTemplate

  using do
    quote do
      # The default endpoint for testing
      @endpoint MonkeyPilotWeb.Endpoint

      use MonkeyPilotWeb, :verified_routes

      # Import conveniences for testing with connections
      import Plug.Conn
      import Phoenix.ConnTest
      import MonkeyPilotWeb.ConnCase
      import TinyMaps

      @moduletag :tmp_dir
    end
  end

  setup {MonkeyPilot.TestDataFolder, :open}

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
