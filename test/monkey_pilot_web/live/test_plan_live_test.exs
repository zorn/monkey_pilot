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

  test "a target app that is gone takes its test plans with it",
       ~M{conn, session, target_app} do
    session |> click_link("nav a", "Flick") |> assert_has("h1", text: "Flick")
    path = ~p"/test-plans/1"
    conn |> visit(path) |> assert_has("h1", text: "Test plan")

    # No screen removes a target app yet.
    MonkeyPilot.Repo.delete!(target_app)

    assert_raise Ecto.NoResultsError, fn -> visit(conn, path) end
  end
end
