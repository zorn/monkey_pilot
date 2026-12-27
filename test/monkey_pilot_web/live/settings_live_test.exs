defmodule MonkeyPilotWeb.SettingsLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool

  test "Settings shows the AI tool and leads to its screen and back", ~M{conn} do
    FakeAiTool.use_with(readiness: :ready)

    conn
    |> visit(~p"/")
    |> click_link("nav a", "Settings")
    |> assert_has("h1", text: "Settings")
    |> assert_has("title", text: "Settings")
    |> assert_has("nav a[aria-current=page]", text: "Settings")
    |> assert_has("main", text: "Installed on this computer and signed in.")
    |> click_link("Change AI tool")
    |> assert_path(~p"/settings/ai-tool")
    |> assert_has("nav a[aria-current=page]", text: "Settings")
    |> click_link("main a", "Settings")
    |> assert_path(~p"/settings")
  end

  test "Settings says when the AI tool still needs to be set up", ~M{conn} do
    FakeAiTool.use_with(readiness: :not_signed_in)

    conn
    |> visit(~p"/settings")
    |> assert_has("main", text: "Installed on this computer, but not signed in.")
    |> click_link("Set up AI tool")
    |> assert_path(~p"/settings/ai-tool")
  end
end
