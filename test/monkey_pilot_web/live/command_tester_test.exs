defmodule MonkeyPilotWeb.CommandTesterTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps

  # Real commands run, and the computer can be busy.
  @wait [timeout: 15_000]

  setup ~M{tmp_dir} do
    FakeAiTool.use_with(readiness: :not_installed)
    {:ok, stand_in: StandInApp.create!(Path.join(tmp_dir, "bananas"))}
  end

  defp fill_in_form(conn, stand_in, changes \\ %{}) do
    attrs = Map.merge(stand_in.attrs, changes)

    conn
    |> visit(~p"/target-apps/new")
    |> click_button("Choose folder")
    |> fill_in("Folder", with: attrs["folder"])
    |> click_button("Use this folder")
    |> assert_has("b", text: "bananas")
    |> fill_in("URL", with: attrs["url"])
    |> fill_in("Shell", with: attrs["shell"])
    |> fill_in("Start command", with: attrs["start_command"])
    |> fill_in("Reset command", with: attrs["reset_command"])
  end

  defp data(stand_in), do: File.read!(Path.join(stand_in.folder, "data"))

  test "asks before it erases the app's local data", ~M{conn, stand_in} do
    conn
    |> fill_in_form(stand_in)
    |> click_button("Test commands")
    |> assert_has("[role=alertdialog] h2", text: "This erases the local data of bananas")
    |> assert_has("[role=alertdialog] code", text: "./reset")
    |> click_button("Cancel")
    |> refute_has("[role=alertdialog]")
    |> refute_has("li")

    assert data(stand_in) == "old"
  end

  test "shows that both commands work, and stops the app again", ~M{conn, stand_in} do
    conn
    |> fill_in_form(stand_in)
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> refute_has("[role=alertdialog]")
    |> assert_has("h2", [text: "The commands work"] ++ @wait)
    |> assert_has("li", text: "Stop bananas Done")
    |> assert_has("li", text: "Reset its local data Done")
    |> assert_has("li", text: "Start bananas Done")

    assert data(stand_in) == "fresh"
    assert StandInApp.running(stand_in.folder) == []
  end

  test "works for a target app that exists", ~M{conn, stand_in} do
    {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)

    conn
    |> visit(~p"/target-apps/#{target_app}")
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "The commands work"] ++ @wait)
  end

  describe "when the settings change while it asks" do
    @changed "The settings changed, so nothing ran"

    test "closes the question, says why, and asks about the new ones next",
         ~M{conn, stand_in, tmp_dir} do
      session = conn |> fill_in_form(stand_in) |> click_button("Test commands")

      conn
      |> visit(~p"/target-apps/new")
      |> click_button("Choose another folder")
      |> fill_in("Folder", with: GitRepo.create!(Path.join(tmp_dir, "ballots")))
      |> click_button("Use this folder")

      session
      |> assert_question_closed()
      |> click_button("Test commands")
      |> refute_has("h2", text: @changed)
      |> assert_has("[role=alertdialog] h2", text: "This erases the local data of ballots")

      assert data(stand_in) == "old"
    end

    test "closes the question when the target app was created in another window",
         ~M{conn, stand_in} do
      session = conn |> fill_in_form(stand_in) |> click_button("Test commands")

      conn
      |> visit(~p"/target-apps/new")
      |> click_button("Create target app")
      |> assert_has("h1", text: "New test plan")

      session
      |> assert_question_closed()
      |> assert_has("b", text: "No folder picked")

      assert data(stand_in) == "old"
    end

    test "closes the question of a target app that exists too", ~M{conn, stand_in} do
      {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
      session = conn |> visit(~p"/target-apps/#{target_app}") |> click_button("Test commands")

      conn
      |> visit(~p"/target-apps/#{target_app}")
      |> fill_in("Reset command", with: "echo Other > data")

      assert_question_closed(session)
      assert data(stand_in) == "old"
    end

    test "keeps the question when only another setting changes", ~M{conn, stand_in} do
      {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
      session = conn |> visit(~p"/target-apps/#{target_app}") |> click_button("Test commands")

      conn
      |> visit(~p"/target-apps/#{target_app}")
      |> fill_in("Starting state", with: "Two ballots.")

      session
      |> assert_has("input", label: "Starting state", value: "Two ballots.")
      |> click_button("Reset and test")
      |> assert_has("h2", [text: "The commands work"] ++ @wait)
    end

    # A click on "Reset and test" can still arrive after the question closed.
    defp assert_question_closed(session) do
      session
      |> assert_has("h2", text: @changed)
      |> refute_has("[role=alertdialog]")
      |> unwrap(fn view ->
        view
        |> Phoenix.LiveViewTest.with_target("#command-tester")
        |> Phoenix.LiveViewTest.render_click("test", %{})
      end)
      |> refute_has("li")
    end
  end

  test "needs a folder, a local URL, a shell, and both commands", ~M{conn, stand_in} do
    conn |> visit(~p"/target-apps/new") |> assert_has("button[disabled]", text: "Test commands")

    session =
      conn
      |> fill_in_form(stand_in)
      |> assert_has("button:not([disabled])", text: "Test commands")

    for {label, value} <- [
          {"URL", "https://example.com"},
          {"Shell", ""},
          {"Start command", " "},
          {"Reset command", ""}
        ] do
      session
      |> fill_in(label, with: value)
      |> assert_has("button[disabled]", text: "Test commands")
      |> fill_in(label, with: stand_in.attrs[field(label)])
      |> assert_has("button:not([disabled])", text: "Test commands")
    end
  end

  defp field(label), do: label |> String.downcase() |> String.replace(" ", "_")

  test "shows what a failed reset said", ~M{conn, stand_in} do
    conn
    |> fill_in_form(stand_in, %{"reset_command" => "echo No database; exit 3"})
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "The reset command didn't work"] ++ @wait)
    |> assert_has("p", text: "It ended with exit status 3.")
    |> assert_has("li", text: "Reset its local data Failed")
    |> assert_has("li", text: "Start bananas Not reached")
    |> assert_has("pre", text: "$ echo No database; exit 3 No database")
  end

  test "shows what a failed start said", ~M{conn, stand_in} do
    conn
    |> fill_in_form(stand_in, %{"start_command" => "echo No config; exit 1"})
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "The start command didn't work"] ++ @wait)
    |> assert_has("li", text: "Start bananas Failed")
    |> assert_has("pre", text: "No config")
  end

  test "gives up on an app that does not answer", ~M{conn, stand_in} do
    ProcessConfig.put(:start_limit_ms, 1_000)

    conn
    |> fill_in_form(stand_in, %{"start_command" => "SILENT=1 ./serve"})
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "bananas didn't answer"] ++ @wait)
    |> assert_has("p", text: "The start command ran for 1 second")
    |> assert_has("pre", text: "Serving")
  end

  test "runs nothing when something already answers at the URL", ~M{conn, stand_in} do
    :ok = StandInApp.start_by_hand!(stand_in)

    conn
    |> fill_in_form(stand_in)
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has(
      "h2",
      [text: "Something is already running at localhost:#{stand_in.port}"] ++ @wait
    )
    |> refute_has("li", text: "Reset its local data")

    assert data(stand_in) == "old"
    assert length(StandInApp.running(stand_in.folder)) == 2
  end

  test "stops when the user asks", ~M{conn, stand_in} do
    session =
      conn
      |> fill_in_form(stand_in, %{"start_command" => "SILENT=1 ./serve"})
      |> click_button("Test commands")
      |> click_button("Reset and test")
      |> assert_has("li", [text: "Start bananas Now"] ++ @wait)

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

    session
    |> assert_has("button[disabled]", text: "Test commands")
    |> click_button("Stop")
    |> assert_has("h2", [text: "You stopped the test"] ++ @wait)
    |> assert_has("li", text: "Start bananas Stopped")

    assert StandInApp.running(stand_in.folder) == []
  end

  @tag :capture_log
  test "says so when the process that runs the commands crashes",
       ~M{conn, stand_in, lifecycle, data_folder} do
    session =
      conn
      |> fill_in_form(stand_in, %{"start_command" => "SILENT=1 ./serve"})
      |> click_button("Test commands")
      |> click_button("Reset and test")

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)
    Process.exit(lifecycle, :kill)

    session =
      session
      |> assert_has("h2", [text: "The test broke off"] ++ @wait)
      |> refute_has("button", text: "Stop")
      |> assert_has("button:not([disabled])", text: "Test commands")

    # As the app's supervisor does. It stops what the crash left running.
    start_supervised!({TargetApps, [data_folder]}, id: :relaunched)
    StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)

    session
    |> fill_in("Start command", with: stand_in.attrs["start_command"])
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "The commands work"] ++ @wait)
    |> refute_has("h2", text: "The test broke off")
  end

  test "a finished test shows its result, even when that process crashes later",
       ~M{conn, stand_in, lifecycle} do
    session =
      conn
      |> fill_in_form(stand_in)
      |> click_button("Test commands")
      |> click_button("Reset and test")
      |> assert_has("h2", [text: "The commands work"] ++ @wait)

    monitor = Process.monitor(lifecycle)
    Process.exit(lifecycle, :kill)
    assert_receive {:DOWN, ^monitor, :process, _pid, :killed}, 1_000

    session
    |> assert_has("h2", text: "The commands work")
    |> refute_has("h2", text: "The test broke off")
  end

  test "stops when the user leaves the screen", ~M{conn, stand_in} do
    attrs = %{stand_in.attrs | "start_command" => "SILENT=1 ./serve"}
    {:ok, target_app} = TargetApps.create_target_app(attrs)

    session =
      conn
      |> visit(~p"/target-apps/#{target_app}")
      |> click_button("Test commands")
      |> click_button("Reset and test")

    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)
    click_link(session, "Add target app")
    StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
  end

  test "says so when MonkeyPilot already starts a target app", ~M{conn, stand_in} do
    {:ok, preparation} =
      TargetApps.prepare(struct!(TargetApps.TargetApp, slow_to_reset(stand_in)))

    session =
      conn
      |> fill_in_form(stand_in)
      |> click_button("Test commands")
      |> click_button("Reset and test")
      |> assert_has("h2", text: "MonkeyPilot is already starting a target app")

    :ok = TargetApps.stop_preparing(preparation)

    session
    |> click_button("Test commands")
    |> click_button("Reset and test")
    |> assert_has("h2", [text: "The commands work"] ++ @wait)
    |> refute_has("h2", text: "MonkeyPilot is already starting a target app")
  end

  test "removing a target app stops its command test", ~M{conn, stand_in} do
    attrs = %{stand_in.attrs | "start_command" => "SILENT=1 ./serve"}
    {:ok, target_app} = TargetApps.create_target_app(attrs)
    testing = visit(conn, ~p"/target-apps/#{target_app}")

    testing |> click_button("Test commands") |> click_button("Reset and test")
    StandInApp.wait_until(fn -> length(StandInApp.running(stand_in.folder)) == 2 end)

    remove(testing)
    StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
  end

  test "removing a target app stops it when MonkeyPilot started it", ~M{conn, stand_in} do
    {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
    {:ok, %{id: id}} = TargetApps.prepare(target_app)
    assert_receive {TargetApps, %{id: ^id, result: :ready}}, 15_000
    assert length(StandInApp.running(stand_in.folder)) == 2

    conn |> visit(~p"/target-apps/#{target_app}") |> remove()
    StandInApp.wait_until(fn -> StandInApp.running(stand_in.folder) == [] end)
  end

  test "removing another target app stops nothing", ~M{conn, stand_in} do
    {:ok, target_app} = TargetApps.create_target_app(stand_in.attrs)
    {:ok, other} = TargetApps.create_target_app(%{stand_in.attrs | "name" => "Other"})
    {:ok, %{id: id}} = TargetApps.prepare(target_app)
    assert_receive {TargetApps, %{id: ^id, result: :ready}}, 15_000

    conn |> visit(~p"/target-apps/#{other}") |> remove()
    # Refused only once the removal is dealt with, because messages arrive in order.
    {:ok, %{id: id}} = TargetApps.test_commands(%{other | shell: "no-such-shell"})
    assert_receive {TargetApps, %{id: ^id, result: {:failed, :shell_not_found}}}, 15_000
    assert length(StandInApp.running(stand_in.folder)) == 2
  end

  # The dialog has a button with the same words, and it is the second one.
  defp remove(session) do
    session
    |> click_button("Remove target app")
    |> within("[role=alertdialog]", &click_button(&1, "Remove target app"))
    |> assert_has("[role=alert]", text: "was removed from MonkeyPilot")
  end

  defp slow_to_reset(stand_in) do
    for {name, value} <- %{stand_in.attrs | "reset_command" => "sleep 30"},
        do: {String.to_existing_atom(name), value}
  end
end
