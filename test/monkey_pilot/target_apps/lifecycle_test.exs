defmodule MonkeyPilot.TargetApps.LifecycleTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.Repo
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation

  setup ~M{tmp_dir} do
    {:ok, stand_in: StandInApp.create!(Path.join(tmp_dir, "bananas"))}
  end

  defp target_app(stand_in, changes \\ %{}) do
    {:ok, target_app} = TargetApps.create_target_app(Map.merge(stand_in.attrs, changes))
    target_app
  end

  # Returns every report about the preparation, the last one first.
  defp reports(%Preparation{id: id} = preparation, earlier \\ []) do
    receive do
      {TargetApps, %Preparation{id: ^id, result: nil} = report} ->
        reports(preparation, [report | earlier])

      {TargetApps, %Preparation{id: ^id} = report} ->
        [report | earlier]
    after
      15_000 -> flunk("the preparation did not end")
    end
  end

  defp prepare(target_app) do
    {:ok, preparation} = TargetApps.prepare(target_app)
    preparation |> reports() |> hd()
  end

  defp executable!(path, script) do
    File.write!(path, "#!/bin/sh\n#{script}\n")
    File.chmod!(path, 0o755)
    path
  end

  # A shell whose setup file is read only when it is interactive, as zsh reads `~/.zshrc`.
  defp shell_with_setup!(folder, setup) do
    executable!(Path.join(folder, "bash"), """
    case " $* " in *" -i "*) #{setup} ;; esac
    exec /bin/sh "$@"\
    """)
  end

  test "resets and starts a target app, and reports each step", ~M{stand_in} do
    {:ok, preparation} = stand_in |> target_app() |> TargetApps.prepare()
    reports = preparation |> reports() |> Enum.reverse()

    assert Enum.map(reports, & &1.steps) == [
             [stop: :now, reset: :waiting, start: :waiting],
             [stop: :done, reset: :now, start: :waiting],
             [stop: :done, reset: :done, start: :now],
             [stop: :done, reset: :done, start: :done]
           ]

    assert List.last(reports).result == :ready
    assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}
  end

  test "a folder whose name ends in a space keeps it", ~M{tmp_dir} do
    stand_in = StandInApp.create!(Path.join(tmp_dir, "bananas "))
    target_app = target_app(stand_in)

    assert target_app.folder == stand_in.folder
    assert prepare(target_app).result == :ready
  end

  describe "the commands" do
    test "run in the target app's folder, without MonkeyPilot's own variables", ~M{stand_in} do
      # Erlang sets this one for MonkeyPilot itself.
      assert System.get_env("BINDIR")

      report = stand_in |> target_app(%{"reset_command" => "pwd; env; exit 1"}) |> prepare()

      # What the computer's own setup sets in every login shell, which differs on Linux.
      only_home = for {name, value} <- System.get_env(), do: {name, if(name == "HOME", do: value)}
      {setup, 0} = System.cmd("/bin/sh", ["-l", "-c", "env"], env: only_home)

      names = variable_names(report.output)
      assert report.output =~ stand_in.folder
      assert "HOME" in names

      assert (names -- variable_names(setup)) --
               ~w(HOME USER LOGNAME LANG TMPDIR SSH_AUTH_SOCK PATH SHELL TERM
                         PWD OLDPWD SHLVL _ __CF_USER_TEXT_ENCODING) == []
    end

    defp variable_names(output),
      do: ~r/^([A-Za-z_]+)=/m |> Regex.scan(output) |> Enum.map(&List.last/1)

    test "run through the chosen shell", ~M{stand_in} do
      command = ~S(echo "version: ${BASH_VERSION:-none}"; exit 1)

      for {shell, expected} <- [{"bash", ~r/version: \d/}, {"/bin/bash", ~r/version: \d/}] do
        report =
          stand_in |> target_app(%{"shell" => shell, "reset_command" => command}) |> prepare()

        assert report.output =~ expected
      end
    end

    test "find a tool that only the setup of an interactive shell knows",
         ~M{stand_in, tmp_dir} do
      tools = Path.join(tmp_dir, "a developer's tools")
      File.mkdir!(tools)
      executable!(Path.join(tools, "reset-tool"), "printf 'from the tool' > data")
      shell = shell_with_setup!(tmp_dir, "PATH=\"#{tools}:$PATH\"; export PATH; echo Welcome")

      report =
        stand_in
        |> target_app(%{"shell" => shell, "reset_command" => "reset-tool"})
        |> prepare()

      assert report.result == :ready
      assert StandInApp.read_page(stand_in.port) == {:ok, "from the tool"}
    end

    test "get the tools that the shell's setup chooses for the target app's folder",
         ~M{stand_in, tmp_dir} do
      tools = Path.join(stand_in.folder, "tools")
      File.mkdir!(tools)
      executable!(Path.join(tools, "reset-tool"), "printf 'from the folder' > data")
      setup = ~S([ -d "$PWD/tools" ] && PATH="$PWD/tools:$PATH"; export PATH)
      shell = shell_with_setup!(tmp_dir, setup)

      report =
        stand_in
        |> target_app(%{"shell" => shell, "reset_command" => "reset-tool"})
        |> prepare()

      assert report.result == :ready
      assert StandInApp.read_page(stand_in.port) == {:ok, "from the folder"}
    end

    test "can be stopped at once while that setup hangs, and nothing of it is left",
         ~M{stand_in, tmp_dir} do
      pids = Path.join(tmp_dir, "pids")
      shell = shell_with_setup!(tmp_dir, "sleep 60 & echo $$ $! >> '#{pids}'; wait")
      {:ok, preparation} = TargetApps.prepare(target_app(stand_in, %{"shell" => shell}))
      StandInApp.wait_until(fn -> File.exists?(pids) and File.read!(pids) =~ "\n" end)

      :ok = TargetApps.stop_preparing(preparation)

      # Far less than the 10 seconds that the shell would get.
      assert_receive {TargetApps, %Preparation{result: :stopped}}, 2_000
      StandInApp.wait_until(fn -> StandInApp.running(tmp_dir) == [] end)
    end

    test "run without that setup when it hangs, and nothing of it is left",
         ~M{stand_in, tmp_dir} do
      pids = Path.join(tmp_dir, "pids")
      shell = shell_with_setup!(tmp_dir, "sleep 60 & echo $$ $! >> '#{pids}'; wait")
      ProcessConfig.put(:login_shell_limit_ms, 3_000)

      assert prepare(target_app(stand_in, %{"shell" => shell})).result == :ready
      assert length(String.split(File.read!(pids))) == 2
      StandInApp.wait_until(fn -> StandInApp.running(tmp_dir) == [] end)
    end

    test "do not run when the shell is not on this computer", ~M{stand_in} do
      report = stand_in |> target_app(%{"shell" => "no-such-shell"}) |> prepare()

      assert report.result == {:failed, :shell_not_found}
      assert report.steps == [stop: :not_reached, reset: :not_reached, start: :not_reached]
    end

    test "do not run when the login shell hangs, and nothing of it is left",
         ~M{stand_in, tmp_dir} do
      hanging = Path.join(tmp_dir, "hanging_shell")
      pids = Path.join(stand_in.folder, "pids")
      File.write!(hanging, "#!/bin/sh\nsleep 60 &\necho $$ $! >> '#{pids}'\nwait\n")
      File.chmod!(hanging, 0o755)
      ProcessConfig.put(:login_shell, hanging)
      ProcessConfig.put(:login_shell_limit_ms, 3_000)
      target_app = target_app(stand_in, %{"shell" => "no-such-shell"})

      assert prepare(target_app).result == {:failed, :shell_not_found}
      assert length(String.split(File.read!(pids))) == 2
      StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
    end

    test "do not run when the folder is gone", ~M{stand_in} do
      target_app = target_app(stand_in)
      File.rename!(stand_in.folder, stand_in.folder <> "-moved")
      on_exit(fn -> File.rename!(stand_in.folder <> "-moved", stand_in.folder) end)

      assert prepare(target_app).result == {:failed, :folder_missing}
    end
  end

  describe "a command that fails" do
    test "ends the preparation with what the reset said", ~M{stand_in} do
      command = ~S(printf '\033[31mNo database\033[0m\n'; echo "Try again" >&2; exit 3)
      report = stand_in |> target_app(%{"reset_command" => command}) |> prepare()

      assert report.result == {:failed, {:command_failed, :reset, 3}}
      assert report.steps == [stop: :done, reset: :failed, start: :not_reached]
      assert report.command == command
      assert report.output == "No database\nTry again"
    end

    test "keeps the end of a long output", ~M{stand_in} do
      command = "seq 1 20000; echo the end; exit 1"
      report = stand_in |> target_app(%{"reset_command" => command}) |> prepare()

      assert String.ends_with?(report.output, "\n19999\n20000\nthe end")
      assert byte_size(report.output) <= 64_000
    end

    test "gets no answer to a question, instead of waiting for one", ~M{stand_in} do
      command = "printf 'Erase everything? '; read answer || exit 4"
      report = stand_in |> target_app(%{"reset_command" => command}) |> prepare()

      assert report.result == {:failed, {:command_failed, :reset, 4}}
      assert report.output == "Erase everything?"
    end

    test "is a start command that ends before the app answers", ~M{stand_in} do
      report =
        stand_in |> target_app(%{"start_command" => "echo Bad config; exit 1"}) |> prepare()

      assert report.result == {:failed, {:command_failed, :start, 1}}
      assert report.steps == [stop: :done, reset: :done, start: :failed]
      assert report.output == "Bad config"
    end

    test "is a start command whose app does not answer in time", ~M{stand_in} do
      ProcessConfig.put(:start_limit_ms, 1_000)
      command = "SILENT=1 " <> stand_in.attrs["start_command"]
      report = stand_in |> target_app(%{"start_command" => command}) |> prepare()

      assert report.result == {:failed, {:no_answer, 1_000}}
      assert report.output == "Serving"
      assert StandInApp.running(stand_in.folder) == []
    end
  end

  describe "when something already answers at the URL" do
    test "nothing runs, and the other program keeps running", ~M{stand_in} do
      :ok = StandInApp.start_by_hand!(stand_in)
      report = stand_in |> target_app() |> prepare()

      assert report.result == {:failed, :already_answers}
      assert report.steps == [stop: :not_reached, reset: :not_reached, start: :not_reached]
      assert StandInApp.read_page(stand_in.port) == {:ok, "old"}
    end

    test "the target app that already runs keeps running", ~M{stand_in, tmp_dir} do
      other = StandInApp.create!(Path.join(tmp_dir, "other"))
      :ok = StandInApp.start_by_hand!(other)

      assert prepare(target_app(stand_in)).result == :ready
      assert prepare(target_app(other)).result == {:failed, :already_answers}
      assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}
    end
  end

  describe "the target app from the last preparation" do
    test "is stopped before the next one, with everything it started", ~M{stand_in} do
      target_app = target_app(stand_in)
      assert prepare(target_app).result == :ready
      first = StandInApp.running(stand_in.folder)
      File.write!(Path.join(stand_in.folder, "data"), "changed by a test run")

      assert prepare(target_app).result == :ready
      assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}

      second = StandInApp.running(stand_in.folder)
      assert [length(first), length(second)] == [2, 2]
      assert first -- second == first
    end

    test "can end by itself just as the next one begins", ~M{stand_in} = context do
      target_app = target_app(stand_in)
      assert prepare(target_app).result == :ready
      processes = StandInApp.running(stand_in.folder)

      # Puts the end of the app right behind the request.
      :ok = :sys.suspend(context.lifecycle)
      preparing = Task.async(fn -> prepare(target_app) end)
      wait_for_message(context.lifecycle, &match?({:"$gen_call", _from, {:prepare, _, _}}, &1))
      StandInApp.kill(processes)
      wait_for_message(context.lifecycle, &match?({_port, {:exit_status, _status}}, &1))
      :ok = :sys.resume(context.lifecycle)

      assert Task.await(preparing, 15_000).result == :ready
      assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}
    end

    test "is stopped when MonkeyPilot quits, even when it refuses", ~M{stand_in} do
      ProcessConfig.put(:stop_grace_ms, 500)
      command = "STUBBORN=1 " <> stand_in.attrs["start_command"]
      assert prepare(target_app(stand_in, %{"start_command" => command})).result == :ready
      assert length(StandInApp.running(stand_in.folder)) == 2

      :ok = stop_supervised!(TargetApps)
      assert StandInApp.running(stand_in.folder) == []
    end

    test "is stopped when its start command ends and leaves it behind", ~M{stand_in} do
      leave = "SILENT=1 ./serve >/dev/null 2>&1 & until [ -s pids ]; do sleep 0.05; done; exit 3"

      report = stand_in |> target_app(%{"start_command" => leave}) |> prepare()
      assert report.result == {:failed, {:command_failed, :start, 3}}
      assert StandInApp.running(stand_in.folder) == []
    end

    test "is stopped by the next launch after a crash", ~M{stand_in} = context do
      assert prepare(target_app(stand_in)).result == :ready
      assert length(StandInApp.running(stand_in.folder)) == 2

      crash_and_relaunch(context)
      assert StandInApp.running(stand_in.folder) == []
    end

    test "is stopped after a crash even when only its helper is left", ~M{stand_in} = context do
      assert prepare(target_app(stand_in)).result == :ready
      [server, helper] = StandInApp.running(stand_in.folder)

      crash_and_relaunch(context, fn ->
        StandInApp.kill([server])
        assert StandInApp.running(stand_in.folder) == [helper]
      end)

      assert StandInApp.running(stand_in.folder) == []
    end
  end

  test "a process that got the id of a recorded one is left alone", ~M{stand_in} = context do
    :ok = StandInApp.start_by_hand!(stand_in)
    [pid | _helper] = StandInApp.running(stand_in.folder)

    # The record of a process with the same id that ended long ago.
    crash_and_relaunch(context, fn ->
      Repo.insert_all("started_processes", [
        [pid: String.to_integer(pid), started_at: "Thu Jan 1 00:00:00 2026"]
      ])
    end)

    assert length(StandInApp.running(stand_in.folder)) == 2
  end

  defp wait_for_message(process, matches?) do
    StandInApp.wait_until(fn ->
      {:messages, messages} = Process.info(process, :messages)
      Enum.any?(messages, matches?)
    end)
  end

  # Ends the lifecycle with no chance to clean up, and calls `meanwhile`. Then starts
  # it again, and returns once it has dealt with what it found.
  defp crash_and_relaunch(context, meanwhile \\ fn -> :ok end) do
    monitor = Process.monitor(context.lifecycle)
    Process.exit(context.lifecycle, :kill)
    assert_receive {:DOWN, ^monitor, :process, _pid, :killed}
    meanwhile.()
    _ = :sys.get_state(start_supervised!({TargetApps, [context.data_folder]}))
  end

  describe "stop_preparing/1" do
    test "stops a command that runs, and everything it started", ~M{stand_in} do
      # The reset itself starts the app, and then waits.
      command = "PORT=#{stand_in.port} SILENT=1 ./serve"

      {:ok, preparation} =
        stand_in |> target_app(%{"reset_command" => command}) |> TargetApps.prepare()

      StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

      :ok = TargetApps.stop_preparing(preparation)
      [report | _earlier] = reports(preparation)

      assert report.result == :stopped
      assert report.steps == [stop: :done, reset: :stopped, start: :not_reached]
      assert StandInApp.running(stand_in.folder) == []
    end

    test "erases nothing when the reset did not start yet", ~M{stand_in} do
      # The app from before refuses to stop, so there is time to cancel.
      ProcessConfig.put(:stop_grace_ms, 3_000)
      command = "STUBBORN=1 " <> stand_in.attrs["start_command"]
      target_app = target_app(stand_in, %{"start_command" => command})
      assert prepare(target_app).result == :ready
      data = Path.join(stand_in.folder, "data")
      File.write!(data, "old")

      {:ok, preparation} = TargetApps.prepare(target_app)
      assert_receive {TargetApps, %Preparation{steps: [{:stop, :now} | _rest]}}, 15_000
      :ok = TargetApps.stop_preparing(preparation)

      [report | _earlier] = reports(preparation)
      assert report.result == :stopped
      assert report.steps == [stop: :stopped, reset: :not_reached, start: :not_reached]
      assert File.read!(data) == "old"
    end
  end

  test "removing a target app stops its preparation", ~M{stand_in} do
    target_app = target_app(stand_in, %{"start_command" => "SILENT=1 ./serve"})
    {:ok, preparation} = TargetApps.prepare(target_app)
    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

    :ok = TargetApps.remove_target_app(target_app)

    assert hd(reports(preparation)).result == :stopped
    assert StandInApp.running(stand_in.folder) == []
  end

  test "only one preparation happens at a time", ~M{stand_in} do
    target_app = target_app(stand_in, %{"reset_command" => "sleep 30"})
    {:ok, preparation} = TargetApps.prepare(target_app)

    assert TargetApps.prepare(target_app) == {:error, :busy}
    :ok = TargetApps.stop_preparing(preparation)
    assert hd(reports(preparation)).result == :stopped
  end

  test "a preparation stops when the process that asked for it ends", ~M{stand_in} do
    target_app = target_app(stand_in, %{"start_command" => "SILENT=1 ./serve"})

    caller =
      start_supervised!(
        {Task, fn -> TargetApps.prepare(target_app) && Process.sleep(:infinity) end}
      )

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)
    Process.exit(caller, :kill)
    StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
  end
end
