defmodule MonkeyPilotWeb.HomeLiveTest do
  use MonkeyPilotWeb.ConnCase, async: true

  import PhoenixTest

  test "the app opens to its own frame", %{conn: conn} do
    conn
    |> visit(~p"/")
    |> assert_has("title", text: "MonkeyPilot", exact: true)
    |> assert_has("main h1", text: "Find the bugs before your users do")
    |> assert_has("main p",
      text: "MonkeyPilot walks your app before each release and reports what broke."
    )
  end

  test "the sidebar is empty except for its own entries, in order", %{conn: conn} do
    conn
    |> visit(~p"/")
    |> assert_has("nav[aria-label=Sidebar] a", count: 2)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Add target app", at: 1)
    |> assert_has("nav[aria-label=Sidebar] a", text: "Settings", at: 2)
  end

  test "an entry without a screen is marked as unavailable and leads nowhere", %{conn: conn} do
    conn
    |> visit(~p"/")
    |> assert_has("nav a[aria-disabled=true]:not([href])", text: "Add target app")
    |> assert_has("nav a[aria-disabled=true]:not([href])", text: "Settings")
  end
end
