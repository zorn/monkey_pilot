defmodule MonkeyPilot.ProcessConfig do
  @moduledoc """
  Settings that are global in the running app, but that each test owns.

  The running app has one value for a setting, such as its data folder, and keeps
  it in the application environment. Tests run at the same time, so each one puts
  its own value in its process with `put/2`. In a test build, `get/2` looks for
  that value in the calling process and then in the processes that started it. A
  LiveView, or a `Task` that the LiveView starts, therefore finds the value of the
  test that opened it. The module follows
  [LocalCents](https://github.com/zorn/local_cents/blob/main/lib/local_cents/process_config.ex).

  A process that the app's own supervisors start has no test above it. Pass it
  what it needs when it starts, as `MonkeyPilot.DataFolder.adopt/1` describes.

  `setup_all` and `on_exit` run in processes of their own, so a value put there
  does not reach the test.
  """

  use Boundary, top_level?: true, deps: []

  # Only the test build sets this.
  @search_process_tree Application.compile_env(
                         :monkey_pilot,
                         [__MODULE__, :search_process_tree],
                         false
                       )

  @doc """
  Records `value` for the calling process and, in a test build, for the processes
  it starts. A `nil` counts as no value.
  """
  @spec put(key :: atom(), value :: term()) :: :ok
  def put(key, value) when is_atom(key) do
    _ = Process.put({__MODULE__, key}, value)
    :ok
  end

  @doc """
  Returns the value that belongs to the calling process, then the one in the
  application environment, then `default`.
  """
  @spec get(key :: atom(), default :: term()) :: term()
  def get(key, default \\ nil) when is_atom(key) do
    case own({__MODULE__, key}) do
      nil -> Application.get_env(:monkey_pilot, key, default)
      value -> value
    end
  end

  @doc "Like `get/2`, but raises when there is no value."
  @spec fetch!(key :: atom()) :: term()
  def fetch!(key) when is_atom(key) do
    case get(key) do
      nil ->
        raise """
        #{inspect(self())} has no #{inspect(key)}.

        In a test, use MonkeyPilot.DataCase, MonkeyPilotWeb.ConnCase, or \
        MonkeyPilotWeb.FeatureCase, which give each test its own. A process that the \
        test did not start must be given one, for example with \
        MonkeyPilot.DataFolder.adopt/1.
        """

      value ->
        value
    end
  end

  if @search_process_tree do
    # Without `cache: false`, a process that outlives the test keeps its value.
    defp own(key), do: ProcessTree.get(key, cache: false)
  else
    defp own(key), do: Process.get(key)
  end
end
