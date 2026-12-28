# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# One process has to run every step in order. Most of the modules it names are from
# Elixir itself, and the work of each step is in a module of its own.
defmodule MonkeyPilot.TargetApps.Lifecycle do
  @moduledoc """
  Stops, resets, starts, and watches target apps. See
  [ADR 0003](0003-target-app-lifecycle.md).

  There is one for each data folder. At most one target app runs at a time, and it
  keeps running until the next preparation or until this process ends. It is the
  only one that starts and stops them, so a second preparation has to wait.

  Every process that it starts is recorded in the database until it is stopped. When
  MonkeyPilot crashes, the next launch finds the record and stops what is left.
  """

  use GenServer

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Address
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TargetApps.Processes
  alias MonkeyPilot.TargetApps.Shell
  alias MonkeyPilot.TargetApps.StartedProcess
  alias MonkeyPilot.TargetApps.TargetApp

  # A command that says more keeps only its end, which has the error.
  @output_bytes 64_000

  # How often to look for processes that the target app started.
  @refresh_ms 5_000

  # A first start can compile the whole app.
  @start_limit_ms 120_000

  # How long a target app gets to stop by itself.
  @stop_grace_ms 8_000

  # Long enough to stop a target app that does not want to stop.
  @shutdown_ms 20_000

  defstruct processes: [],
            target_app: nil,
            port: nil,
            output: "",
            preparation: nil,
            shell: nil,
            path: nil,
            checking: nil,
            after_start: nil,
            start_limit_ms: nil,
            stop_grace_ms: @stop_grace_ms,
            caller: nil,
            monitor: nil,
            answer: nil

  @spec child_spec([DataFolder.t()]) :: Supervisor.child_spec()
  def child_spec(arguments) do
    %{id: TargetApps, start: {__MODULE__, :start_link, arguments}, shutdown: @shutdown_ms}
  end

  @spec start_link(DataFolder.t()) :: GenServer.on_start()
  def start_link(folder \\ DataFolder.current()) do
    GenServer.start_link(__MODULE__, folder, name: DataFolder.via(folder, __MODULE__))
  end

  @spec prepare(TargetApp.t(), :keep_running | :stop) ::
          {:ok, Preparation.t()} | {:error, :busy}
  def prepare(target_app, after_start) do
    # Read here, because only the caller can have limits of its own, in a test.
    options = %{
      after_start: after_start,
      start_limit_ms: ProcessConfig.get(:start_limit_ms, @start_limit_ms),
      stop_grace_ms: ProcessConfig.get(:stop_grace_ms, @stop_grace_ms)
    }

    # It may still be stopping what the last launch left.
    GenServer.call(server(), {:prepare, target_app, options}, @shutdown_ms)
  end

  @spec check(TargetApp.t()) ::
          :ok | {:error, :busy | :folder_missing | :shell_not_found | :already_answers}
  def check(target_app), do: GenServer.call(server(), {:check, target_app}, @shutdown_ms)

  @spec monitor() :: reference()
  def monitor, do: Process.monitor(GenServer.whereis(server()))

  @spec cancel(Preparation.t()) :: :ok
  def cancel(%Preparation{id: id}), do: GenServer.cast(server(), {:cancel, id})

  @doc """
  Stops the target app with this id when it runs, and its preparation when there is one.
  It returns at once, because stopping can take a while.
  """
  @spec stop(integer()) :: :ok
  def stop(target_app_id), do: GenServer.cast(server(), {:stop, target_app_id})

  defp server, do: DataFolder.via(DataFolder.current(), __MODULE__)

  @impl GenServer
  def init(folder) do
    # So that `terminate/2` runs and stops the target app.
    _ = Process.flag(:trap_exit, true)
    :ok = DataFolder.adopt(folder)
    _ = Process.send_after(self(), :refresh, @refresh_ms)
    {:ok, %__MODULE__{}, {:continue, :stop_leftovers}}
  end

  @impl GenServer
  def handle_continue(:stop_leftovers, state) do
    :ok = Processes.stop_recorded(StartedProcess.all(), state.stop_grace_ms)
    {:noreply, record(%{state | processes: StartedProcess.all()}, [])}
  end

  @impl GenServer
  def handle_call({:prepare, target_app, options}, {caller, _tag}, %{preparation: nil} = state) do
    preparation = Preparation.new(target_app)
    _ = send(self(), {:check, preparation.id})

    state = %{
      Map.merge(state, options)
      | preparation: preparation,
        caller: caller,
        monitor: Process.monitor(caller)
    }

    {:reply, {:ok, preparation}, state}
  end

  def handle_call({:prepare, _target_app, _options}, _from, state) do
    {:reply, {:error, :busy}, state}
  end

  def handle_call({:check, target_app}, _from, %{preparation: nil} = state) do
    result = with {:ok, _shell} <- check_target_app(state, target_app), do: :ok
    {:reply, result, state}
  end

  def handle_call({:check, _target_app}, _from, state), do: {:reply, {:error, :busy}, state}

  @impl GenServer
  def handle_cast({:cancel, id}, %{preparation: %{id: id}} = state) do
    {:noreply, finish(state, :stopped)}
  end

  def handle_cast({:cancel, _ended}, state), do: {:noreply, state}

  def handle_cast({:stop, id}, state) do
    state = if app_id(state.preparation) == id, do: finish(state, :stopped), else: state
    state = if app_id(state) == id, do: stop_processes(state), else: state
    {:noreply, state}
  end

  # Each step is a message, so that a request to stop gets in between.
  @impl GenServer
  def handle_info({:check, id}, %{preparation: %{id: id}} = state) do
    target_app = state.preparation.target_app
    running = Map.take(state, [:processes, :target_app])

    # In a process of its own, because the setup of a shell can hang.
    checking =
      Task.async(fn ->
        with {:ok, shell} <- check_target_app(running, target_app),
             do: {:ok, shell, Shell.terminal_path(shell, target_app.folder)}
      end)

    {:noreply, %{state | checking: checking}}
  end

  def handle_info({ref, result}, %{checking: %Task{ref: ref}} = state) do
    _ = Process.demonitor(ref, [:flush])
    state = %{state | checking: nil}

    case result do
      {:ok, shell, path} ->
        state = stop_processes(begin(%{state | shell: shell, path: path}, :stop))
        _ = send(self(), {:reset, state.preparation.id})
        {:noreply, state}

      {:error, failure} ->
        {:noreply, finish(state, {:failed, failure})}
    end
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, %{checking: %Task{ref: ref}} = state) do
    {:stop, reason, state}
  end

  def handle_info({:reset, id}, %{preparation: %{id: id}} = state) do
    {:noreply, run_if_free(state, :reset, state.preparation.target_app.reset_command, :no_input)}
  end

  def handle_info({:start, id}, %{preparation: %{id: id}} = state) do
    %{url: url, start_command: command} = state.preparation.target_app

    case run_if_free(state, :start, command, :open_input) do
      %{preparation: nil} = failed ->
        {:noreply, failed}

      state ->
        _ = Process.send_after(self(), {:start_limit, id}, state.start_limit_ms)
        answer = Task.async(fn -> Address.await_answer(url) end)
        {:noreply, %{state | answer: answer}}
    end
  end

  def handle_info({:start_limit, id}, %{preparation: %{id: id}} = state) do
    {:noreply, finish(state, {:failed, {:no_answer, state.start_limit_ms}})}
  end

  def handle_info({ref, :ok}, %{answer: %Task{ref: ref}} = state) do
    _ = Process.demonitor(ref, [:flush])
    {:noreply, finish(%{state | answer: nil}, :ready)}
  end

  def handle_info({port, {:data, data}}, %{port: port} = state) do
    {:noreply, %{state | output: keep_end(state.output <> data)}}
  end

  def handle_info({port, {:exit_status, status}}, %{port: port} = state) do
    # Something that the command started can still run.
    state = refresh(%{state | port: nil})

    case state.preparation do
      %{id: id, steps: [stop: :done, reset: :now, start: :waiting]} when status == 0 ->
        _ = send(self(), {:start, id})
        {:noreply, state}

      %{steps: [stop: :done, reset: :now, start: :waiting]} ->
        {:noreply, finish(state, {:failed, {:command_failed, :reset, status}})}

      %{steps: [stop: :done, reset: :done, start: :now]} ->
        {:noreply, finish(state, {:failed, {:command_failed, :start, status}})}

      # The target app ended by itself after it was ready. The next preparation may be
      # about to begin.
      _none_or_waiting ->
        {:noreply, state}
    end
  end

  # Nobody waits for the target app anymore.
  def handle_info({:DOWN, monitor, :process, _pid, _reason}, %{monitor: monitor} = state) do
    {:noreply, finish(state, :stopped)}
  end

  def handle_info(:refresh, state) do
    _ = Process.send_after(self(), :refresh, @refresh_ms)
    {:noreply, refresh(state)}
  end

  # From a command, a task, or a preparation that already ended.
  def handle_info(_message, state), do: {:noreply, state}

  @impl GenServer
  def terminate(_reason, state) do
    _ = stop_processes(state)
    :ok
  end

  defp app_id(%{target_app: %TargetApp{id: id}}), do: id
  defp app_id(_nothing), do: nil

  defp check_target_app(state, target_app) do
    with :ok <- check_folder(target_app.folder),
         {:ok, shell} <- find_shell(target_app.shell),
         :ok <- check_url(state, target_app.url) do
      {:ok, shell}
    end
  end

  defp check_folder(folder), do: if(File.dir?(folder), do: :ok, else: {:error, :folder_missing})

  defp find_shell(shell) do
    with :error <- Shell.find(shell), do: {:error, :shell_not_found}
  end

  # The app that this process started may use the URL, because it is about to stop.
  defp check_url(state, url) do
    own? = state.processes != [] and URI.parse(state.target_app.url).port == URI.parse(url).port
    if not own? and Address.in_use?(url), do: {:error, :already_answers}, else: :ok
  end

  defp run_if_free(state, step, command, input) do
    # Another program can take the URL at any time.
    if Address.in_use?(state.preparation.target_app.url) do
      finish(state, {:failed, :already_answers})
    else
      state = begin(%{state | preparation: %{state.preparation | command: command}}, step)
      run(state, command, input)
    end
  end

  defp run(state, command, input) do
    target_app = state.preparation.target_app
    port = Shell.open(state.shell, state.path, command, target_app.folder, input)

    # A quick command can end first.
    started =
      with {:os_pid, pid} <- Port.info(port, :os_pid),
           {:ok, process} <- Processes.identify(pid) do
        [process]
      else
        _ended -> []
      end

    record(%{state | target_app: target_app, port: port, output: ""}, started ++ state.processes)
  end

  defp begin(state, step), do: report(state, Preparation.begin(state.preparation, step))

  defp finish(state, result) do
    for %Task{} = task <- [state.checking, state.answer], do: Task.shutdown(task, :brutal_kill)
    _ = Process.demonitor(state.monitor, [:flush])

    preparation = Preparation.finish(state.preparation, result)

    preparation =
      if match?({:failed, _failure}, result) and preparation.command,
        do: %{preparation | output: readable(state.output)},
        else: preparation

    state =
      cond do
        # Nothing ran yet, so what runs is the target app from before.
        state.preparation.steps[:stop] == :waiting -> state
        result == :ready and state.after_start == :keep_running -> refresh(state)
        true -> stop_processes(state)
      end

    # Last, so that everything is stopped when the caller hears that it ended.
    _ = report(state, preparation)
    %{state | preparation: nil, caller: nil, monitor: nil, checking: nil, answer: nil}
  end

  defp report(state, preparation) do
    _ = send(state.caller, {TargetApps, preparation})
    %{state | preparation: preparation}
  end

  defp stop_processes(state) do
    :ok = Processes.stop(state.processes, state.stop_grace_ms)
    _ = if state.port && Port.info(state.port), do: Port.close(state.port)
    record(%{state | target_app: nil, port: nil}, [])
  end

  defp refresh(%{processes: []} = state), do: state
  defp refresh(state), do: record(state, Processes.refresh(state.processes))

  defp record(state, processes) do
    _ =
      if Enum.sort(processes) != Enum.sort(state.processes),
        do: :ok = StartedProcess.replace(processes)

    %{state | processes: processes}
  end

  defp keep_end(output) when byte_size(output) <= @output_bytes, do: output
  defp keep_end(output), do: binary_part(output, byte_size(output), -@output_bytes)

  # Without the codes that color a terminal.
  defp readable(output) do
    output
    |> String.replace_invalid()
    |> String.replace(~r/\e\[[0-9;?]*[a-zA-Z]/, "")
    |> String.replace("\r\n", "\n")
    |> String.trim()
  end
end
