defmodule MonkeyPilot.TestRuns.RunSupervisor do
  @moduledoc """
  Supervises the process of the test run in progress. There is one for each data folder.

  No test run can be in progress when it starts. One that looks as if it were was cut
  off, so it is marked as failed first. Then it starts
  `MonkeyPilot.TestRuns.LeftoverCaptures` once, which nothing waits for.
  """

  use DynamicSupervisor

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.LeftoverCaptures
  alias MonkeyPilot.TestRuns.Runner

  # Long enough for the runner to close the browser.
  @shutdown_ms 20_000

  @spec child_spec([DataFolder.t()]) :: Supervisor.child_spec()
  def child_spec(arguments) do
    %{
      id: TestRuns,
      type: :supervisor,
      start: {__MODULE__, :start_link, arguments},
      shutdown: @shutdown_ms + 1_000
    }
  end

  @spec start_link(DataFolder.t()) :: Supervisor.on_start()
  def start_link(folder \\ DataFolder.current()) do
    name = DataFolder.via(folder, __MODULE__)

    with {:ok, supervisor} <- DynamicSupervisor.start_link(__MODULE__, folder, name: name) do
      {:ok, _task} = DynamicSupervisor.start_child(supervisor, {LeftoverCaptures, folder})
      {:ok, supervisor}
    end
  end

  @impl DynamicSupervisor
  def init(folder) do
    :ok = DataFolder.adopt(folder)
    :ok = Runner.fail_cut_off()
    DynamicSupervisor.init(strategy: :one_for_one)
  end

  @doc """
  Starts the process of a test run. The options are those of
  `MonkeyPilot.TestRuns.Runner.start_link/1`.
  """
  @spec start_run(Runner.options()) :: DynamicSupervisor.on_start_child()
  def start_run(options) do
    child = %{
      id: Runner,
      start: {Runner, :start_link, [options]},
      restart: :transient,
      shutdown: @shutdown_ms
    }

    DynamicSupervisor.start_child(DataFolder.via(options.folder, __MODULE__), child)
  end
end
