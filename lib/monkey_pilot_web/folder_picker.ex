defmodule MonkeyPilotWeb.FolderPicker do
  @moduledoc """
  Asks the Tauri shell to show the system's own folder picker.

  The question and the answer travel over the ElixirKit bridge. MonkeyPilot sends
  `pick_folder:<request>` on the `messages` topic, and the shell answers with
  `<request>:<path>` on `folder_picker`. The path is empty when the user cancels.

  In a plain browser there is no shell, so `available?/0` is false and the screen
  asks for a path instead.
  """

  alias ElixirKit.PubSub
  alias MonkeyPilot.ProcessConfig

  @doc "Whether MonkeyPilot runs in the Tauri shell."
  @spec available?() :: boolean()
  def available?, do: Process.whereis(bridge()) != nil

  @doc """
  Shows the picker, and waits for as long as the user takes. Call it from a process
  of its own, such as with `start_async/3`, because the answer arrives as a message.
  """
  @spec pick() :: {:ok, Path.t()} | :cancelled
  def pick do
    request = Integer.to_string(System.unique_integer([:positive]))
    :ok = PubSub.subscribe(bridge(), "folder_picker")
    :ok = PubSub.broadcast(bridge(), "messages", "pick_folder:#{request}")
    await(request <> ":")
  end

  # Another window's answer arrives here too, so this skips it.
  defp await(prefix) do
    receive do
      answer when is_binary(answer) ->
        case String.split_at(answer, String.length(prefix)) do
          {^prefix, ""} -> :cancelled
          {^prefix, path} -> {:ok, path}
          _other -> await(prefix)
        end
    end
  end

  # Tests run a bridge of their own.
  defp bridge, do: ProcessConfig.get(:shell_bridge, PubSub)
end
