defmodule MonkeyPilotWeb.TestPlanLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.TargetApps

  @editor "Test plan, in Markdown"

  setup ~M{conn, tmp_dir} do
    FakeAiTool.use_with(readiness: :ready)

    {:ok, target_app} =
      TargetApps.create_target_app(%{
        name: "Flick",
        folder: GitRepo.create!(Path.join(tmp_dir, "flick")),
        url: "http://localhost:4010",
        expected_branch: "main"
      })

    session =
      conn
      |> visit(~p"/target-apps/#{target_app}/test-plans/new")
      |> click_button("Write plan")
      |> assert_has("h1", text: "Test plan")

    {:ok, session: session, target_app: target_app}
  end

  describe "editing" do
    test "Save keeps the edit and names the test plan after its heading", ~M{conn, session} do
      session
      |> assert_has("[role=status]", text: "No unsaved changes")
      |> assert_has("button[disabled]", text: "Save")
      |> assert_has("button[disabled]", text: "Cancel")
      |> fill_in(@editor, with: "# Vote on a ballot\n\nA voter ranks the answers.")
      |> assert_has("[role=status]", text: "Unsaved changes")
      |> refute_has("nav a", text: "Vote on a ballot")
      |> click_button("Save")
      |> assert_has("[role=status]", text: "No unsaved changes")
      |> assert_has("title", text: "Vote on a ballot")
      |> assert_has("nav a[aria-current=page]", text: "Vote on a ballot")

      conn
      |> visit(~p"/")
      |> click_link("nav a", "Vote on a ballot")
      |> assert_has("textarea", text: "A voter ranks the answers.")
    end

    test "Cancel goes back to the last saved version", ~M{session} do
      session
      |> fill_in(@editor, with: "# Vote on a ballot")
      |> click_button("Cancel")
      |> assert_has("[role=status]", text: "No unsaved changes")
      |> assert_has("textarea", text: "# Untitled test plan")
    end
  end

  describe "leaving an unsaved edit" do
    setup ~M{session} do
      session =
        session
        |> fill_in(@editor, with: "# Vote on a ballot")
        |> assert_has("[role=status]", text: "Unsaved changes")

      {:ok, session: session}
    end

    test "asks for every entry in the sidebar and the plan column", ~M{session} do
      for entry <- [
            "Flick",
            "Untitled test plan",
            "New test plan",
            "Add target app",
            "Settings",
            "Test plan"
          ] do
        session
        |> click_link("nav a", entry)
        |> assert_has("[role=dialog] h2", text: "Save your edit to this test plan?")
        |> click_button("Keep editing")
        |> refute_has("[role=dialog]")
        |> assert_has("textarea", text: "# Vote on a ballot")
      end
    end

    test "Save keeps the edit, then opens the other screen", ~M{session} do
      session
      |> click_link("nav a", "Settings")
      |> click_button("[role=dialog] button", "Save")
      |> assert_has("h1", text: "Settings")
      |> click_link("nav a", "Vote on a ballot")
      |> assert_has("textarea", text: "# Vote on a ballot")
    end

    test "Discard drops the edit, then opens the other screen", ~M{session} do
      session
      |> click_link("nav a", "Settings")
      |> click_button("Discard")
      |> assert_has("h1", text: "Settings")
      |> click_link("nav a", "Untitled test plan")
      |> assert_has("textarea", text: "# Untitled test plan")
    end

    test "does not ask once the edit is saved", ~M{session} do
      session
      |> click_button("Save")
      |> click_link("nav a", "Settings")
      |> assert_has("h1", text: "Settings")
    end
  end

  describe "Delete test plan" do
    test "asks first, and Cancel changes nothing", ~M{session} do
      session
      |> click_button("Delete test plan")
      |> assert_has("[role=alertdialog] h2", text: "Delete this test plan?")
      |> assert_has("[role=alertdialog] p", text: "You can't undo it.")
      |> click_button("[role=alertdialog] button", "Cancel")
      |> refute_has("[role=alertdialog]")
      |> assert_has("nav a[aria-current=page]", text: "Untitled test plan")
    end

    test "removes it, even with an unsaved edit", ~M{session} do
      session
      |> fill_in(@editor, with: "# Vote on a ballot")
      |> click_button("Delete test plan")
      |> click_button("[role=alertdialog] button", "Delete test plan")
      |> assert_has("h1", text: "Flick")
      |> assert_has("nav a", text: "New test plan")
      |> refute_has("nav a", text: "Untitled test plan")
    end
  end

  describe "removed in another window" do
    test "a test plan makes way for its target app", ~M{conn, session} do
      delete_in_another_window(conn)

      session
      |> assert_has("h1", text: "Flick")
      |> assert_has("[role=alert]", text: "The test plan was deleted.")
      |> refute_has("nav a", text: "Untitled test plan")
    end

    test "a target app takes its test plans with it", ~M{conn, session, target_app} do
      path = PhoenixTest.Driver.current_path(session)
      remove_in_another_window(conn, target_app)

      session
      |> assert_has("h1", text: "Find the bugs before your users do")
      |> assert_has("[role=alert]", text: "Flick was removed from MonkeyPilot.")

      assert_raise Ecto.NoResultsError, fn -> visit(conn, path) end
    end

    test "a test plan with an unsaved edit stays, so that the user can copy it",
         ~M{conn, session} do
      session = fill_in(session, @editor, with: "# Vote on a ballot")
      delete_in_another_window(conn)

      session
      |> assert_has("h2", text: "This test plan was deleted in another window")
      |> assert_has("textarea", text: "# Vote on a ballot")
      |> assert_has("button[disabled]", text: "Save")
      |> assert_has("button[disabled]", text: "Cancel")
      |> assert_has("button[disabled]", text: "Delete test plan")
      |> refute_has("nav a[aria-current=page]")
      |> click_link("nav a", "Flick")
      |> assert_has("[role=dialog] h2", text: "Leave without your edit?")
      |> refute_has("[role=dialog] button", text: "Save")
      |> click_button("Keep editing")
      |> assert_has("textarea", text: "# Vote on a ballot")
      |> click_link("nav a", "Flick")
      |> click_button("Discard")
      |> assert_has("h1", text: "Flick")
    end

    test "a target app with an unsaved edit in a test plan leaves that edit too",
         ~M{conn, session, target_app} do
      session =
        session
        |> fill_in(@editor, with: "# Vote on a ballot")
        |> click_link("nav a", "Flick")
        |> assert_has("[role=dialog]")

      remove_in_another_window(conn, target_app)

      session
      |> assert_has("h2", text: "Flick was removed in another window")
      |> refute_has("[role=dialog]")
      |> assert_has("textarea", text: "# Vote on a ballot")
    end
  end

  test "shows the new name of its target app", ~M{conn, session, target_app} do
    conn |> visit(~p"/target-apps/#{target_app}") |> fill_in("Name", with: "Ballots")

    assert_has(session, "p", text: "follows these steps in Ballots")
  end

  defp delete_in_another_window(conn) do
    conn
    |> visit(~p"/")
    |> click_link("nav a", "Untitled test plan")
    |> click_button("Delete test plan")
    |> click_button("[role=alertdialog] button", "Delete test plan")
    |> assert_has("h1", text: "Flick")
  end

  defp remove_in_another_window(conn, target_app) do
    conn
    |> visit(~p"/target-apps/#{target_app}")
    |> click_button("Remove target app")
    |> click_button("[role=alertdialog] button", "Remove target app")
    |> assert_has("h1", text: "Find the bugs before your users do")
  end
end
