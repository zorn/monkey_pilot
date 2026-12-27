defmodule MonkeyPilotWeb.HomeLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.TargetApp

  test "the app opens to its own frame", ~M{conn} do
    conn
    |> visit(~p"/")
    |> assert_has("title", text: "MonkeyPilot", exact: true)
    |> assert_has("main h1", text: "Find the bugs before your users do")
    |> assert_has("main p",
      text: "MonkeyPilot walks your app before each release and reports what broke."
    )
  end

  test "the sidebar of a new data folder has only its own entries, in order", ~M{conn} do
    conn
    |> visit(~p"/")
    |> assert_has("nav[aria-label=Sidebar] a", count: 2)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Add target app", at: 1)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Settings", at: 2)
  end

  test "the sidebar lists the target apps in the data folder by name", ~M{conn} do
    # No screen adds a target app yet.
    for name <- ["flick", "Bananas"], do: Repo.insert!(%TargetApp{name: name})

    conn
    |> visit(~p"/")
    |> assert_has("nav[aria-label=Sidebar] a", count: 4)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Bananas", at: 1)
    |> assert_has("nav[aria-label=Sidebar] a", text: "flick", at: 2)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Add target app", at: 3)
  end

  test "an entry without a screen is marked as unavailable and leads nowhere", ~M{conn} do
    conn
    |> visit(~p"/")
    |> assert_has("nav a[aria-disabled=true]:not([href])", text: "Add target app")
    |> assert_has("nav a[aria-disabled=true]:not([href])", text: "Settings")
  end
end
