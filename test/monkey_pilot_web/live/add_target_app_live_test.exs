defmodule MonkeyPilotWeb.AddTargetAppLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.TargetApps

  setup ~M{tmp_dir} do
    # The screen that opens after a target app is created asks for it.
    FakeAiTool.use_with(readiness: :ready)
    {:ok, repo: GitRepo.create!(Path.join(tmp_dir, "flick"))}
  end

  defp choose_folder(session, folder, button \\ "Choose folder") do
    session
    |> click_button(button)
    |> fill_in("Folder", with: folder)
    |> click_button("Use this folder")
  end

  defp add_target_app(conn, folder, url \\ "http://localhost:4010") do
    conn
    |> visit(~p"/target-apps/new")
    |> choose_folder(folder)
    |> assert_has("b", text: Path.basename(folder))
    |> fill_in("URL", with: url)
    |> click_button("Create target app")
  end

  describe "creating a target app" do
    test "goes on to its first test plan", ~M{conn, repo} do
      conn
      |> add_target_app(repo)
      |> assert_has("h1", text: "New test plan")
      |> assert_has("nav a[aria-current=page]", text: "New test plan")
    end

    test "lists it in the sidebar, even after a restart", ~M{conn, repo, data_folder} do
      conn
      |> add_target_app(repo)
      |> click_link("nav a", "flick")
      |> assert_has("h1", text: "flick")
      |> assert_has("nav a[aria-current=page]", text: "flick")

      :ok = stop_supervised!(DataFolder)
      start_supervised!({DataFolder, data_folder})

      conn
      |> visit(~p"/")
      |> click_link("flick")
      |> assert_has("h1", text: "flick")
    end

    test "works without its commands, and says that it can't run yet", ~M{conn, repo} do
      conn
      |> add_target_app(repo)
      |> click_link("nav a", "flick")
      |> assert_has("h2", text: "MonkeyPilot can't run this target app yet")
      |> assert_has("p", text: "Still missing: shell, start command, reset command.")
    end

    test "names only the settings that are missing", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> fill_in("URL", with: "http://localhost:4010")
      |> fill_in("Shell", with: "fish")
      |> fill_in("Start command", with: "PORT=4010 mix phx.server")
      |> click_button("Create target app")
      |> click_link("nav a", "flick")
      |> assert_has("p", text: "Still missing: reset command.")
    end

    test "with its commands says nothing is missing", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> fill_in("Name", with: "Flick Ballots")
      |> fill_in("URL", with: "http://localhost:4010")
      |> fill_in("Shell", with: "fish")
      |> fill_in("Start command", with: "PORT=4010 mix phx.server")
      |> fill_in("Reset command", with: "mix ecto.reset")
      |> fill_in("Starting state", with: "Sample ballots.")
      |> click_button("Create target app")
      |> click_link("nav a", "Flick Ballots")
      |> assert_has("h1", text: "Flick Ballots")
      |> refute_has("h2", text: "MonkeyPilot can't run this target app yet")
    end

    test "refuses a URL that is not on this computer", ~M{conn, repo} do
      conn
      |> add_target_app(repo, "https://example.com")
      |> assert_has("h1", text: "Add target app")
      |> assert_has(".joystick-mistake",
        text: "Use an address on this computer, such as http://localhost:4000."
      )
      |> fill_in("URL", with: "http://localhost:4010")
      |> refute_has(".joystick-mistake")
      |> click_button("Create target app")
      |> assert_has("nav a", text: "flick")
    end

    test "needs a name, a URL, and a branch", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> refute_has(".joystick-mistake")
      |> fill_in("Name", with: " ")
      |> fill_in("Expected branch", with: "")
      |> click_button("Create target app")
      |> assert_has(".joystick-mistake", count: 3)
    end

    test "works for several, and every open screen lists them all", ~M{conn, repo, tmp_dir} do
      home = visit(conn, ~p"/")
      bananas = GitRepo.create!(Path.join(tmp_dir, "Bananas"))

      add_target_app(conn, repo)
      add_target_app(conn, bananas, "http://localhost:4020")

      home
      |> assert_has("nav a", text: "Bananas", at: 1)
      |> assert_has("nav a", text: "flick", at: 3)
      |> assert_has("nav a", text: "Add target app", at: 5)
    end
  end

  describe "in two windows" do
    @changed "This form changed in another window"

    setup ~M{conn, repo, tmp_dir} do
      window = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      other = conn |> visit(~p"/target-apps/new") |> assert_has("b", text: "flick")
      {:ok, window: window, other: other, bananas: GitRepo.create!(Path.join(tmp_dir, "bananas"))}
    end

    test "a folder picked in one shows in the other, which says why",
         ~M{window, other, bananas} do
      window = choose_folder(window, bananas, "Choose another folder")

      other
      |> assert_has("[role=alert] h2", text: @changed)
      |> assert_has("b", text: "bananas")
      |> assert_has("input", label: "Name", value: "bananas")
      |> fill_in("URL", with: "http://localhost:4010")
      |> refute_has("h2", text: @changed)

      refute_has(window, "h2", text: @changed)
    end

    test "Create never uses a folder that the browser did not show yet",
         ~M{conn, window, other, repo, bananas} do
      _other = choose_folder(other, bananas, "Choose another folder")

      window
      |> assert_has("b", text: "bananas")
      |> unwrap(fn view ->
        view
        |> Phoenix.LiveViewTest.element("#target-app-form")
        |> Phoenix.LiveViewTest.render_submit(%{
          "target_app" => %{"folder" => repo, "url" => "http://localhost:4010"}
        })
      end)
      |> assert_has("h1", text: "Add target app")
      |> assert_has("[role=alert] h2", text: @changed)
      |> assert_has("b", text: "bananas")

      assert TargetApps.list_target_apps() == []
      conn |> visit(~p"/") |> refute_has("nav a", text: "flick")
    end

    test "a target app created in one empties the other, which says why", ~M{window, other} do
      window
      |> fill_in("URL", with: "http://localhost:4010")
      |> click_button("Create target app")
      |> assert_has("h1", text: "New test plan")

      other
      |> assert_has("[role=alert] h2", text: @changed)
      |> assert_has("b", text: "No folder picked")
      |> assert_has("button[disabled]", text: "Create target app")
    end

    test "a folder picked in one keeps the name typed in the other",
         ~M{window, other, bananas} do
      _other = fill_in(other, "Name", with: "Ballots")

      window
      |> choose_folder(bananas, "Choose another folder")
      |> assert_has("b", text: "bananas")
      |> assert_has("input", label: "Name", value: "Ballots")
    end
  end

  describe "a half-filled form" do
    test "is kept when the user leaves it and comes back", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> fill_in("Name", with: "Ballots")
      |> fill_in("URL", with: "http://loc")
      |> fill_in("Starting state", with: "Empty")

      conn
      |> visit(~p"/")
      |> click_link("Add target app")
      |> assert_has("b", text: "flick")
      |> assert_has("input", label: "Name", value: "Ballots")
      |> assert_has("input", label: "URL", value: "http://loc")
      |> assert_has("input", label: "Expected branch", value: "main")
      |> assert_has("input", label: "Starting state", value: "Empty")
      |> assert_has("button:not([disabled])", text: "Create target app")
    end

    test "is empty again once the target app is created", ~M{conn, repo} do
      conn |> add_target_app(repo) |> assert_has("nav a", text: "flick")

      conn
      |> visit(~p"/target-apps/new")
      |> assert_has("b", text: "No folder picked")
      |> refute_has("input", label: "Name", value: "flick")
    end
  end
end
