defmodule MonkeyPilot.TargetApps.SettingsSuggester do
  @moduledoc """
  Asks the AI tool for the settings of a new target app, and puts them in the draft.

  There is one for each data folder, and it reads one repo at a time. It is not part of
  a screen, so it goes on when the user leaves the form. The AI tool stops when this
  process ends, and so when MonkeyPilot quits.
  """

  use GenServer

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Draft
  alias MonkeyPilot.TargetApps.SettingsSuggestion

  @topic "target_app_draft"

  defstruct task: nil, folder: nil

  @doc "Starts the process for a data folder, by default the one that the app opened."
  @spec start_link([DataFolder.t()]) :: GenServer.on_start()
  def start_link(arguments) do
    folder = List.first(arguments) || DataFolder.current()
    GenServer.start_link(__MODULE__, folder, name: DataFolder.via(folder, __MODULE__))
  end

  @spec subscribe() :: :ok
  def subscribe, do: DataFolder.subscribe(@topic)

  @spec reading?() :: boolean()
  def reading?, do: GenServer.call(server(), :reading?)

  @spec suggest(again: boolean()) :: :ok
  def suggest(again: again?), do: GenServer.call(server(), {:suggest, again?})

  @spec stop() :: :ok
  def stop, do: GenServer.call(server(), :stop)

  @doc "Stops without a word in the draft, because the draft has another folder now or is gone."
  @spec discard() :: :ok
  def discard, do: GenServer.call(server(), :discard)

  defp server, do: DataFolder.via(DataFolder.current(), __MODULE__)

  @impl GenServer
  def init(folder) do
    # So that a crash of the task is an answer, and does not end this process.
    _ = Process.flag(:trap_exit, true)
    :ok = DataFolder.adopt(folder)
    {:ok, %__MODULE__{}}
  end

  @impl GenServer
  def handle_call(:reading?, _from, state), do: {:reply, state.task != nil, state}

  def handle_call({:suggest, again?}, _from, state) do
    draft = Draft.get()
    folder = draft.attrs["folder"]
    wanted? = again? or (draft.suggestion == nil and Draft.empty_setting?(draft))

    if folder == nil or folder == state.folder or not wanted? do
      {:reply, :ok, state}
    else
      state = end_task(state)
      _ = Draft.update(&%{&1 | suggestion: nil})
      task = Task.async(fn -> AiTool.suggest_settings(folder) end)
      :ok = broadcast()
      {:reply, :ok, %{state | task: task, folder: folder}}
    end
  end

  def handle_call(:stop, _from, %{task: nil} = state), do: {:reply, :ok, state}

  def handle_call(:stop, _from, state) do
    folder = state.folder
    state = end_task(state)
    :ok = save(folder, %SettingsSuggestion{outcome: :stopped})
    {:reply, :ok, state}
  end

  def handle_call(:discard, _from, state) do
    state = end_task(state)
    :ok = broadcast()
    {:reply, :ok, state}
  end

  @impl GenServer
  def handle_info({ref, answer}, %{task: %Task{ref: ref}} = state) do
    _ = Process.demonitor(ref, [:flush])
    {:noreply, finish(state, answer)}
  end

  def handle_info({:DOWN, ref, :process, _pid, _reason}, %{task: %Task{ref: ref}} = state) do
    {:noreply, finish(state, {:error, :failed})}
  end

  # The exit of a task.
  def handle_info(_message, state), do: {:noreply, state}

  defp finish(state, answer) do
    :ok = save(state.folder, SettingsSuggestion.new(answer))
    %{state | task: nil, folder: nil}
  end

  # Another window can have picked another folder, or created the target app.
  defp save(folder, suggestion) do
    _ =
      Draft.update(fn draft ->
        if draft.attrs["folder"] == folder, do: Draft.suggest(draft, suggestion), else: draft
      end)

    broadcast()
  end

  defp end_task(%{task: nil} = state), do: state

  defp end_task(state) do
    _ = Task.shutdown(state.task, :brutal_kill)
    %{state | task: nil, folder: nil}
  end

  defp broadcast, do: DataFolder.broadcast(@topic, {TargetApps, :draft_changed})
end
