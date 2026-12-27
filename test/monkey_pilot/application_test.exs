defmodule MonkeyPilot.ApplicationTest do
  use ExUnit.Case, async: true

  alias MonkeyPilot.ProcessConfig

  # The test plays the Tauri shell, at the other end of a real bridge. The shell looks for
  # this same message in `tauri/src/lib.rs`.
  test "a refused data folder is told to the desktop shell before the app stops" do
    number = System.unique_integer([:positive])
    # credo:disable-for-lines:2 Credo.Check.Warning.UnsafeToAtom
    shell = :"shell_#{number}"
    bridge = :"bridge_#{number}"
    start_supervised!({ElixirKit.PubSub, listen: "tcp://127.0.0.1:0", name: shell})
    url = ElixirKit.PubSub.url(shell)
    start_supervised!({ElixirKit.PubSub, connect: url, name: bridge})
    :ok = ElixirKit.PubSub.subscribe(shell, "messages")
    ProcessConfig.put(:shell_bridge, bridge)

    refused = {:error, "In use: “data”"}

    assert MonkeyPilot.Application.open_data_folder(fn -> refused end) == refused
    assert_receive "refused:In use: “data”"
  end

  test "without a shell, a refused data folder is only an error" do
    refused = {:error, "In use"}

    assert MonkeyPilot.Application.open_data_folder(fn -> refused end) == refused
  end
end
