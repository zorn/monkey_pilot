# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# One process leads the whole test run, so it names each context that does a part of it.
defmodule MonkeyPilot.TestRuns.Runner do
  @moduledoc """
  The process of one test run, from the first step until it ended.

  It gets the target app ready, opens it in the browser, and then the walk begins in
  `walk/2`. It saves the test run after each change, so a screen needs only the
  database. It owns the browser, the preparation, the session with the AI tool, and the
  process that carries out the persona's tools, so all of them end with it. None of them
  holds it up, because a request to stop is a message to this process.

  Only one runner exists in each data folder. Its supervisor starts it again after a
  crash, but then it only marks the test run that was cut off as failed.
  """

  use GenServer

  import Ecto.Query

  alias Ecto.Changeset
  alias MonkeyPilot.AiTool
  alias MonkeyPilot.Browser
  alias MonkeyPilot.Captures
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.PlanOutline
  alias MonkeyPilot.TestRuns.QaTester
  alias MonkeyPilot.TestRuns.Record
  alias MonkeyPilot.TestRuns.Step
  alias MonkeyPilot.TestRuns.TestRun
  alias MonkeyPilot.TestRuns.Tools
  alias MonkeyPilot.TestRuns.Walk

  require Logger

  # Once the persona finished, for the AI tool to say how much it used in all.
  @last_words_ms 15_000

  # A download reports each percent. Saving a few of them is enough.
  @percent_step 5

  defstruct [
    :run,
    :target_app,
    :install,
    :preparation,
    :preparer,
    :browser,
    :walk,
    :session,
    stopping?: false,
    finished?: false
  ]

  @typedoc """
  What a test run needs. `report_to` is the caller and a ref. The caller gets the saved
  run in the message `{ref, run}`.
  """
  @type options() :: %{
          folder: DataFolder.t(),
          test_plan_id: integer(),
          target_app: TargetApp.t(),
          release: Release.t(),
          label: String.t(),
          report_to: {pid(), reference()},
          starts: :atomics.atomics_ref()
        }

  @doc """
  Saves a new test run and begins it. The error is `{:shutdown, :test_plan_deleted}` when
  the test plan is gone.
  """
  @spec start_link(options()) :: GenServer.on_start()
  def start_link(options) do
    GenServer.start_link(__MODULE__, options, name: DataFolder.via(options.folder, __MODULE__))
  end

  @doc "Asks the test run with this id to stop. It is fine when it is over."
  @spec stop(integer()) :: :ok
  def stop(run_id), do: GenServer.cast(server(), {:stop, run_id})

  @doc "Ends the test run in progress when it was deleted, and waits until it did."
  @spec stop_if_deleted() :: :ok
  def stop_if_deleted do
    GenServer.call(server(), :stop_if_deleted, :infinity)
  catch
    # There is none, or it just ended.
    :exit, _reason -> :ok
  end

  defp server, do: DataFolder.via(DataFolder.current(), __MODULE__)

  @doc "Marks a test run that was cut off as failed."
  @spec fail_cut_off() :: :ok
  def fail_cut_off do
    now = DateTime.utc_now(:second)

    _ =
      Repo.update_all(from(run in TestRun, where: is_nil(run.ended_at)),
        set: [state: :failed, cause: :crashed, ended_at: now, updated_at: now]
      )

    :ok
  end

  @impl GenServer
  def init(options) do
    # So that `terminate/2` runs when MonkeyPilot quits.
    _ = Process.flag(:trap_exit, true)
    :ok = DataFolder.adopt(options.folder)

    # Only the first start may begin a test run, because that erases data. A later one
    # follows a crash.
    if :atomics.add_get(options.starts, 1, 1) == 1 do
      insert(options)
    else
      :ok = fail_cut_off()
      :ok = TestRuns.broadcast()
      :ignore
    end
  end

  defp insert(%{report_to: {caller, ref}} = options) do
    case Repo.transact(fn -> insert_run(options) end, mode: :immediate) do
      {:ok, run} ->
        _ = send(caller, {ref, run})
        {:ok, %__MODULE__{run: run, target_app: options.target_app}, {:continue, :begin}}

      {:error, :test_plan_deleted} ->
        {:stop, {:shutdown, :test_plan_deleted}}
    end
  end

  defp insert_run(options) do
    label = String.trim(options.label)

    case TestPlans.get_test_plan(options.test_plan_id) do
      nil ->
        {:error, :test_plan_deleted}

      test_plan ->
        Repo.insert(%TestRun{
          test_plan_id: test_plan.id,
          test_plan_text: test_plan.text,
          label: if(label != "", do: label),
          release_at_start: options.release,
          steps: Step.all(Browser.installed?()),
          state: :getting_ready
        })
    end
  end

  @impl GenServer
  def handle_continue(:begin, %{run: %{steps: [%{name: :install_browser} | _]}} = state) do
    runner = self()

    # In a process of its own, because the download can take minutes.
    install = Task.async(fn -> Browser.install(&send(runner, {:install_progress, &1})) end)
    state = %{state | install: install}
    {:noreply, save_steps(state, Step.update(state.run.steps, install_browser: :now))}
  end

  def handle_continue(:begin, state), do: prepare(state)

  defp prepare(state) do
    # Without it, nobody would say how the preparation ended.
    state = %{state | preparer: TargetApps.monitor()}

    case TargetApps.prepare(state.target_app) do
      {:ok, preparation} -> {:noreply, %{state | preparation: preparation}}
      {:error, :busy} -> finish(state, :failed, %{cause: :busy})
    end
  end

  defp open_browser(%{target_app: %{url: url}} = state) do
    owner = TestRuns.capture_owner(state.run.id)

    # After the user went back to an older copy of the database, the numbers of test runs
    # repeat, and another run's captures can be there.
    with :ok <- Captures.set_aside(owner),
         {:ok, browser} <- Browser.open(url, owner),
         state = %{state | browser: browser},
         {:navigate, state, {:ok, opening}} <- {:navigate, state, Browser.navigate(browser, url)} do
      state |> save_steps(Step.update(state.run.steps, open_browser: :done)) |> walk(opening)
    else
      {:error, message} ->
        finish(state, :failed, %{cause: :browser_failed, cause_detail: message})

      {:navigate, state, {:error, action}} ->
        finish(state, :failed, %{cause: :browser_failed, cause_detail: action.error.message})
    end
  end

  # The target app is in its starting state, and `state.browser` is open on it.
  defp walk(%{run: %{id: id}} = state, opening) do
    outline = PlanOutline.parse(state.run.test_plan_text)
    viewport = Browser.viewport()

    case Record.expected_results(id, outline.expected_results) do
      :ok ->
        state =
          save(state, %{
            state: :running,
            walk_started_at: DateTime.utc_now(:second),
            viewport_width: viewport.width,
            viewport_height: viewport.height
          })

        {:ok, walk} =
          Walk.start_link(%{
            folder: DataFolder.current(),
            run_id: id,
            browser: state.browser,
            outline: outline,
            opening: opening
          })

        limits = TestRuns.limits()
        _timer = Process.send_after(self(), {:time_limit, limits.time_ms}, limits.time_ms)
        {:noreply, %{state | walk: walk, session: start_session(state, walk, outline, limits)}}

      # `stop_if_deleted/0` is about to come.
      :deleted ->
        {:noreply, state}
    end
  end

  defp start_session(state, walk, outline, limits) do
    runner = self()

    Task.async(fn ->
      AiTool.walk(%{
        instructions: QaTester.instructions(),
        task: QaTester.task(state.target_app.url, state.run.test_plan_text, outline),
        tools: Tools.all(),
        call_tool: &Walk.call_tool(walk, &1, &2),
        report: &send(runner, {:session, &1}),
        usage_limit_usd: limits.usage_usd
      })
    end)
  end

  @impl GenServer
  def handle_cast({:stop, id}, %{run: %{id: id}} = state) do
    if state.preparation do
      # Its last message ends the run, once everything is stopped.
      :ok = TargetApps.stop_preparing(state.preparation)
      {:noreply, %{state | stopping?: true}}
    else
      finish(state, :stopped, %{cause: :user})
    end
  end

  def handle_cast({:stop, _ended}, state), do: {:noreply, state}

  @impl GenServer
  def handle_call(:stop_if_deleted, _from, state) do
    if Repo.reload(state.run),
      do: {:reply, :ok, state},
      else: {:stop, :normal, :ok, clean_up_deleted(state)}
  end

  # A message of its own, so that a request to stop gets in between.
  @impl GenServer
  def handle_info(:open_browser, state), do: open_browser(state)

  def handle_info({:install_progress, progress}, %{install: %Task{}} = state) do
    {:noreply, show_progress(state, progress)}
  end

  def handle_info({ref, result}, %{install: %Task{ref: ref}} = state) do
    _ = Process.demonitor(ref, [:flush])
    state = %{state | install: nil}

    case result do
      :ok ->
        state |> save_steps(Step.update(state.run.steps, install_browser: :done)) |> prepare()

      {:error, message} ->
        finish(state, :failed, %{cause: :no_browser, cause_detail: message})
    end
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, %{install: %Task{ref: ref}} = state) do
    finish(%{state | install: nil}, :failed, %{
      cause: :no_browser,
      cause_detail: "The download broke: #{inspect(reason)}"
    })
  end

  def handle_info({:DOWN, ref, :process, _pid, _reason}, %{preparer: ref} = state)
      when state.preparation != nil do
    finish(%{state | preparation: nil}, :failed, %{cause: :crashed})
  end

  def handle_info({TargetApps, %{id: id} = preparation}, %{preparation: %{id: id}} = state) do
    state = save_steps(state, Step.update(state.run.steps, preparation.steps))

    if preparation.result,
      do: end_preparation(%{state | preparation: nil}, preparation),
      else: {:noreply, state}
  end

  def handle_info({:session, {:model, model}}, state),
    do: {:noreply, save(state, %{model: model})}

  def handle_info({:session, {:usage_usd, usage}}, state),
    do: {:noreply, save(state, %{usage_usd: usage})}

  # The AI tool usually ends right after this.
  def handle_info({Walk, :finished}, state) do
    last_words_ms = ProcessConfig.get(:last_words_ms, @last_words_ms)
    _timer = Process.send_after(self(), :last_words_over, last_words_ms)
    {:noreply, %{state | finished?: true}}
  end

  def handle_info(:last_words_over, state), do: finish(state, :finished, %{})

  def handle_info({Walk, :failed_actions}, state) do
    finish(state, :stopped, %{cause: :failed_actions, cause_detail: "#{Walk.end_after()}"})
  end

  def handle_info({Walk, {:browser_lost, message}}, state),
    do: finish(state, :failed, %{cause: :browser_lost, cause_detail: message})

  def handle_info({:EXIT, walk, reason}, %{walk: walk} = state) do
    Logger.error("The process of a walk ended: #{Exception.format_exit(reason)}")
    finish(%{state | walk: nil}, :failed, %{cause: :crashed})
  end

  def handle_info({:time_limit, limit_ms}, state) do
    minutes = div(limit_ms, :timer.minutes(1))
    finish(state, :stopped, %{cause: :time_limit, cause_detail: "#{minutes}"})
  end

  def handle_info({ref, walk_end}, %{session: %Task{ref: ref}} = state) do
    _ = Process.demonitor(ref, [:flush])
    end_session(%{state | session: nil}, walk_end)
  end

  def handle_info({:DOWN, ref, :process, _pid, _reason}, %{session: %Task{ref: ref}} = state),
    do: end_session(%{state | session: nil}, {:error, {:failed, nil}})

  # From a task that already ended.
  def handle_info(_message, state), do: {:noreply, state}

  defp end_session(state, :ok), do: finish(state, :failed, %{cause: :ai_tool_unfinished})

  defp end_session(state, {:error, :usage_limit}) do
    limit = "#{TestRuns.limits().usage_usd}"
    finish(state, :stopped, %{cause: :usage_limit, cause_detail: limit})
  end

  defp end_session(state, {:error, {:failed, message}}),
    do: finish(state, :failed, %{cause: :ai_tool_failed, cause_detail: message})

  # The request to stop can come too late for the preparation.
  defp end_preparation(state, %{result: result})
       when result == :stopped or (result == :ready and state.stopping?),
       do: finish(state, :stopped, %{cause: :user})

  defp end_preparation(state, %{result: :ready}) do
    _ = send(self(), :open_browser)
    {:noreply, save_steps(state, Step.update(state.run.steps, open_browser: :now))}
  end

  defp end_preparation(state, %{result: {:failed, failure}} = preparation) do
    {cause, detail} = cause(failure)

    finish(state, :failed, %{
      cause: cause,
      cause_detail: detail,
      command: preparation.command,
      output: preparation.output
    })
  end

  @impl GenServer
  def terminate(:shutdown, %{run: %{ended_at: nil}} = state) do
    _ = finish(state, :stopped, %{cause: :quit})
    :ok
  end

  def terminate(_reason, _state), do: :ok

  defp cause({:command_failed, :reset, status}), do: {:reset_failed, "#{status}"}
  defp cause({:command_failed, :start, status}), do: {:start_failed, "#{status}"}
  defp cause({:no_answer, limit_ms}), do: {:no_answer, "#{div(limit_ms, 1_000)}"}
  defp cause(failure) when is_atom(failure), do: {failure, nil}

  defp show_progress(state, %{item: item, percent: percent}) do
    [%{name: :install_browser} = step | rest] = state.run.steps

    if step.item == item and step.percent < percent and percent < step.percent + @percent_step,
      do: state,
      else: save_steps(state, [%{step | item: item, percent: percent} | rest])
  end

  defp save_steps(state, steps), do: save(state, %{steps: steps})

  # Whatever ends the run now, the persona had finished its work.
  defp finish(%{finished?: true} = state, outcome, _changes) when outcome != :finished,
    do: finish(state, :finished, %{})

  defp finish(state, outcome, changes) do
    seconds = seconds(state.run)

    # First, so that nothing is left running when a screen says that the run ended.
    state = release(state)
    steps = Step.finish(state.run.steps, outcome)

    release_at_end =
      case TargetApps.read_release(state.target_app) do
        {:ok, release} -> release
        {:error, _problem} -> nil
      end

    changes =
      Map.merge(changes, %{
        state: outcome,
        steps: steps,
        seconds: seconds,
        release_at_end: release_at_end,
        ended_at: DateTime.utc_now(:second)
      })

    {:stop, :normal, save(state, changes)}
  end

  defp seconds(%{walk_started_at: nil}), do: nil
  defp seconds(%{walk_started_at: at}), do: DateTime.diff(DateTime.utc_now(:second), at)

  # Gives up what this process holds. The persona goes first, so that it does nothing more.
  defp release(state) do
    _ = if state.install, do: Task.shutdown(state.install, :brutal_kill)
    _ = if state.session, do: Task.shutdown(state.session, :brutal_kill)
    _ = if state.walk, do: stop_walk(state.walk)
    _ = if state.browser, do: :ok = Browser.close(state.browser)
    %{state | install: nil, session: nil, walk: nil, browser: nil}
  end

  # It can be in the middle of an action, which would hold up a polite request.
  defp stop_walk(walk) do
    monitor = Process.monitor(walk)
    _ = Process.exit(walk, :kill)
    receive do: ({:DOWN, ^monitor, :process, ^walk, _reason} -> :ok)
  end

  defp save(state, changes) do
    {embeds, fields} = Map.split(changes, [:steps, :release_at_end])

    changeset =
      Enum.reduce(embeds, Changeset.change(state.run, fields), fn {name, value}, changeset ->
        Changeset.put_embed(changeset, name, value)
      end)

    case Repo.update(changeset, stale_error_field: :id) do
      {:ok, run} ->
        :ok = TestRuns.broadcast()
        %{state | run: run}

      # It was deleted. `stop_if_deleted/0` is about to come, unless this was the end.
      {:error, _changeset} ->
        :ok = TestRuns.delete_captures([state.run.id])
        state
    end
  end

  defp clean_up_deleted(state) do
    state = release(state)
    :ok = TestRuns.delete_captures([state.run.id])
    # Ended, as far as `terminate/2` is concerned.
    %{state | run: %{state.run | ended_at: DateTime.utc_now(:second)}}
  end
end
