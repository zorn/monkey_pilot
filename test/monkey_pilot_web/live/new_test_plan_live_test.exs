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

  test "without an AI tool, it links to the setup and still lets the user write", ~M{conn} do
    FakeAiTool.use_with(readiness: :not_installed)

    conn
    |> visit(~p"/")
    |> click_link("nav a", "New test plan")
    |> assert_has("h2", text: "Set up your AI tool, and it can suggest and draft test plans.")
    |> assert_has("button:not([disabled])", text: "Write plan")
    |> click_link("Set up AI tool")
    |> assert_has("h1", text: "Set up your AI tool")
  end

  test "with an AI tool, it asks for no setup", ~M{conn, target_app} do
    conn
    |> visit(~p"/target-apps/#{target_app}/test-plans/new")
    |> unwrap(&Phoenix.LiveViewTest.render_async(&1, 5_000))
    |> refute_has("a", text: "Set up AI tool")
  end

  test "closes when its target app is removed in another window", ~M{conn, target_app} do
    session = visit(conn, ~p"/target-apps/#{target_app}/test-plans/new")
    TargetApps.remove_target_app(target_app)

    session
    |> assert_has("h1", text: "Find the bugs before your users do")
    |> assert_has("[role=alert]", text: "Flick was removed from MonkeyPilot.")
  end
end
