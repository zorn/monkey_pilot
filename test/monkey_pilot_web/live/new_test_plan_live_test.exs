defmodule MonkeyPilotWeb.NewTestPlanLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.TargetApps

  setup ~M{tmp_dir} do
    FakeAiTool.use_with(readiness: :ready)

    {:ok, target_app} =
      TargetApps.create_target_app(%{
        name: "Flick",
        folder: GitRepo.create!(Path.join(tmp_dir, "flick")),
        url: "http://localhost:4010",
        expected_branch: "main"
      })

    {:ok, target_app: target_app}
  end

  test "Write your own starts a test plan from an outline", ~M{conn} do
    conn
    |> visit(~p"/")
    |> click_link("nav a", "New test plan")
    |> assert_has("h1", text: "New test plan")
    |> assert_has("nav a[aria-current=page]", text: "New test plan")
    |> click_button("Write plan")
    |> assert_has("h1", text: "Test plan")
    |> assert_has("textarea", text: "# Untitled test plan")
    |> assert_has("textarea", text: "## Before you start")
    |> assert_has("textarea", text: "## 1. ")
    |> assert_has("textarea", text: "- **Expect:**")
    |> assert_has("nav a[aria-current=page]", text: "Untitled test plan")
    |> assert_has("nav a[aria-current=page]", text: "Never run")
  end
end
