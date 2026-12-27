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
end
