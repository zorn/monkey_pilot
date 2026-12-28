defmodule MonkeyPilotWeb.TestRunLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  import Phoenix.ConnTest, only: [get: 2]

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.FakeBrowser
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.Repo
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.TestRun

  # Real commands run, and the computer can be busy.
  @wait [timeout: 15_000]

  # What the fake AI tool does without a script of its own.
  @report "The expected result was met. No bugs."

  setup ~M{conn, tmp_dir} do
    FakeAiTool.use_with(readiness: :ready)
    stand_in = StandInApp.create!(Path.join(tmp_dir, "bananas"))
    {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
    test_plan = TestPlans.create_from_outline(target_app)
    {:ok, conn: conn, stand_in: stand_in, target_app: target_app, test_plan: test_plan}
  end

  defp change(target_app, attrs) do
    {:ok, _target_app} = TargetApps.update_target_app(target_app, attrs)
    :ok
  end

  # The URL of the last screenshot of the test run at `path`.
  defp capture(path) do
    run = Repo.get!(TestRun, Path.basename(path))
    "/captures/#{run.capture_owner}/001-after.png"
  end

  # Presses Run and confirms.
  defp run(conn, test_plan, label \\ "") do
    conn
    |> visit(~p"/test-plans/#{test_plan}/runs/new")
    |> fill_in("Label (optional)", with: label)
    |> click_button("Reset and run")
    |> assert_has("main [aria-live=polite]", @wait)
  end

  # The reset waits until the test calls `release_reset/1`.
  defp hold_reset(target_app) do
    change(target_app, %{"reset_command" => "until [ -f .git/go ]; do sleep 0.05; done; ./reset"})
  end

  defp release_reset(stand_in), do: File.write!(Path.join(stand_in.folder, ".git/go"), "")

  defp data(stand_in), do: File.read!(Path.join(stand_in.folder, "data"))

  test "gets the target app ready step by step, and then the walk begins",
       ~M{conn, stand_in, target_app, test_plan} do
    hold_reset(target_app)

    session =
      conn
      |> run(test_plan, " v1.4 candidate ")
      |> assert_has("h1", [text: "Getting ready"] ++ @wait)
      |> assert_has("p", text: "bananas, v1.4 candidate, main at ")
      |> assert_has("li", [text: "Reset its local data Now"] ++ @wait)
      |> assert_has("li", text: "Stop bananas Done")
      |> assert_has("li", text: "Start bananas Waiting")
      |> assert_has("li", text: "Open bananas in the test browser Waiting")
      |> refute_has("li", text: "Download")
      |> assert_has("nav a[aria-current=page]", text: "Running now")
      |> assert_has("nav a", text: "Untitled test plan Getting ready")

    release_reset(stand_in)

    session
    |> assert_has("h1", [text: @report] ++ @wait)
    |> assert_has("dd", text: "Did not change during the run")
    |> assert_has("nav a", text: "v1.4 candidate, ")
    |> assert_has("nav a", text: "Untitled test plan All met")

    assert data(stand_in) == "fresh"
    assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}
  end

  test "goes on when the user leaves the screen, and shows how far it is when they return",
       ~M{conn, stand_in, target_app, test_plan} do
    hold_reset(target_app)

    session =
      conn
      |> run(test_plan)
      |> assert_has("li", [text: "Reset its local data Now"] ++ @wait)
      |> click_link("nav a", "Settings")
      |> assert_has("nav a", text: "Untitled test plan Getting ready")
      |> click_link("nav a", "Untitled test plan")
      |> click_link("nav a", "Running now")
      |> assert_has("li", text: "Reset its local data Now")
      |> click_link("nav a", "Settings")

    release_reset(stand_in)
    assert_has(session, "nav a", [text: "Untitled test plan All met"] ++ @wait)
  end

  test "a failed command ends the run, and the report shows what it said",
       ~M{conn, target_app, test_plan} do
    change(target_app, %{"reset_command" => "echo No database; exit 3"})

    conn
    |> run(test_plan)
    |> assert_has("h1", [text: "Failed. The reset command didn't work."] ++ @wait)
    |> assert_has("p",
      text: "Nothing was tested, because MonkeyPilot couldn't get bananas to its starting state."
    )
    |> assert_has("p", text: "The command ended with exit status 3.")
    |> assert_has("pre", text: "$ echo No database; exit 3 No database")
    |> assert_has("nav a", text: "Untitled test plan Failed")
    |> click_link("Try again")
    |> assert_has("h1", text: "Start a run")
  end

  test "Stop ends the run as stopped, with everything it started",
       ~M{conn, stand_in, target_app, test_plan} do
    change(target_app, %{"start_command" => "SILENT=1 ./serve"})

    session =
      conn |> run(test_plan) |> assert_has("li", [text: "Start bananas Now"] ++ @wait)

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

    session
    |> click_button("Stop")
    |> assert_has("h1", [text: "You stopped this run."] ++ @wait)
    |> assert_has("p", text: "Nothing was tested")
    |> assert_has("nav a", text: "Untitled test plan Stopped")

    assert StandInApp.running(stand_in.folder) == []
  end

  describe "the test browser" do
    test "is downloaded first, with its progress", ~M{conn, stand_in, test_plan} do
      test = self()

      FakeBrowser.use_with(
        installed?: false,
        install: fn on_progress ->
          on_progress.(%{item: "Chromium", percent: 40})
          send(test, {:installing, self()})
          receive do: (:go_on -> :ok)
        end
      )

      session = run(conn, test_plan)
      assert_receive {:installing, installer}, 15_000

      session
      |> assert_has("li",
        text: "Download the test browser. About 370 MB, first run only. Now, Chromium 40%"
      )
      |> assert_has("li", text: "Stop bananas Waiting")

      assert data(stand_in) == "old"
      send(installer, :go_on)
      assert_has(session, "h1", [text: @report] ++ @wait)
    end

    test "can be stopped while it downloads", ~M{conn, stand_in, test_plan} do
      test = self()

      FakeBrowser.use_with(
        installed?: false,
        install: fn _on_progress ->
          send(test, {:installing, self()})
          Process.sleep(:infinity)
        end
      )

      session = run(conn, test_plan)
      assert_receive {:installing, installer}, 15_000
      monitor = Process.monitor(installer)

      session
      |> click_button("Stop")
      |> assert_has("h1", [text: "You stopped this run."] ++ @wait)

      assert_receive {:DOWN, ^monitor, :process, _pid, _reason}
      assert data(stand_in) == "old"
    end

    test "that can't be downloaded fails the run", ~M{conn, stand_in, test_plan} do
      FakeBrowser.use_with(installed?: false, install: fn _ -> {:error, "No internet."} end)

      conn
      |> run(test_plan)
      |> assert_has(
        "h1",
        [text: "Failed. The test browser couldn't be downloaded."] ++ @wait
      )
      |> assert_has("p", text: "No internet.")

      assert data(stand_in) == "old"
    end

    @tag :capture_log
    test "whose download crashes fails the run", ~M{conn, stand_in, test_plan} do
      FakeBrowser.use_with(installed?: false, install: fn _ -> raise "Out of disk space" end)

      conn
      |> run(test_plan)
      |> assert_has(
        "h1",
        [text: "Failed. The test browser couldn't be downloaded."] ++ @wait
      )
      |> assert_has("p", text: "Out of disk space")

      assert data(stand_in) == "old"
    end

    test "that doesn't start fails the run", ~M{conn, test_plan} do
      FakeBrowser.use_with(start: fn -> {:error, "It is broken."} end)

      conn
      |> run(test_plan)
      |> assert_has("h1", [text: "Failed. The test browser couldn't open the app."] ++ @wait)
      |> assert_has("p", text: "It is broken.")
    end
  end

  test "a run fails when the commands are being tested by the time it gets there",
       ~M{conn, stand_in, target_app, test_plan} do
    test = self()

    FakeBrowser.use_with(
      installed?: false,
      install: fn _on_progress ->
        send(test, {:installing, self()})
        receive do: (:go_on -> :ok)
      end
    )

    session = run(conn, test_plan)
    assert_receive {:installing, installer}, 15_000
    hold_reset(target_app)
    {:ok, testing} = target_app.id |> TargetApps.get_target_app!() |> TargetApps.test_commands()
    send(installer, :go_on)

    session
    |> assert_has("h1", [text: "Failed. MonkeyPilot was testing commands."] ++ @wait)
    |> assert_has("p", text: "Nothing was tested")

    # The test of the commands goes on.
    assert data(stand_in) == "old"
    release_reset(stand_in)
    testing_id = testing.id
    assert_receive {TargetApps, %{id: ^testing_id, result: :ready}}, 15_000
  end

  @tag :capture_log
  test "a run fails when the process that prepares its target app crashes",
       ~M{conn, stand_in, target_app, test_plan, lifecycle, data_folder} do
    change(target_app, %{"reset_command" => "PORT=#{stand_in.port} SILENT=1 ./serve"})

    session =
      conn |> run(test_plan) |> assert_has("li", [text: "Reset its local data Now"] ++ @wait)

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

    crash(lifecycle)

    session
    |> assert_has("h1", [text: "Failed. MonkeyPilot was cut off."] ++ @wait)
    |> assert_has("p", text: "Nothing was tested")

    # Its supervisor starts it again, and then it stops what it left.
    _ = :sys.get_state(start_supervised!({TargetApps, [data_folder]}))
    assert StandInApp.running(stand_in.folder) == []
  end

  describe "a second run" do
    setup ~M{conn, target_app, test_plan} do
      hold_reset(target_app)
      other = TestPlans.create_from_outline(target_app)
      {:ok, _other} = TestPlans.update_text(other, "# Finish a to-do\n\n**Expect:** it is done.")
      waiting = visit(conn, ~p"/test-plans/#{test_plan}/runs/new")
      {:ok, other: other, waiting: waiting}
    end

    test "has to wait, and the other test plan says why",
         ~M{conn, stand_in, test_plan, other, waiting} do
      other_plan = visit(conn, ~p"/test-plans/#{other}")
      running = run(conn, test_plan)

      other_plan
      |> assert_has("button[disabled]", text: "Run")
      |> assert_has("nav p",
        text: ~s(MonkeyPilot is running "Untitled test plan". Only one run happens at a time.)
      )

      waiting
      |> assert_has("[role=alert] h2", text: "Another run is in progress")
      |> assert_has("button[disabled]", text: "Reset and run")

      release_reset(stand_in)
      assert_has(running, "h1", [text: @report] ++ @wait)

      other_plan |> click_link("nav a", "Run") |> assert_has("h1", text: "Start a run")

      waiting
      |> refute_has("[role=alert] h2", text: "Another run is in progress")
      |> assert_has("button:not([disabled])", text: "Reset and run")
    end

    test "keeps the commands of a target app from being tested",
         ~M{conn, stand_in, target_app, test_plan} do
      testing = conn |> visit(~p"/target-apps/#{target_app}") |> click_button("Test commands")
      running = run(conn, test_plan)

      testing
      |> click_button("Reset and test")
      |> assert_has("h2", text: "MonkeyPilot is already starting a target app")

      release_reset(stand_in)
      assert_has(running, "h1", [text: @report] ++ @wait)
    end

    test "from a window that confirms at the same moment is refused",
         ~M{conn, stand_in, other, waiting} do
      test = self()

      # Holds both windows at their last check, which comes before either run exists.
      FakeAiTool.use_with(
        readiness: fn ->
          send(test, {:checking, self()})
          receive do: (:go_on -> :ready)
        end
      )

      second = visit(conn, ~p"/test-plans/#{other}/runs/new")
      go_on(1)
      sessions = Enum.map([waiting, second], &click_button(&1, "Reset and run"))
      go_on(2)
      FakeAiTool.use_with(readiness: :ready)

      StandInApp.wait_until(fn -> TestRuns.in_progress() != nil end)
      for session <- sessions, do: assert_has(session, "nav a", [text: "Getting ready"] ++ @wait)

      home =
        conn
        |> visit(~p"/")
        |> assert_has("nav .joystick-status", text: "Getting ready", count: 1)

      release_reset(stand_in)
      assert_has(home, "nav .joystick-status", [text: "All met", count: 1] ++ @wait)
      assert_has(home, "nav .joystick-status", text: "Never run", count: 1)
    end
  end

  # Waits for this many checks, and only then answers them.
  defp go_on(count) do
    checkers =
      for _check <- 1..count do
        assert_receive {:checking, checker}, 15_000
        checker
      end

    Enum.each(checkers, &send(&1, :go_on))
  end

  test "past runs are listed newest first", ~M{conn, target_app, test_plan} do
    change(target_app, %{"reset_command" => "exit 1"})
    conn |> run(test_plan, "v1") |> assert_has("h1", [text: "Failed."] ++ @wait)

    conn
    |> run(test_plan, "v2")
    |> assert_has("h1", [text: "Failed."] ++ @wait)
    |> assert_has(".joystick-column a:nth-of-type(2)", text: "v2, ")
    |> assert_has(".joystick-column a:nth-of-type(3)", text: "v1, ")
    |> click_link("nav a", "v1, ")
    |> assert_has("p", text: "bananas, v1, main at ")
  end

  test "a run keeps its own copy of the test plan, so an edit asks for a rerun",
       ~M{conn, target_app, test_plan} do
    change(target_app, %{"reset_command" => "exit 1"})

    conn
    |> run(test_plan)
    |> assert_has("h1", [text: "Failed."] ++ @wait)
    |> click_link("nav a", "Test plan")
    |> fill_in("Test plan, in Markdown", with: "# Add a to-do")
    |> assert_has("nav p", text: "Save or cancel your edit to run this plan.")
    |> assert_has("button[disabled]", text: "Run")
    |> click_button("Save")
    |> assert_has("nav a", text: "Add a to-do Needs a rerun")
    |> assert_has("nav p", text: "These runs are from before your edit.")
    |> assert_has(".joystick-column a", text: "Failed")
  end

  test "the report says when the repo changed during the run",
       ~M{conn, stand_in, target_app, test_plan} do
    hold_reset(target_app)
    session = run(conn, test_plan)
    GitRepo.git!(stand_in.folder, ["switch", "--quiet", "--create", "other"])
    release_reset(stand_in)

    session
    |> assert_has("h1", [text: @report] ++ @wait)
    |> assert_has("dd", text: "Changed during the run, to other at ")
  end

  test "a repo with no branch checked out is tested at its commit",
       ~M{conn, stand_in, test_plan} do
    GitRepo.git!(stand_in.folder, ["switch", "--quiet", "--detach"])
    commit = stand_in.folder |> GitRepo.git!(["rev-parse", "HEAD"]) |> String.slice(0, 7)

    conn
    |> visit(~p"/test-plans/#{test_plan}/runs/new")
    |> assert_has("main", text: "No branch, at #{commit}.")
    |> click_button("Reset and run")
    |> assert_has("h1", [text: @report] ++ @wait)
    |> assert_has("p", text: "bananas, #{commit}", exact: true)
  end

  test "the report says when files changed during the run",
       ~M{conn, stand_in, target_app, test_plan} do
    hold_reset(target_app)
    session = run(conn, test_plan)
    File.write!(Path.join(stand_in.folder, "new_file"), "")
    release_reset(stand_in)

    session
    |> assert_has("h1", [text: @report] ++ @wait)
    |> assert_has("dd", text: "Files changed during the run")
  end

  test "the report says when the repo can't be read at the end",
       ~M{conn, stand_in, target_app, test_plan} do
    hold_reset(target_app)

    session =
      conn |> run(test_plan) |> assert_has("li", [text: "Reset its local data Now"] ++ @wait)

    moved = stand_in.folder <> "-moved"
    File.rename!(stand_in.folder, moved)

    session
    |> click_button("Stop")
    |> assert_has("h1", [text: "You stopped this run."] ++ @wait)
    |> assert_has("dd", text: "Unknown at the end of the run")

    File.rename!(moved, stand_in.folder)
  end

  describe "deleting" do
    test "a test plan counts its runs, and deletes them with their screenshots",
         ~M{conn, test_plan} do
      conn |> run(test_plan, "v1") |> assert_has("h1", [text: @report] ++ @wait)
      session = conn |> run(test_plan) |> assert_has("h1", [text: @report] ++ @wait)

      path = PhoenixTest.Driver.current_path(session)
      capture = capture(path)
      assert get(conn, capture).status == 200

      session
      |> click_link("nav a", "Test plan")
      |> click_button("Delete test plan")
      |> assert_has("[role=alertdialog] h2", text: "Delete this test plan and its 2 runs?")
      |> assert_has("[role=alertdialog] p",
        text:
          "This also deletes the reports, screenshots, and videos of its runs. Includes 1 labeled run."
      )
      |> click_button("[role=alertdialog] button", "Delete test plan")
      |> assert_has("h1", text: "bananas")

      assert get(conn, capture).status == 404
      assert_raise Ecto.NoResultsError, fn -> visit(conn, path) end
    end

    test "a target app counts its runs, and deletes them with their screenshots",
         ~M{conn, target_app, test_plan} do
      session = conn |> run(test_plan, "v1") |> assert_has("h1", [text: @report] ++ @wait)

      capture = session |> PhoenixTest.Driver.current_path() |> capture()

      assert get(conn, capture).status == 200

      conn
      |> visit(~p"/target-apps/#{target_app}")
      |> click_button("Remove target app")
      |> assert_has("[role=alertdialog] p",
        text:
          "This deletes its 1 test plan and 1 run, with their reports, screenshots, and videos. Includes 1 labeled run."
      )
      |> click_button("[role=alertdialog] button", "Remove target app")

      # The window with the report closes too.
      assert_has(session, "[role=alert]", text: "bananas was removed from MonkeyPilot.")
      assert get(conn, capture).status == 404
    end

    test "a test plan stops its run in progress",
         ~M{conn, stand_in, target_app, test_plan} do
      change(target_app, %{"start_command" => "SILENT=1 ./serve"})

      # Its button is disabled during a run, but the question can be open already.
      deleting =
        conn |> visit(~p"/test-plans/#{test_plan}") |> click_button("Delete test plan")

      running = run(conn, test_plan)
      StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

      deleting
      |> assert_has("button[disabled]", text: "Delete test plan")
      |> assert_has("[role=alertdialog] h2", text: "Delete this test plan and its 1 run?")
      |> click_button("[role=alertdialog] button", "Delete test plan")
      |> assert_has("h1", text: "bananas")

      assert_has(running, "[role=alert]", text: "The test plan was deleted.")
      StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
      run_another_plan(conn, target_app)
    end

    test "a target app stops its run in progress",
         ~M{conn, stand_in, target_app, test_plan} do
      change(target_app, %{"start_command" => "SILENT=1 ./serve"})
      running = run(conn, test_plan)
      StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

      conn
      |> visit(~p"/target-apps/#{target_app}")
      |> click_button("Remove target app")
      |> click_button("[role=alertdialog] button", "Remove target app")

      assert_has(running, "[role=alert]", text: "bananas was removed from MonkeyPilot.")
      StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
      assert conn |> visit(~p"/") |> refute_has("nav a", text: "bananas")
    end
  end

  # Nothing of the deleted run is in the way.
  defp run_another_plan(conn, target_app) do
    change(target_app, %{"reset_command" => "exit 1"})
    test_plan = TestPlans.create_from_outline(target_app)
    conn |> run(test_plan) |> assert_has("h1", [text: "Failed."] ++ @wait)
  end

  describe "a run that is cut off" do
    setup ~M{conn, target_app, test_plan} do
      hold_reset(target_app)

      session =
        conn |> run(test_plan) |> assert_has("li", [text: "Reset its local data Now"] ++ @wait)

      {:ok, session: session}
    end

    @tag :capture_log
    test "when MonkeyPilot crashed is failed after the next launch",
         ~M{conn, target_app, data_folder, test_runs, session} do
      path = PhoenixTest.Driver.current_path(session)
      crash(test_runs)
      conn |> visit(path) |> assert_has("h1", text: "Getting ready")

      # What the next launch does, before it serves a screen.
      start_supervised!({TestRuns, [data_folder]}, id: :next_launch)

      conn
      |> visit(path)
      |> assert_has("h1", text: "Failed. MonkeyPilot was cut off.")
      |> assert_has("p", text: "Nothing was tested")
      |> assert_has("nav a", text: "Untitled test plan Failed")

      run_another_plan(conn, target_app)
    end

    @tag :capture_log
    test "when only its process crashed is failed at once", ~M{test_runs, session} do
      [{_id, runner, _type, _modules}] = DynamicSupervisor.which_children(test_runs)
      crash(runner)

      session
      |> assert_has("h1", text: "Failed. MonkeyPilot was cut off.")
      |> assert_has("nav a", text: "Untitled test plan Failed")
    end

    test "when the user quit MonkeyPilot is stopped", ~M{conn, session} do
      path = PhoenixTest.Driver.current_path(session)
      :ok = stop_supervised(TestRuns)

      conn |> visit(path) |> assert_has("h1", text: "Stopped, because you quit MonkeyPilot.")
    end
  end

  defp crash(process) do
    monitor = Process.monitor(process)
    Process.exit(process, :kill)
    assert_receive {:DOWN, ^monitor, :process, _pid, :killed}
  end
end
