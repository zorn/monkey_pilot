defmodule MonkeyPilotWeb.TargetAppLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans

  @not_local "Use an address on this computer, such as http://localhost:4000."
  @missing "There is no folder at this path."

  setup ~M{conn, tmp_dir} do
    repo = GitRepo.create!(Path.join(tmp_dir, "flick"))

    target_app = create_target_app(repo)
    session = visit(conn, ~p"/target-apps/#{target_app}")

    {:ok, repo: repo, target_app: target_app, session: session}
  end

  defp create_target_app(folder) do
    {:ok, target_app} =
      TargetApps.create_target_app(%{
        name: Path.basename(folder),
        folder: folder,
        url: "http://localhost:4010",
        expected_branch: "main"
      })

    target_app
  end

  defp choose_folder(session, folder) do
    session
    |> click_button("Choose another folder")
    |> fill_in("Folder", with: folder)
    |> click_button("Use this folder")
  end

  # Opens the target app in a window of its own.
  defp open(conn, name \\ "flick"), do: conn |> visit(~p"/") |> click_link(name)

  describe "changing a setting" do
    test "saves it at once", ~M{conn, session} do
      session
      |> assert_has("p", text: "Changes are saved as you make them.")
      |> fill_in("Name", with: "Flick Ballots")
      |> fill_in("URL", with: "http://localhost:4020")
      |> fill_in("Expected branch", with: "stable")
      |> fill_in("Shell", with: "fish")
      |> fill_in("Start command", with: "PORT=4020 mix phx.server")
      |> fill_in("Reset command", with: "mix ecto.reset")
      |> fill_in("Starting state", with: "Sample ballots.")

      conn
      |> open("Flick Ballots")
      |> assert_has("h1", text: "Flick Ballots")
      |> assert_has("input", label: "Name", value: "Flick Ballots")
      |> assert_has("input", label: "URL", value: "http://localhost:4020")
      |> assert_has("input", label: "Expected branch", value: "stable")
      |> assert_has("input", label: "Shell", value: "fish")
      |> assert_has("input", label: "Start command", value: "PORT=4020 mix phx.server")
      |> assert_has("input", label: "Reset command", value: "mix ecto.reset")
      |> assert_has("input", label: "Starting state", value: "Sample ballots.")
    end

    test "explains an invalid value, and saves the other settings anyway", ~M{conn, session} do
      session
      |> fill_in("URL", with: "https://example.com")
      |> assert_has(".joystick-mistake", text: @not_local)
      |> fill_in("Shell", with: "fish")
      |> assert_has("input", label: "URL", value: "https://example.com")
      |> assert_has(".joystick-mistake", text: @not_local)

      conn
      |> open()
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> assert_has("input", label: "Shell", value: "fish")
      |> refute_has(".joystick-mistake")

      session
      |> fill_in("URL", with: "http://localhost:4020")
      |> refute_has(".joystick-mistake")

      conn |> open() |> assert_has("input", label: "URL", value: "http://localhost:4020")
    end

    test "shows in another window, which keeps its own mistake", ~M{conn, session} do
      other = conn |> open() |> fill_in("URL", with: "https://example.com")

      session |> fill_in("Name", with: "Ballots") |> fill_in("Shell", with: "fish")

      other
      |> assert_has("h1", text: "Ballots")
      |> assert_has("input", label: "Name", value: "Ballots")
      |> assert_has("p", text: "Still missing: start command, reset command.")
      |> assert_has("input", label: "URL", value: "https://example.com")
      |> assert_has(".joystick-mistake", text: @not_local)
    end
  end

  describe "the folder" do
    test "can be another one, and the other settings stay",
         ~M{conn, repo, session, tmp_dir} do
      other = open(conn)
      moved = Path.join(tmp_dir, "ballots")
      File.rename!(repo, moved)

      session |> choose_folder(moved) |> assert_has("b", text: "ballots")

      assert_has(other, "b", text: "ballots")

      conn
      |> open()
      |> assert_has("b", text: "ballots")
      |> assert_has("input", label: "Name", value: "flick")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
    end

    test "is refused with a reason outside a Git repo, and not saved", ~M{conn, session} do
      session
      |> choose_folder(GitRepo.outside_any_repo!())
      |> assert_has(".joystick-mistake", text: "This folder is not in a Git repo.")

      conn |> open() |> assert_has("b", text: "flick")
    end

    test "that is missing is said so, until the user chooses where it is now",
         ~M{conn, repo, tmp_dir} do
      moved = Path.join(tmp_dir, "ballots")
      File.rename!(repo, moved)
      other = conn |> open() |> assert_has(".joystick-mistake", text: @missing)

      conn
      |> open()
      |> assert_has(".joystick-mistake", text: @missing)
      |> click_button("Choose another folder")
      |> click_button("Cancel")
      |> assert_has(".joystick-mistake", text: @missing)
      |> choose_folder(moved)
      |> assert_has("b", text: "ballots")
      |> refute_has(".joystick-mistake")

      refute_has(other, ".joystick-mistake")
    end

    test "that was missing is fine once it is back and chosen again", ~M{conn, repo} do
      File.rename!(repo, repo <> "-moved")
      session = conn |> open() |> assert_has(".joystick-mistake", text: @missing)
      File.rename!(repo <> "-moved", repo)

      session |> choose_folder(repo) |> refute_has(".joystick-mistake")
    end
  end

  describe "removing the target app" do
    test "asks first, and cancelling changes nothing", ~M{conn, session} do
      session
      |> click_button("Remove target app")
      |> assert_has("[role=alertdialog] h2", text: "Remove flick from MonkeyPilot?")
      |> assert_has("[role=alertdialog] p",
        text: "You can't undo it. Your repo is not touched."
      )
      |> click_button("Cancel")
      |> refute_has("[role=alertdialog]")

      conn |> open() |> assert_has("h1", text: "flick")
    end

    test "counts the test plans that go with it, and keeps the count current",
         ~M{session, target_app} do
      session
      |> click_button("Remove target app")
      |> assert_has("[role=alertdialog] p", count: 1)

      test_plan = TestPlans.create_from_outline(target_app)
      assert_has(session, "[role=alertdialog] p", text: "This deletes its 1 test plan.")

      TestPlans.create_from_outline(target_app)
      assert_has(session, "[role=alertdialog] p", text: "This deletes its 2 test plans.")

      TestPlans.delete_test_plan(test_plan)
      assert_has(session, "[role=alertdialog] p", text: "This deletes its 1 test plan.")
    end

    test "deletes its test plans", ~M{conn, session, target_app} do
      TestPlans.create_from_outline(target_app)
      session |> assert_has("nav a", text: "Untitled test plan") |> remove()

      conn |> visit(~p"/") |> refute_has("nav a", text: "Untitled test plan")
    end

    test "takes it out of the sidebar, and leaves the repo alone", ~M{conn, repo, session} do
      File.write!(Path.join(repo, "notes.txt"), "Mine")
      head = GitRepo.git!(repo, ["rev-parse", "HEAD"])

      session
      |> remove()
      |> assert_has("[role=alert]", text: "flick was removed from MonkeyPilot.")
      |> refute_has("nav a", text: "flick")

      conn |> visit(~p"/") |> refute_has("nav a", text: "flick")
      assert File.read!(Path.join(repo, "notes.txt")) == "Mine"
      assert GitRepo.git!(repo, ["rev-parse", "HEAD"]) == head
      assert GitRepo.git!(repo, ["status", "--porcelain"]) == "?? notes.txt\n"
    end

    test "leaves the other target apps alone, also in their windows",
         ~M{conn, session, tmp_dir} do
      bananas = create_target_app(GitRepo.create!(Path.join(tmp_dir, "bananas")))
      other = visit(conn, ~p"/target-apps/#{bananas}")

      remove(session)

      other
      |> refute_has("nav a", text: "flick")
      |> assert_has("h1", text: "bananas")
    end

    test "says so in another window that shows it", ~M{conn, session} do
      other = open(conn)
      remove(session)

      other
      |> assert_has("[role=alert]", text: "flick was removed from MonkeyPilot.")
      |> assert_has("h1", text: "Find the bugs before your users do")
    end
  end

  defp remove(session) do
    session
    |> click_button("Remove target app")
    |> within("[role=alertdialog]", &click_button(&1, "Remove target app"))
  end
end
