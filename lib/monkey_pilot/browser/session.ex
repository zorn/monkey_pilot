defmodule MonkeyPilot.Browser.Session do
  @moduledoc """
  One open browser: a process that performs its actions in order and saves their
  screenshots.

  It holds what is the same for the real browser and the fake one: the checks of refs
  and addresses, the time limit, and closing the browser with the process that opened
  it.
  """

  use GenServer

  alias MonkeyPilot.Browser
  alias MonkeyPilot.Browser.Action
  alias MonkeyPilot.Browser.Address
  alias MonkeyPilot.Captures
  alias MonkeyPilot.DataFolder

  # The parts of an action have shorter limits. This one is for a page that hangs.
  @limit_ms 20_000

  @type options() :: %{
          implementation: module(),
          url: String.t(),
          owner: Captures.owner(),
          opener: pid(),
          data_folder: DataFolder.t()
        }

  @spec start(options()) :: {:ok, pid()} | {:error, String.t()}
  def start(options) do
    case GenServer.start(__MODULE__, options) do
      {:ok, session} -> {:ok, session}
      {:error, {:shutdown, message}} -> {:error, message}
      {:error, reason} -> {:error, "The browser did not start: #{inspect(reason)}"}
    end
  end

  @spec perform(pid(), Browser.command()) :: Browser.result()
  def perform(session, command) do
    GenServer.call(session, {:perform, command}, :infinity)
  catch
    :exit, _reason ->
      result(Action.fail(new_action(command), :closed, "The browser is closed."))
  end

  @spec close(pid()) :: :ok
  def close(session) do
    # An action can take as long as its limit, and nobody waits for this one anymore.
    _ = send(session, :closing)
    GenServer.stop(session, :normal, :infinity)
  catch
    :exit, _reason -> :ok
  end

  @impl GenServer
  def init(options) do
    # So that `terminate/2` always runs, and a lost browser is an error, not a crash.
    _ = Process.flag(:trap_exit, true)
    _ = Process.monitor(options.opener)
    :ok = DataFolder.adopt(options.data_folder)

    case options.implementation.start(options.url) do
      {:ok, browser} ->
        {:ok, Map.merge(options, %{browser: browser, page: nil, count: 0})}

      {:error, message} ->
        {:stop, {:shutdown, message}}
    end
  end

  @impl GenServer
  def handle_call({:perform, command}, _from, state) do
    {action, screenshots} =
      case check(command, state) do
        {:ok, command} -> run(command, state)
        {:error, reason, message} -> refuse(command, reason, message, state)
      end

    count = if screenshots == %{}, do: state.count, else: state.count + 1
    action = save(action, screenshots, count, state)
    {:reply, result(action), %{state | count: count, page: action.page}}
  end

  @impl GenServer
  def handle_info({:DOWN, _monitor, :process, opener, _reason}, %{opener: opener} = state),
    do: {:stop, :normal, state}

  def handle_info(_message, state), do: {:noreply, state}

  @impl GenServer
  def terminate(_reason, state), do: state.implementation.stop(state.browser)

  defp check({:navigate, address}, state) do
    case Address.resolve(state.url, address) do
      {:ok, url} ->
        {:ok, {:navigate, url}}

      :error ->
        {:error, :outside_target_app,
         "#{address} is not a page of the target app. Only pages at #{state.url} are allowed."}
    end
  end

  defp check(command, state) when elem(command, 0) in [:click, :fill, :select_option] do
    ref = elem(command, 1)

    if state.page && String.contains?(state.page.snapshot, "[ref=#{ref}]") do
      {:ok, command}
    else
      {:error, :unknown_ref,
       "The latest page snapshot has no element with the ref #{ref}. Use a ref from the page below."}
    end
  end

  defp check(command, _state), do: {:ok, command}

  # Nothing happened, but the caller still gets a fresh page.
  defp refuse(command, reason, message, state) do
    {read, screenshots} = run(:read, state)
    refused = new_action(command)
    action = %{read | type: refused.type, text: refused.text}
    {Action.fail(action, reason, message), screenshots}
  end

  defp run(command, state) do
    task = Task.async(fn -> state.implementation.perform(state.browser, command) end)

    case await(task, state.opener, limit(command)) do
      {:ok, performed} ->
        performed

      {:crashed, reason} ->
        {Action.fail(new_action(command), :failed, "The action broke: #{inspect(reason)}"), %{}}

      {:give_up, reason, message} ->
        _ = Task.shutdown(task, :brutal_kill)
        {Action.fail(new_action(command), reason, message), %{}}
    end
  end

  # Unlike `Task.yield/2`, it also ends when nobody needs the action anymore.
  defp await(%Task{ref: ref}, opener, limit) do
    receive do
      # The message that the task ended follows, and `handle_info/2` ignores it.
      {^ref, performed} ->
        {:ok, performed}

      {:DOWN, ^ref, :process, _pid, reason} ->
        {:crashed, reason}

      :closing ->
        {:give_up, :closed, "The browser is closed."}

      {:DOWN, _monitor, :process, ^opener, _reason} = message ->
        # For `handle_info/2`, which ends this process.
        _ = send(self(), message)
        {:give_up, :closed, "The browser is closed."}
    after
      limit -> {:give_up, :timeout, "The page stopped responding."}
    end
  end

  defp limit({:wait, milliseconds}), do: @limit_ms + milliseconds
  defp limit(_command), do: @limit_ms

  defp save(action, screenshots, count, state) do
    number = count |> Integer.to_string() |> String.pad_leading(3, "0")

    Enum.reduce(screenshots, action, fn {moment, image}, action ->
      case Captures.save(state.owner, "#{number}-#{moment}.png", image) do
        {:ok, path} -> Map.put(action, moment, path)
        # The first problem is the one to report.
        {:error, _message} when action.error != nil -> action
        {:error, message} -> Action.fail(action, :capture_failed, message)
      end
    end)
  end

  defp new_action(command) when is_atom(command), do: %Action{type: command}
  defp new_action({:navigate, address}), do: %Action{type: :navigate, text: address}
  defp new_action({:press_key, key}), do: %Action{type: :press_key, text: key}
  defp new_action({type, _ref, text}), do: %Action{type: type, text: text}
  defp new_action({type, _argument}), do: %Action{type: type}

  defp result(%Action{error: nil} = action), do: {:ok, action}
  defp result(%Action{} = action), do: {:error, action}
end
