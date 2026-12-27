defmodule MonkeyPilot.AiToolTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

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
    pids = Path.join(tmp_dir, "pids")

    claude(bin, """
    sleep 60 &
    echo "$$ $!" > "#{pids}"
    wait
    """)

    assert AiTool.check_readiness() == :could_not_check

    for pid <- pids |> File.read!() |> String.split() do
      assert stopped?(pid), "process #{pid} is still running"
    end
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
