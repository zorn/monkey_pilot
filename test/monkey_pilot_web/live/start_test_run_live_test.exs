defmodule MonkeyPilotWeb.StartTestRunLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans

  setup ~M{conn, tmp_dir} do
    FakeAiTool.use_with(readiness: :ready)
    stand_in = StandInApp.create!(Path.join(tmp_dir, "bananas"))
    {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
    test_plan = TestPlans.create_from_outline(target_app)
    session = visit(conn, ~p"/test-plans/#{test_plan}")
    {:ok, session: session, stand_in: stand_in, target_app: target_app, test_plan: test_plan}
  end

  test "Run asks first, and says what it erases and which command does it",
       ~M{session, stand_in} do
    session
    |> click_link("Run")
    |> assert_has("h1", text: "Start a run")
    |> assert_has("h2", text: "This erases the local data of bananas")
    |> assert_has("p", text: "MonkeyPilot stops bananas, runs ./reset, and starts it again.")
    |> assert_has("code", text: "./reset")
    |> assert_has("h2", text: "Check what your local setup connects to")
    |> click_link("main a", "Cancel")
    |> assert_has("h1", text: "Test plan")

    assert File.read!(Path.join(stand_in.folder, "data")) == "old"
  end

  test "shows the branch, the commit, and the uncommitted changes", ~M{session, stand_in} do
    commit = stand_in.folder |> GitRepo.git!(["rev-parse", "--short=7", "HEAD"]) |> String.trim()

    session
    |> click_link("Run")
    |> assert_has("p", text: "main, as expected, at #{commit}. 4 files have uncommitted changes.")
    |> assert_has("p", text: "It stops at 10 minutes or $5 of usage.")
    |> assert_has("p", text: "Leave the repo alone until the run ends")
    |> refute_has("h2", text: "bananas is not on main")
  end

  test "warns about another branch, and leaves it as it is", ~M{session, stand_in} do
    GitRepo.git!(stand_in.folder, ["switch", "--quiet", "--create", "dark-mode"])

    session
    |> click_link("Run")
    |> assert_has("h2", text: "bananas is not on main")
    |> assert_has("p", text: "It never switches the branch for you.")
    |> assert_has("p", text: "dark-mode at ")
    |> assert_has("button:not([disabled])", text: "Reset and run")

    assert GitRepo.git!(stand_in.folder, ["branch", "--show-current"]) == "dark-mode\n"
  end

  test "asks again when the repo changed after the screen showed it",
       ~M{session, stand_in} do
    session = click_link(session, "Run")
    GitRepo.git!(stand_in.folder, ["switch", "--quiet", "--create", "dark-mode"])

    session
    |> click_button("Reset and run")
    |> assert_has("h2", text: "The repo changed since you opened this screen")
    |> assert_has("p", text: "dark-mode at ")

    assert_nothing_ran(stand_in)
  end

  test "shows a reset command that changed in another window",
       ~M{conn, session, target_app} do
    session = click_link(session, "Run")

    conn |> visit(~p"/target-apps/#{target_app}") |> fill_in("Reset command", with: "./reset all")

    assert_has(session, "code", text: "./reset all")
  end

  describe "is blocked" do
    test "while something else answers at the URL", ~M{session, stand_in} do
      :ok = StandInApp.start_by_hand!(stand_in)

      session =
        session
        |> click_link("Run")
        |> assert_has("[role=alert] h2",
          text: "Something is already running at localhost:#{stand_in.port}"
        )
        |> assert_has("button[disabled]", text: "Reset and run")

      stand_in.folder |> StandInApp.running() |> StandInApp.kill()

      session
      |> click_button("Check again")
      |> assert_has("button:not([disabled])", text: "Reset and run")

      assert_nothing_ran(stand_in)
    end

    test "when something began to answer after the screen opened", ~M{session, stand_in} do
      # The screen looks for the app when it opens, and nothing on it shows when that is done.
      session =
        session |> click_link("Run") |> unwrap(&Phoenix.LiveViewTest.render_async(&1, 5_000))

      :ok = StandInApp.start_by_hand!(stand_in)

      session
      |> click_button("Reset and run")
      |> assert_has("[role=alert] h2", text: "Something is already running at")

      assert_nothing_ran(stand_in)
    end

    test "without a command", ~M{session, target_app} do
      {:ok, _target_app} = TargetApps.update_target_app(target_app, %{"reset_command" => ""})

      session
      |> click_link("Run")
      |> assert_has("[role=alert] h2", text: "MonkeyPilot can't run bananas yet")
      |> assert_has("[role=alert] p", text: "Still missing: reset command.")
      |> assert_has("button[disabled]", text: "Reset and run")
      |> click_link("[role=alert] a", "Change target app")
      |> assert_has("h1", text: "bananas")
    end

    test "when its folder is gone", ~M{session, stand_in} do
      File.rename!(stand_in.folder, stand_in.folder <> "-moved")

      session
      |> click_link("Run")
      |> assert_has("[role=alert] h2", text: "The folder of bananas is gone")
      |> assert_has("p", text: "MonkeyPilot can't read which release this is.")
      |> assert_has("button[disabled]", text: "Reset and run")
      |> click_link("[role=alert] a", "Change target app")
      |> assert_has("h1", text: "bananas")

      File.rename!(stand_in.folder <> "-moved", stand_in.folder)
    end

    test "when its shell is not on this computer", ~M{session, target_app} do
      {:ok, _target_app} =
        TargetApps.update_target_app(target_app, %{"shell" => "no-such-shell"})

      session
      |> click_link("Run")
      |> assert_has("[role=alert] h2", text: "MonkeyPilot can't find the shell no-such-shell")
      |> click_link("[role=alert] a", "Change target app")
      |> assert_has("h1", text: "bananas")
    end

    test "when Git can't read the repo", ~M{session, stand_in} do
      # A repo without any commit.
      File.rename!(Path.join(stand_in.folder, ".git"), stand_in.folder <> "-git")
      GitRepo.git!(stand_in.folder, ["init", "--quiet"])

      session =
        session
        |> click_link("Run")
        |> assert_has("[role=alert] h2", text: "Git can't say which release this is")
        |> assert_has("[role=alert] p", text: "HEAD")

      File.rm_rf!(Path.join(stand_in.folder, ".git"))
      File.rename!(stand_in.folder <> "-git", Path.join(stand_in.folder, ".git"))

      session
      |> click_button("Check again")
      |> assert_has("button:not([disabled])", text: "Reset and run")
    end

    test "with the reason it found, even when the settings change meanwhile",
         ~M{session, target_app, stand_in, lifecycle} do
      session =
        session |> click_link("Run") |> unwrap(&Phoenix.LiveViewTest.render_async(&1, 5_000))

      test = self()

      FakeAiTool.use_with(
        readiness: fn ->
          send(test, {:checking, self()})
          receive do: (:answer -> :not_signed_in)
        end
      )

      session = click_button(session, "Reset and run")
      assert_receive {:checking, ai_tool}, 5_000

      # A check of the new settings could not end before the start failed.
      :ok = :sys.suspend(lifecycle)
      {:ok, _target_app} = TargetApps.update_target_app(target_app, %{"starting_state" => "New"})
      send(ai_tool, :answer)
      session = assert_has(session, "[role=alert] h2", text: "Your AI tool isn't ready")
      :ok = :sys.resume(lifecycle)

      session
      |> unwrap(&Phoenix.LiveViewTest.render_async(&1, 5_000))
      |> assert_has("[role=alert] h2", text: "Your AI tool isn't ready")
      |> assert_has("button[disabled]", text: "Reset and run")

      assert_nothing_ran(stand_in)
    end

    test "while the AI tool is not ready", ~M{conn, test_plan, stand_in} do
      FakeAiTool.use_with(readiness: :not_signed_in)

      conn
      |> visit(~p"/test-plans/#{test_plan}")
      |> assert_has("nav p", text: "Set up your AI tool to run this plan.")
      |> assert_has("button[disabled]", text: "Run")

      session =
        conn
        |> visit(~p"/test-plans/#{test_plan}/runs/new")
        |> assert_has("[role=alert] h2", text: "Your AI tool isn't ready")
        |> assert_has("[role=alert] p", text: "Installed on this computer, but not signed in.")
        |> assert_has("button[disabled]", text: "Reset and run")

      FakeAiTool.use_with(readiness: :ready)

      session = click_button(session, "Check again")
      assert_has(session, "button:not([disabled])", text: "Reset and run")

      # A sign-in can expire while the screen is open.
      FakeAiTool.use_with(readiness: :not_signed_in)

      session
      |> click_button("Reset and run")
      |> assert_has("[role=alert] h2", text: "Your AI tool isn't ready")

      assert_nothing_ran(stand_in)
    end

    test "while MonkeyPilot tests commands", ~M{session, target_app} do
      {:ok, preparation} = TargetApps.test_commands(%{target_app | reset_command: "sleep 30"})

      session =
        session
        |> click_link("Run")
        |> assert_has("[role=alert] h2",
          text: "MonkeyPilot is testing the commands of a target app"
        )

      :ok = TargetApps.stop_preparing(preparation)

      session
      |> click_button("Check again")
      |> assert_has("button:not([disabled])", text: "Reset and run")
    end
  end

  defp assert_nothing_ran(stand_in) do
    assert File.read!(Path.join(stand_in.folder, "data")) == "old"
  end
end
