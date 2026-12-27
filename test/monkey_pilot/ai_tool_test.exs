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
    use_claude_code(shell: login_shell(tmp_dir, "#{bin}:/usr/bin:/bin"), time_limit_ms: 5_000)
    pids = hanging_claude(bin, tmp_dir)

    assert AiTool.check_readiness() == :could_not_check
    assert_all_stopped(pids)
  end

  test "a login shell that hangs does not hide a Claude Code in its install folder",
       %{bin: bin, tmp_dir: tmp_dir} do
    claude(bin, ~s(echo '{"loggedIn": true}'))
    hanging = executable(tmp_dir, "hanging_shell", "exec sleep 60")

    use_claude_code(shell: hanging, install_folders: [bin], time_limit_ms: 5_000)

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

    # The real Claude Code kept to these when a session was told to break each limit. It had
    # only Read, Grep, Glob, and the tool that returns the answer. It could not read a secret
    # file or anything outside the folder, not even through a link. The repo's own hooks, MCP
    # server, permissions, and `CLAUDE.md` had no effect.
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
      use_claude_code(shell: shell, session_time_limit_ms: 5_000)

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

  describe "walking" do
    test "gives Claude Code MonkeyPilot's tools and nothing else", ~M{bin, tmp_dir} do
      executable(bin, "claude", """
      pwd > "#{tmp_dir}/folder"
      ls -A > "#{tmp_dir}/files"
      env > "#{tmp_dir}/environment"
      for argument in "$@"; do printf '%s\\0' "$argument"; done > "#{tmp_dir}/arguments"
      #{save_config(tmp_dir)}
      """)

      _ = walk()

      read = fn name -> tmp_dir |> Path.join(name) |> File.read!() end
      arguments = String.split(read.("arguments"), <<0>>)
      value = fn flag -> Enum.at(arguments, Enum.find_index(arguments, &(&1 == flag)) + 1) end

      assert value.("-p") == "Walk this plan."
      assert value.("--system-prompt") == "You are a QA tester."
      assert value.("--model") == "sonnet"
      assert value.("--tools") == ""
      assert value.("--allowedTools") == "mcp__monkey_pilot__look"
      assert value.("--max-budget-usd") == "5"
      assert value.("--permission-prompts") == "none"
      assert value.("--setting-sources") == ""
      assert Jason.decode!(value.("--settings")) == %{"enableArtifact" => false}
      assert "--strict-mcp-config" in arguments
      assert "--no-session-persistence" in arguments
      # It would turn off MonkeyPilot's tools too.
      refute "--safe-mode" in arguments

      assert read.("files") == ""
      refute read.("folder") =~ File.cwd!()

      # Any program can read the arguments of another one.
      "Bearer " <> secret =
        Jason.decode!(read.("config.json"))["mcpServers"]["monkey_pilot"]["headers"][
          "Authorization"
        ]

      assert byte_size(secret) > 40
      refute read.("arguments") =~ secret
      refute read.("environment") =~ secret
    end

    test "carries out the tools that Claude Code asks for", ~M{bin, tmp_dir} do
      call_tool = fn
        "look", %{"at" => "page"} -> {:ok, [{:jpeg, <<255, 216>>}, {:text, "A page"}]}
        "look", _arguments -> {:error, "Say what to look at."}
      end

      walk = start_walk(bin, tmp_dir, %{call_tool: call_tool})

      assert %{
               "result" => %{
                 "protocolVersion" => "2025-06-18",
                 "capabilities" => %{"tools" => %{}}
               }
             } =
               request(walk, "initialize", %{protocolVersion: "2025-06-18"}).body

      assert %{
               "result" => %{
                 "tools" => [%{"name" => "look", "inputSchema" => %{"type" => "object"}}]
               }
             } =
               request(walk, "tools/list").body

      assert request(walk, "tools/call", %{name: "look", arguments: %{at: "page"}}).body["result"] ==
               %{
                 "isError" => false,
                 "content" => [
                   %{"type" => "image", "data" => "/9g=", "mimeType" => "image/jpeg"},
                   %{"type" => "text", "text" => "A page"}
                 ]
               }

      assert request(walk, "tools/call", %{name: "look", arguments: %{}}).body["result"] ==
               %{
                 "isError" => true,
                 "content" => [%{"type" => "text", "text" => "Say what to look at."}]
               }

      assert %{"error" => %{"code" => -32_601}} = request(walk, "resources/list").body
      assert post(walk, %{jsonrpc: "2.0", method: "notifications/initialized"}).status == 202
      assert post(walk, "not JSON").status == 400
    end

    test "refuses every other program and every page in a browser", ~M{bin, tmp_dir} do
      test = self()
      walk = start_walk(bin, tmp_dir, %{call_tool: fn _, _ -> send(test, :called) end})

      call = %{
        jsonrpc: "2.0",
        id: 1,
        method: "tools/call",
        params: %{name: "look", arguments: %{}}
      }

      port = URI.parse(walk.url).port

      for {headers, status} <- [
            {%{"authorization" => []}, 401},
            {%{"authorization" => "Bearer " <> String.duplicate("a", 43)}, 401},
            {%{"origin" => "http://localhost:4010"}, 403},
            {%{"origin" => "null"}, 403},
            {%{"host" => "attacker.example:#{port}"}, 403}
          ] do
        assert post(walk, call, headers).status == status
      end

      assert Req.get!(walk.url, headers: walk.headers, retry: false).status == 405
      refute_received :called

      # It listens on this computer only.
      {:ok, addresses} = :inet.getifaddrs()

      for {_name, options} <- addresses,
          {:addr, {a, _, _, _} = address} when a != 127 <- options do
        assert {:error, _reason} = :gen_tcp.connect(address, port, [], 500)
      end
    end

    test "leaves nothing behind when the process that asked ends", ~M{bin, tmp_dir} do
      walk = start_walk(bin, tmp_dir, %{})
      assert File.exists?(walk.config)

      Process.exit(walk.process, :kill)

      assert_all_stopped(Path.join(tmp_dir, "pids"))
      assert eventually(fn -> not File.exists?(Path.dirname(walk.config)) end)
      assert eventually(fn -> match?({:error, _}, Req.post(walk.url, retry: false)) end)
    end

    test "says which model works, and estimates the usage from the streamed tokens",
         ~M{bin} do
      # The numbers of a real walk, whose total Claude Code gave as $0.3169564.
      claude_streams(bin, [
        %{type: "system", subtype: "init", model: "claude-sonnet-5-6"},
        message_start("msg_1", %{
          input_tokens: 40,
          cache_read_input_tokens: 0,
          cache_creation: %{ephemeral_1h_input_tokens: 48_483, ephemeral_5m_input_tokens: 0},
          output_tokens: 3
        }),
        # A streamed count is the total of its message so far.
        message_delta(%{output_tokens: 1_000}),
        message_delta(%{output_tokens: 6_000}),
        message_start("msg_2", %{
          input_tokens: 0,
          cache_read_input_tokens: 523_844,
          output_tokens: 1
        }),
        message_delta(%{output_tokens: 1_056}),
        result(%{total_cost_usd: 0.4})
      ])

      assert walk() == :ok
      assert_received {:report, {:model, "claude-sonnet-5-6"}}
      usage = received_usage()
      assert usage == Enum.sort(usage)
      assert {0.4, estimates} = List.pop_at(usage, -1)
      assert_in_delta List.last(estimates), 0.3169564, 0.0000001
    end

    for {name, fields, walk_end} <- [
          {"reaches the usage limit", %{subtype: "error_max_budget_usd", is_error: true},
           {:error, :usage_limit}},
          {"fails", %{is_error: true, result: "Not signed in"},
           {:error, {:failed, "Not signed in"}}},
          {"fails without a reason",
           %{subtype: "error_during_execution", is_error: true, result: nil},
           {:error, {:failed, nil}}}
        ] do
      test "tells when Claude Code #{name}", ~M{bin} do
        claude_streams(bin, [result(unquote(Macro.escape(fields)))])
        assert walk() == unquote(Macro.escape(walk_end))
      end
    end

    test "fails when Claude Code crashes or says something unreadable", ~M{bin} do
      for script <- ["exit 1", "echo '{\"type\": \"assis'", "echo '[1]'; echo Hello"] do
        executable(bin, "claude", script)
        assert walk() == {:error, {:failed, nil}}
      end
    end

    test "fails without Claude Code" do
      assert walk() == {:error, {:failed, nil}}
    end

    # A program that starts just as the others are stopped can slip through, so this tries
    # it many times.
    test "ends with the result, and stops what Claude Code starts right then",
         ~M{bin, tmp_dir} do
      executable(bin, "claude", """
      echo $(ps -o pgid= -p $$) >> "#{tmp_dir}/groups"
      echo '#{Jason.encode!(result(%{}))}'
      sleep 60
      """)

      tasks = for _walk <- 1..40, do: Task.async(fn -> walk() end)
      assert Enum.uniq(Task.await_many(tasks, 30_000)) == [:ok]

      groups = tmp_dir |> Path.join("groups") |> File.read!() |> String.split()
      assert length(groups) == 40
      for group <- groups, do: assert(stopped?("-#{group}"), "group #{group} is still running")
    end

    test "logs nothing of what Claude Code said", ~M{bin} do
      for output <- ["s3cret", ~s({"type": "result", "is_error": "s3cret"})] do
        executable(bin, "claude", "echo '#{output}'")
        refute capture_log(fn -> walk() end) =~ "s3cret"
      end
    end
  end

  defp walk(changes \\ %{}) do
    test = self()

    AiTool.walk(
      Map.merge(
        %{
          instructions: "You are a QA tester.",
          task: "Walk this plan.",
          tools: [%{name: "look", description: "Look at it.", input_schema: %{type: "object"}}],
          call_tool: fn _name, _arguments -> {:ok, []} end,
          report: &send(test, {:report, &1}),
          usage_limit_usd: 5
        },
        changes
      )
    )
  end

  # Starts a walk whose Claude Code hangs, and returns how to reach its MCP server.
  defp start_walk(bin, tmp_dir, changes) do
    executable(bin, "claude", """
    #{save_config(tmp_dir)}
    sleep 60 &
    echo "$$ $!" > "#{tmp_dir}/pids.new"
    mv "#{tmp_dir}/pids.new" "#{tmp_dir}/pids"
    wait
    """)

    test = self()
    # Not linked, because a test kills it.
    process = spawn(fn -> send(test, {:walked, walk(changes)}) end)
    on_exit(fn -> Process.exit(process, :kill) end)
    wait_for_file(Path.join(tmp_dir, "pids"))

    %{"url" => url, "headers" => headers} =
      tmp_dir
      |> Path.join("config.json")
      |> File.read!()
      |> Jason.decode!()
      |> get_in(["mcpServers", "monkey_pilot"])

    config = tmp_dir |> Path.join("config_path") |> File.read!() |> String.trim()
    %{process: process, url: url, headers: headers, config: config}
  end

  # The part of a stand-in that keeps a copy of the file that `--mcp-config` names.
  defp save_config(tmp_dir) do
    """
    while [ $# -gt 0 ]; do
      if [ "$1" = "--mcp-config" ]; then
        cp "$2" "#{tmp_dir}/config.json"
        echo "$2" > "#{tmp_dir}/config_path"
      fi
      shift
    done
    """
  end

  defp request(walk, method, params \\ %{}),
    do: post(walk, %{jsonrpc: "2.0", id: 7, method: method, params: params})

  defp post(walk, body, headers \\ %{}) do
    body = if is_binary(body), do: body, else: Jason.encode!(body)
    names = Map.new(walk.headers, fn {name, value} -> {String.downcase(name), value} end)

    headers =
      %{"content-type" => "application/json"} |> Map.merge(names) |> Map.merge(headers)

    Req.post!(walk.url, body: body, headers: headers, retry: false)
  end

  defp message_start(id, usage) do
    stream_event(%{type: "message_start", message: %{id: id, usage: usage}})
  end

  defp message_delta(usage), do: stream_event(%{type: "message_delta", usage: usage})
  defp stream_event(event), do: %{type: "stream_event", event: event}

  defp result(fields),
    do: Map.merge(%{type: "result", subtype: "success", is_error: false, result: "Done"}, fields)

  # Prints these events one after the other, with one as large as a screenshot between.
  defp claude_streams(folder, events) do
    large = %{type: "user", message: String.duplicate("a", 300_000)}
    lines = Enum.map_join([large | events], &(Jason.encode!(&1) <> "\n"))
    File.write!(Path.join(folder, "events"), lines)
    executable(folder, "claude", ~S[cat "$(dirname "$0")/events"])
  end

  defp received_usage do
    receive do
      {:report, {:usage_usd, usage}} -> [usage | received_usage()]
    after
      0 -> []
    end
  end

  defp eventually(condition, tries \\ 100) do
    cond do
      condition.() -> true
      tries == 0 -> false
      true -> Process.sleep(20) && eventually(condition, tries - 1)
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
    case System.cmd("/bin/sh", ["-c", "kill -0 -- #{pid}"], env: [], stderr_to_stdout: true) do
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
