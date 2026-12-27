defmodule MonkeyPilot.AiToolTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog
  import TinyMaps

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.ProcessConfig

  @moduletag :tmp_dir

  # Stand-ins play the login shell and Claude Code, so the real ones never run.
  setup %{tmp_dir: tmp_dir} do
    ProcessConfig.put(:ai_tool, AiTool.ClaudeCode)
    bin = Path.join(tmp_dir, "bin")
    File.mkdir_p!(bin)
    use_claude_code(shell: login_shell(tmp_dir, "#{bin}:/usr/bin:/bin"))
    %{bin: bin}
  end

  test "a signed-in Claude Code on the login shell's PATH is ready", %{bin: bin} do
    claude(bin, ~s(echo '{"loggedIn": true, "email": "someone@example.com"}'))

    assert AiTool.check_readiness() == :ready
  end

  test "a Claude Code outside the login shell's PATH is found in its install folder",
       %{tmp_dir: tmp_dir} do
    install_folder = Path.join(tmp_dir, "install")
    File.mkdir_p!(install_folder)
    claude(install_folder, ~s(echo '{"loggedIn": true}'))
    shell = login_shell(tmp_dir, "/usr/bin:/bin")

    use_claude_code(shell: shell, install_folders: [install_folder])

    assert AiTool.check_readiness() == :ready
  end

  test "Claude Code can start a program that only the login shell's PATH has", %{bin: bin} do
    executable(bin, "stand_in_node", ~s(echo '{"loggedIn": true}'))
    claude(bin, "exec stand_in_node")

    assert AiTool.check_readiness() == :ready
  end

  test "a computer without Claude Code is not installed" do
    assert AiTool.check_readiness() == :not_installed
  end

  # The real one also exits with status 1 then.
  test "a signed-out Claude Code is not signed in", %{bin: bin} do
    claude(bin, """
    echo '{"loggedIn": false, "authMethod": "none"}'
    exit 1
    """)

    assert AiTool.check_readiness() == :not_signed_in
  end

  test "a warning beside the answer does not spoil it", %{bin: bin} do
    claude(bin, """
    echo "A new version is available" >&2
    echo '{"loggedIn": true}'
    """)

    assert AiTool.check_readiness() == :ready
  end

  for {name, answer} <- [
        {"fails", "exit 1"},
        {"answers with something other than JSON", "echo Signed in"},
        {"does not say whether the user is signed in", "echo '{}'"},
        {"answers with JSON of another shape", "echo '[true]'"}
      ] do
    test "a Claude Code that #{name} could not be checked", %{bin: bin} do
      claude(bin, unquote(answer))

      assert AiTool.check_readiness() == :could_not_check
    end
  end

  test "a Claude Code that hangs is stopped, and could not be checked",
       %{bin: bin, tmp_dir: tmp_dir} do
    use_claude_code(shell: login_shell(tmp_dir, "#{bin}:/usr/bin:/bin"), time_limit_ms: 2_000)
    pids = hanging_claude(bin, tmp_dir)

    assert AiTool.check_readiness() == :could_not_check
    assert_all_stopped(pids)
  end

  test "a login shell that hangs does not hide a Claude Code in its install folder",
       %{bin: bin, tmp_dir: tmp_dir} do
    claude(bin, ~s(echo '{"loggedIn": true}'))
    hanging = executable(tmp_dir, "hanging_shell", "exec sleep 60")

    use_claude_code(shell: hanging, install_folders: [bin], time_limit_ms: 2_000)

    assert AiTool.check_readiness() == :ready
  end

  test "without an answer from the login shell, a missing Claude Code could not be checked",
       %{tmp_dir: tmp_dir} do
    use_claude_code(shell: Path.join(tmp_dir, "no_such_shell"))

    assert AiTool.check_readiness() == :could_not_check
  end

  test "account details in the answer are not logged", %{bin: bin} do
    for answer <- [~s({"loggedIn": true, "email": "someone@example.com"}), "someone@example.com"] do
      claude(bin, "echo '#{answer}'")

      refute capture_log(fn -> AiTool.check_readiness() end) =~ "someone@example.com"
    end
  end

  describe "suggesting settings" do
    setup ~M{tmp_dir} do
      folder = Path.join(tmp_dir, "flick")
      File.mkdir_p!(folder)
      {:ok, folder: folder}
    end

    test "returns what Claude Code suggests for the folder", ~M{bin, folder} do
      claude_answers(bin, %{
        "type" => "result",
        "subtype" => "success",
        "is_error" => false,
        "structured_output" => %{
          "url" => "http://localhost:4010",
          "shell" => "fish",
          "start_command" => "PORT=4010 mix phx.server",
          "reset_command" => "mix ecto.reset",
          "starting_state" => nil,
          "separate_data" => true
        }
      })

      assert AiTool.suggest_settings(folder) ==
               {:ok,
                %{
                  url: "http://localhost:4010",
                  shell: "fish",
                  start_command: "PORT=4010 mix phx.server",
                  reset_command: "mix ecto.reset",
                  starting_state: nil,
                  separate_data: true
                }}
    end

    # The real Claude Code was seen to keep to these. See the commit that added this.
    test "gives Claude Code the folder, but only to read", ~M{bin, folder, tmp_dir} do
      executable(bin, "claude", """
      pwd > "#{tmp_dir}/folder"
      for argument in "$@"; do printf '%s\\0' "$argument"; done > "#{tmp_dir}/arguments"
      """)

      _ = AiTool.suggest_settings(folder)

      assert tmp_dir |> Path.join("folder") |> File.read!() |> String.trim() == folder

      arguments = tmp_dir |> Path.join("arguments") |> File.read!() |> String.split(<<0>>)
      value = fn flag -> Enum.at(arguments, Enum.find_index(arguments, &(&1 == flag)) + 1) end

      assert value.("--tools") == "Read,Grep,Glob"
      assert value.("--permission-prompts") == "none"
      assert value.("--max-budget-usd") == "2"
      assert value.("--setting-sources") == ""
      assert "--restricted" in arguments
      assert "--safe-mode" in arguments
      assert "--strict-mcp-config" in arguments
      assert "--no-session-persistence" in arguments
      # It would allow reading outside the folder.
      refute "--allowedTools" in arguments

      permissions = Jason.decode!(value.("--settings"))["permissions"]
      assert permissions["blockReadsOutsideWorkingDirectories"]
      for rule <- ["Read(.env)", "Read(*.pem)", "mcp__*"], do: assert(rule in permissions["deny"])
    end

    test "says when Claude Code reaches its usage limit", ~M{bin, folder} do
      claude_answers(bin, %{
        "type" => "result",
        "subtype" => "error_max_budget_usd",
        "is_error" => true
      })

      assert AiTool.suggest_settings(folder) == {:error, :usage_limit}
    end

    for {problem, answer} <- [
          {"fails",
           ~S(echo '{"subtype": "success", "is_error": true, "result": "Not signed in"}')},
          {"has no suggestion", ~S(echo '{"subtype": "success", "is_error": false}')},
          {"crashes", "echo 'Something broke' && exit 1"}
        ] do
      test "fails when Claude Code #{problem}", ~M{bin, folder} do
        executable(bin, "claude", unquote(answer))

        assert AiTool.suggest_settings(folder) == {:error, :failed}
      end
    end

    test "fails without Claude Code", ~M{folder} do
      assert AiTool.suggest_settings(folder) == {:error, :failed}
    end

    test "stops Claude Code at the time limit", ~M{bin, folder, tmp_dir} do
      pids = hanging_claude(bin, tmp_dir)
      shell = login_shell(tmp_dir, "#{bin}:/usr/bin:/bin")
      use_claude_code(shell: shell, session_time_limit_ms: 1_000)

      assert AiTool.suggest_settings(folder) == {:error, :time_limit}
      assert_all_stopped(pids)
    end

    test "stops Claude Code when the process that asked ends", ~M{bin, folder, tmp_dir} do
      pids = hanging_claude(bin, tmp_dir)
      {asking, monitor} = spawn_monitor(fn -> AiTool.suggest_settings(folder) end)
      wait_for_file(pids)

      Process.exit(asking, :kill)

      assert_receive {:DOWN, ^monitor, :process, _pid, :killed}
      assert_all_stopped(pids)
    end

    test "stops what Claude Code left running when it ended", ~M{bin, folder, tmp_dir} do
      executable(bin, "claude", """
      sleep 60 >/dev/null &
      echo "$!" > "#{tmp_dir}/pids"
      echo '{"is_error": true, "subtype": "error_max_budget_usd"}'
      """)

      assert AiTool.suggest_settings(folder) == {:error, :usage_limit}
      assert_all_stopped(Path.join(tmp_dir, "pids"))
    end

    test "logs nothing of what Claude Code said", ~M{bin, folder} do
      for output <- ["s3cret", ~s({"is_error": false, "structured_output": "s3cret"})] do
        executable(bin, "claude", "echo '#{output}'")

        refute capture_log(fn -> AiTool.suggest_settings(folder) end) =~ "s3cret"
      end
    end
  end

  # Never answers. Returns the file where it writes the ids of its two processes.
  defp hanging_claude(bin, tmp_dir) do
    pids = Path.join(tmp_dir, "pids")

    executable(bin, "claude", """
    sleep 60 &
    echo "$$ $!" > "#{pids}.new"
    mv "#{pids}.new" "#{pids}"
    wait
    """)

    pids
  end

  defp wait_for_file(path) do
    if !File.exists?(path) do
      Process.sleep(20)
      wait_for_file(path)
    end
  end

  defp assert_all_stopped(pids) do
    for pid <- pids |> File.read!() |> String.split() do
      assert stopped?(pid), "process #{pid} is still running"
    end
  end

  # A stopped process takes a moment to disappear.
  defp stopped?(pid, tries \\ 50) do
    case System.cmd("/bin/sh", ["-c", "kill -0 #{pid}"], env: [], stderr_to_stdout: true) do
      {_, 0} when tries > 0 ->
        Process.sleep(20)
        stopped?(pid, tries - 1)

      {_, status} ->
        status != 0
    end
  end

  defp use_claude_code(settings) do
    ProcessConfig.put(
      :claude_code,
      Keyword.merge([install_folders: [], time_limit_ms: 10_000], settings)
    )
  end

  # Called as `shell -l -i -c command`. It greets the user, as a profile may.
  defp login_shell(folder, path) do
    executable(folder, "login_shell", """
    [ "$1 $2 $3" = "-l -i -c" ] || exit 1
    echo "Welcome back"
    PATH="#{path}"
    export PATH
    shift 2
    exec /bin/sh "$@"
    """)
  end

  # Prints the result of a session, whatever it is asked.
  defp claude_answers(folder, result) do
    File.write!(Path.join(folder, "result.json"), Jason.encode!(result))
    executable(folder, "claude", ~S[cat "$(dirname "$0")/result.json"])
  end

  # Answers only the sign-in question, and never as anything but Claude Code.
  defp claude(folder, answer) do
    executable(folder, "claude", """
    [ "$*" = "auth status --json" ] || exit 1
    #{answer}
    """)
  end

  defp executable(folder, name, script) do
    path = Path.join(folder, name)
    File.write!(path, "#!/bin/sh\n" <> script)
    File.chmod!(path, 0o755)
    path
  end
end
