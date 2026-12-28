defmodule MonkeyPilotWeb.FeatureCase do
  @moduledoc """
  The test case that drives the app's screens the way a user does, with
  `PhoenixTest`. Most tests belong here.

  The router, the LiveViews, the contexts, and the database are all real. Each
  test gets its own data folder, as in `MonkeyPilot.DataCase`, and the screens it
  visits use that folder.

  `assert_has` and `refute_has` wait up to 5 seconds, because a screen can load
  something, run a command, or hear about a change just after it appears, and the
  computer can be busy. They return as soon as they are satisfied. Pass `timeout:` to
  wait longer.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.TestDataFolder, MonkeyPilotWeb]

  use ExUnit.CaseTemplate

  @timeout_ms 5_000

  using do
    quote do
      @endpoint MonkeyPilotWeb.Endpoint

      use MonkeyPilotWeb, :verified_routes

      import MonkeyPilotWeb.FeatureCase
      # `FeatureCase` has versions of these that wait.
      import PhoenixTest, except: [assert_has: 2, assert_has: 3, refute_has: 2, refute_has: 3]
      import TinyMaps

      @moduletag :tmp_dir
    end
  end

  setup {MonkeyPilot.TestDataFolder, :open}

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end

  @typedoc "The value that `visit/2`, `click_button/2`, and the others pass along."
  @type session() :: term()

  @doc "Like `PhoenixTest.assert_has/3`, but waits."
  @spec assert_has(session(), String.t(), keyword()) :: session()
  def assert_has(session, selector, options \\ []) do
    PhoenixTest.assert_has(session, selector, waiting(options))
  end

  @doc "Like `PhoenixTest.refute_has/3`, but waits."
  @spec refute_has(session(), String.t(), keyword()) :: session()
  def refute_has(session, selector, options \\ []) do
    PhoenixTest.refute_has(session, selector, waiting(options))
  end

  defp waiting(options), do: Keyword.put_new(options, :timeout, @timeout_ms)
end
