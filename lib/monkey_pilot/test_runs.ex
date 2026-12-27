# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# A test run brings the other contexts together, so this names most of them.
defmodule MonkeyPilot.TestRuns do
  @moduledoc """
  The test runs of each test plan, and the one in progress.

  `start/3` starts a test run in a process of its own, which goes on when the screen
  that started it closes. Only one test run happens at a time in a data folder.

  A process that calls `subscribe/0` gets the message `{MonkeyPilot.TestRuns, :changed}`
  whenever a test run starts, gets further, or ends.

  A test plan or a target app takes its test runs with it. The database can't delete
  their captures, so use `delete_test_plan/1` and `remove_target_app/1` of this module.
  """

  use Boundary,
    top_level?: true,
    deps: [
      MonkeyPilot.AiTool,
      MonkeyPilot.Browser,
      MonkeyPilot.Captures,
      MonkeyPilot.DataFolder,
      MonkeyPilot.ProcessConfig,
      MonkeyPilot.Repo,
      MonkeyPilot.TargetApps,
      MonkeyPilot.TestPlans
    ],
    exports: [Action, ExpectedResult, Finding, PlanOutline, Step, TestRun]

  import Ecto.Query

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.Captures
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestPlans.TestPlan
  alias MonkeyPilot.TestRuns.ExpectedResult
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.Runner
  alias MonkeyPilot.TestRuns.RunSupervisor
  alias MonkeyPilot.TestRuns.TestRun

  require Logger

  @topic "test_runs"

  # A screen loads a list again every second during a walk, so it leaves out what can be
  # long, such as the test plan's text and what a command said.
  @listed [
    :id,
    :test_plan_id,
    :label,
    :release_at_start,
    :state,
    :cause,
    :walk_started_at,
    :seconds,
    :ended_at,
    :inserted_at
  ]

  @limits %{time_ms: :timer.minutes(10), usage_usd: 5}

  @typedoc """
  Why a test run can't start.

    * `:run_in_progress` - only one happens at a time
    * `{:missing, settings}` - the target app lacks them, as in
      `MonkeyPilot.TargetApps.missing_to_run/1`
    * `:busy` - MonkeyPilot is testing the commands of a target app
    * `:folder_missing`, `:shell_not_found`, and `:already_answers` - as in
      `t:MonkeyPilot.TargetApps.Preparation.failure/0`
    * `:git_not_found` and `{:git, message}` - Git can't say which release this is
    * `{:ai_tool, readiness}` - the AI tool is not ready
    * `:test_plan_deleted` - another window deleted the test plan
  """
  @type block() ::
          :run_in_progress
          | {:missing, [:shell | :start_command | :reset_command]}
          | :busy
          | :folder_missing
          | :shell_not_found
          | :already_answers
          | :git_not_found
          | {:git, String.t()}
          | {:ai_tool, AiTool.readiness()}
          | :test_plan_deleted

  @doc """
  The supervisor of the test run in progress. The argument is a list with its data
  folder, or an empty list for the one that the app opened. Start it after the child
  of `MonkeyPilot.TargetApps`, so that a test run ends first.
  """
  @spec child_spec([DataFolder.t()]) :: Supervisor.child_spec()
  defdelegate child_spec(arguments), to: RunSupervisor

  @doc "Subscribes the caller to changes to the test runs in its data folder."
  @spec subscribe() :: :ok
  def subscribe, do: DataFolder.subscribe(@topic)

  @doc false
  @spec broadcast() :: :ok
  def broadcast, do: DataFolder.broadcast(@topic, {__MODULE__, :changed})

  @doc """
  Lists the test runs of a test plan, newest first, with their `counts` and `plan_changed`.
  They come without their longer fields, such as the test plan's text and the steps.
  """
  @spec list_test_runs(integer()) :: [TestRun.t()]
  def list_test_runs(test_plan_id) do
    query =
      from run in TestRun,
        join: plan in assoc(run, :test_plan),
        where: plan.id == ^test_plan_id,
        order_by: [desc: run.id],
        select: struct(run, ^@listed),
        select_merge: %{
          plan_changed: type(fragment("? <> ?", run.test_plan_text, plan.text), :boolean)
        }

    query |> with_counts() |> Repo.all() |> Enum.map(&count_seconds/1)
  end

  @doc """
  Returns the newest test run of each test plan that has one, by the id of the test plan.
  Each has its `counts` and the text of the test plan that it used.
  """
  @spec last_test_runs() :: %{integer() => TestRun.t()}
  def last_test_runs do
    newest = from run in TestRun, group_by: run.test_plan_id, select: max(run.id)

    query =
      from run in TestRun,
        where: run.id in subquery(newest),
        select: struct(run, ^[:test_plan_text | @listed])

    query
    |> with_counts()
    |> Repo.all()
    |> Map.new(&{&1.test_plan_id, count_seconds(&1)})
  end

  @doc """
  Returns the test run with this id, with its `counts`, its expected results, its findings,
  and the action that shows each finding. It raises when there is none.
  """
  @spec get_test_run!(integer() | String.t()) :: TestRun.t()
  def get_test_run!(id), do: TestRun |> with_counts() |> Repo.get!(id) |> load_report()

  @doc "Like `get_test_run!/1`, but returns `nil` when there is none."
  @spec get_test_run(integer()) :: TestRun.t() | nil
  def get_test_run(id), do: TestRun |> with_counts() |> Repo.get(id) |> load_report()

  defp load_report(nil), do: nil

  defp load_report(run) do
    run |> Repo.preload([:expected_results, findings: :action]) |> count_seconds()
  end

  defp with_counts(query) do
    from run in query,
      as: :run,
      select_merge: %{
        counts: %{
          met: subquery(count_results(dynamic([result], result.status == :met))),
          not_met: subquery(count_results(dynamic([result], result.status == :not_met))),
          not_reached:
            subquery(
              count_results(
                dynamic([result], is_nil(result.status) or result.status == :not_reached)
              )
            ),
          bugs:
            subquery(
              from finding in Finding,
                where: finding.test_run_id == parent_as(:run).id and finding.type == :bug,
                select: count()
            )
        }
      }
  end

  defp count_results(turned_out) do
    from result in ExpectedResult,
      where: result.test_run_id == parent_as(:run).id,
      where: ^turned_out,
      select: count()
  end

  # The database has them only once the walk ended.
  defp count_seconds(%{state: :running, walk_started_at: at} = run),
    do: %{run | seconds: max(DateTime.diff(DateTime.utc_now(), at), 0)}

  defp count_seconds(run), do: run

  @doc "What one walk may take: its time, and its usage at list price."
  @spec limits() :: %{time_ms: pos_integer(), usage_usd: number()}
  def limits, do: ProcessConfig.get(:walk_limits, @limits)

  @doc "Returns the test run in progress with only its id, test plan id, and state, or `nil`."
  @spec in_progress() :: TestRun.t() | nil
  def in_progress do
    Repo.one(
      from run in TestRun,
        where: is_nil(run.ended_at),
        select: struct(run, [:id, :test_plan_id, :state])
    )
  end

  @doc "Counts the test runs of a test plan or a target app, and those with a label."
  @spec count(TestPlan.t() | TargetApp.t()) :: %{
          runs: non_neg_integer(),
          labeled: non_neg_integer()
        }
  def count(owner) do
    Repo.one(
      from run in runs_of(owner), select: %{runs: count(run.id), labeled: count(run.label)}
    )
  end

  defp runs_of(%TestPlan{id: id}), do: from(run in TestRun, where: run.test_plan_id == ^id)

  defp runs_of(%TargetApp{id: id}) do
    from run in TestRun, join: plan in assoc(run, :test_plan), where: plan.target_app_id == ^id
  end

  @doc """
  Checks whether a test run of `target_app` can start now, apart from the AI tool. It can
  take a moment, so a screen calls it outside its own process.
  """
  @spec check(TargetApp.t()) :: :ok | {:error, block()}
  def check(target_app) do
    with {:ok, _release} <- check_and_read_release(target_app), do: :ok
  end

  defp check_and_read_release(target_app) do
    with nil <- in_progress(),
         [] <- TargetApps.missing_to_run(target_app),
         {:ok, release} <- TargetApps.read_release(target_app),
         :ok <- TargetApps.check(target_app) do
      {:ok, release}
    else
      %TestRun{} -> {:error, :run_in_progress}
      [_ | _] = missing -> {:error, {:missing, missing}}
      {:error, block} -> {:error, block}
    end
  end

  @doc """
  Starts a test run of the saved test plan, after it checked the AI tool and what
  `check/1` does. The AI tool can take several seconds to answer.

  This resets the target app, which erases its local data, so ask the user first. It
  uses the settings in `target_app`, which are the ones that the user agreed to, even
  when another window has changed them since. A blank label counts as none.
  """
  @spec start(TestPlan.t(), TargetApp.t(), String.t()) :: {:ok, TestRun.t()} | {:error, block()}
  def start(%TestPlan{} = test_plan, %TargetApp{} = target_app, label) do
    with {:ok, release} <- check_and_read_release(target_app),
         :ok <- check_ai_tool() do
      start_runner(%{
        folder: DataFolder.current(),
        test_plan_id: test_plan.id,
        target_app: target_app,
        release: release,
        label: label,
        report_to: {self(), make_ref()},
        starts: :atomics.new(1, [])
      })
    end
  end

  defp check_ai_tool do
    case AiTool.check_readiness() do
      :ready -> :ok
      readiness -> {:error, {:ai_tool, readiness}}
    end
  end

  # The supervisor starts one runner at a time, and a runner has saved its test run once it
  # started. Two windows can therefore not both get one.
  defp start_runner(%{report_to: {_caller, ref}} = options) do
    case RunSupervisor.start_run(options) do
      {:ok, _runner} ->
        :ok = broadcast()
        receive do: ({^ref, run} -> {:ok, run})

      {:error, {:already_started, runner}} ->
        if in_progress(),
          do: {:error, :run_in_progress},
          else: start_runner_after(runner, options)

      {:error, {:shutdown, block}} ->
        {:error, block}
    end
  end

  # Its test run is over, so the process is about to end.
  defp start_runner_after(runner, options) do
    monitor = Process.monitor(runner)
    receive do: ({:DOWN, ^monitor, :process, ^runner, _reason} -> start_runner(options))
  end

  @doc "Asks a test run to stop. It still takes a moment to end, and it may have ended already."
  @spec stop(TestRun.t()) :: :ok
  def stop(%TestRun{id: id}), do: Runner.stop(id)

  @doc """
  Deletes a test plan with its test runs and their captures. A test run in progress
  stops first.
  """
  @spec delete_test_plan(TestPlan.t()) :: :ok
  def delete_test_plan(test_plan) do
    delete_with_runs(test_plan, &TestPlans.delete_test_plan/1)
  end

  @doc "Like `MonkeyPilot.TargetApps.remove_target_app/1`, with its test runs and their captures."
  @spec remove_target_app(TargetApp.t()) :: :ok
  def remove_target_app(target_app) do
    delete_with_runs(target_app, &TargetApps.remove_target_app/1)
  end

  # A test run that starts after the list is read deletes its own captures.
  defp delete_with_runs(owner, delete) do
    ids = Repo.all(from run in runs_of(owner), select: run.id)
    :ok = delete.(owner)
    :ok = Runner.stop_if_deleted()
    :ok = delete_captures(ids)
    broadcast()
  end

  @doc false
  @spec delete_captures([integer()]) :: :ok
  def delete_captures(ids) do
    _ =
      for id <- ids, {:error, message} <- [Captures.delete(capture_owner(id))] do
        Logger.warning(message)
      end

    :ok
  end

  @doc "The owner of a test run's captures, as `MonkeyPilot.Captures` takes it."
  @spec capture_owner(integer()) :: Captures.owner()
  def capture_owner(id), do: Integer.to_string(id)
end
