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

  describe "the bar below the editor" do
    test "counts steps and expected results as a run does, while the user types", ~M{session} do
      session
      |> assert_has("#test-plan-editor-outline", text: "1 step, 1 expected result")
      |> fill_in(@editor,
        with: """
        # Vote on a ballot

        ## 1. Rank the answers

        - Open the ballot.
        - Rank two answers.
          - **Expect:** both have a rank.

        ## 2. Send the vote

        Expected: the vote is recorded.
        """
      )
      |> assert_has("#test-plan-editor-outline", text: "2 steps, 2 expected results")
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

    test "asks for the link to the AI tool's setup too", ~M{conn, session} do
      FakeAiTool.use_with(readiness: :not_installed)

      conn
      |> visit(PhoenixTest.Driver.current_path(session))
      |> fill_in(@editor, with: "# Vote on a ballot")
      |> click_link("Set up your AI tool")
      |> assert_has("[role=dialog] h2", text: "Save your edit to this test plan?")
      |> click_button("[role=dialog] button", "Save")
      |> assert_has("h1", text: "Set up your AI tool")
      |> assert_has("nav a", text: "Vote on a ballot")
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

  describe "saved in another window" do
    @theirs "# Count the votes"
    @mine "# Vote on a ballot"
    @conflict "This test plan changed in another window"

    test "a window without an edit shows the new text, and can edit it", ~M{conn, session} do
      save_in_another_window(conn, session)

      session
      |> assert_has("textarea", text: @theirs)
      |> assert_has("textarea[phx-patch-focused]")
      |> assert_has("title", text: "Count the votes")
      |> assert_has("[role=status]", text: "No unsaved changes")
      |> refute_has("h2", text: @conflict)
      |> fill_in(@editor, with: @theirs <> " again")
      |> refute_has("textarea[phx-patch-focused]")
      |> click_button("Save")
      |> assert_has("nav a", text: "Count the votes again")
    end

    test "a window with an edit keeps it, and can save it over the other text",
         ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)

      session
      |> assert_has("[role=alert] h2", text: @conflict)
      |> assert_has("[role=alert] pre", text: @theirs)
      |> assert_has("textarea", text: @mine)
      |> assert_has("button[disabled]", text: "Save")
      |> assert_has("button[disabled]", text: "Cancel")
      |> assert_has("nav a", text: "Count the votes")
      |> click_button("Keep my edit")
      |> refute_has("h2", text: @conflict)
      |> assert_has("[role=status]", text: "Unsaved changes")
      |> click_button("Save")
      |> assert_has("nav a", text: "Vote on a ballot")
    end

    test "a window with an edit can take the other text instead", ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)

      session
      |> click_button("Use the other version")
      |> refute_has("h2", text: @conflict)
      |> assert_has("textarea", text: @theirs)
      |> assert_has("[role=status]", text: "No unsaved changes")
    end

    test "leaving before the user chose offers no Save", ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)

      session
      |> assert_has("h2", text: @conflict)
      |> click_link("nav a", "Settings")
      |> assert_has("[role=dialog] h2", text: "Leave without your edit?")
      |> refute_has("[role=dialog] button", text: "Save")
      |> click_button("Discard")
      |> assert_has("h1", text: "Settings")
      |> click_link("nav a", "Count the votes")
      |> assert_has("textarea", text: @theirs)
    end

    test "an edit that the browser sent before it heard of the new text is not lost",
         ~M{conn, session} do
      version = version(session)
      save_in_another_window(conn, session, "# Count some votes")
      save_in_another_window(conn, session)

      session
      |> assert_has("textarea", text: @theirs)
      |> send_edit(@mine, version)
      |> assert_has("h2", text: @conflict)
      |> assert_has("textarea", text: @mine)
    end

    test "an edit that is undone keeps its text and the question", ~M{conn, session} do
      {text, version} = {text(session), version(session)}
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)

      session
      |> send_edit(text, version)
      |> assert_has("h2", text: @conflict)
      |> assert_has("textarea", text: "Untitled test plan")
      |> assert_has("[role=status]", text: "Unsaved changes")
    end

    test "an edit sent just after the user kept it does not ask again", ~M{conn, session} do
      version = version(session)
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)

      session
      |> click_button("Keep my edit")
      |> send_edit(@mine <> " again", version)
      |> refute_has("h2", text: @conflict)
      |> assert_has("textarea", text: @mine <> " again")
      |> assert_has("button:not([disabled])", text: "Save")
    end

    test "an answer about a text that changed again does nothing", ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session, "# Count some votes")
      session = assert_has(session, "[role=alert] pre", text: "# Count some votes")
      version = answer_version(session)
      save_in_another_window(conn, session)
      session = assert_has(session, "[role=alert] pre", text: @theirs)

      for answer <- ["keep_edit", "use_other"] do
        session
        |> send_click(answer, %{"version" => version})
        |> assert_has("h2", text: @conflict)
        |> assert_has("textarea", text: @mine)
      end
    end

    test "a second click on an answer does not drop what the user typed since",
         ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)
      version = answer_version(session)

      session
      |> click_button("Use the other version")
      |> fill_in(@editor, with: @mine)
      |> send_click("use_other", %{"version" => version})
      |> assert_has("textarea", text: @mine)
    end

    defp answer_version(session) do
      session
      |> query("button[phx-click=keep_edit]")
      |> LazyHTML.attribute("phx-value-version")
      |> hd()
    end

    defp save_in_another_window(conn, session, text \\ @theirs) do
      conn
      |> visit(PhoenixTest.Driver.current_path(session))
      |> fill_in(@editor, with: text)
      |> click_button("Save")
      |> assert_has("[role=status]", text: "No unsaved changes")
    end
  end

  # After a lost connection, the browser opens the screen again and sends its form.
  describe "saved in another window while the connection was lost" do
    test "an edit stays, and the user chooses", ~M{conn, session} do
      version = version(session)
      save_in_another_window(conn, session)

      conn
      |> reopen(session)
      |> send_edit(@mine, version)
      |> assert_has("h2", text: @conflict)
      |> assert_has("[role=alert] pre", text: @theirs)
      |> assert_has("textarea", text: @mine)
      |> assert_has("button[disabled]", text: "Save")
      |> click_button("Keep my edit")
      |> click_button("Save")
      |> assert_has("nav a", text: "Vote on a ballot")
    end

    test "a window without an edit shows the new text", ~M{conn, session} do
      {text, version} = {text(session), version(session)}
      save_in_another_window(conn, session)

      conn
      |> reopen(session)
      |> send_edit(text, version)
      |> assert_has("textarea", text: @theirs)
      |> assert_has("[role=status]", text: "No unsaved changes")
      |> refute_has("h2", text: @conflict)
    end

    test "a question without an answer is asked again", ~M{conn, session} do
      session = fill_in(session, @editor, with: @mine)
      save_in_another_window(conn, session)
      session = assert_has(session, "h2", text: @conflict)

      conn
      |> reopen(session)
      |> send_edit(@mine, version(session))
      |> assert_has("h2", text: @conflict)
      |> assert_has("textarea", text: @mine)
    end

    test "an edit of the saved text is still just an unsaved edit", ~M{conn, session} do
      conn
      |> reopen(session)
      |> send_edit(@mine, version(session))
      |> refute_has("h2", text: @conflict)
      |> click_button("Save")
      |> assert_has("nav a", text: "Vote on a ballot")
    end

    # The browser gives up on sending its form when the connection drops again meanwhile.
    test "an edit is not taken for one of the new text when the form never came",
         ~M{conn, session} do
      save_in_another_window(conn, session)
      session = reopen(conn, session)

      session
      |> send_edit(@mine, version(session))
      |> assert_has("h2", text: @conflict)
      |> assert_has("textarea", text: @mine)
    end

    test "an edit typed just before the screen heard about the form does not ask",
         ~M{conn, session} do
      version = version(session)
      session = reopen(conn, session)
      unknown = version(session)

      session
      |> send_edit(@mine, version)
      |> send_edit(@mine <> " again", unknown)
      |> refute_has("h2", text: @conflict)
      |> assert_has("textarea", text: @mine <> " again")
    end

    defp reopen(conn, session) do
      session = visit(conn, PhoenixTest.Driver.current_path(session))

      # LiveView's test helpers connect every screen as if for the first time.
      :sys.replace_state(session.view.pid, fn state ->
        %{state | socket: Phoenix.Component.assign(state.socket, :reconnecting, true)}
      end)

      # Shows it.
      send_click(session, "keep_test_plan")
    end
  end

  describe "a click that arrives after its question closed" do
    test "neither leaves nor saves", ~M{session} do
      session =
        session
        |> fill_in(@editor, with: "# Vote on a ballot")
        |> click_link("nav a", "Settings")
        |> click_button("Keep editing")

      for click <- ["discard_and_leave", "save_and_leave"] do
        session
        |> send_click(click)
        |> assert_has("[role=status]", text: "Unsaved changes")
        |> assert_has("textarea", text: "# Vote on a ballot")
      end
    end

    test "deletes nothing", ~M{conn, session} do
      session
      |> click_button("Delete test plan")
      |> click_button("[role=alertdialog] button", "Cancel")
      |> send_click("delete")
      |> assert_has("h1", text: "Test plan")

      conn |> visit(~p"/") |> assert_has("nav a", text: "Untitled test plan")
    end
  end

  test "shows the new name of its target app", ~M{conn, session, target_app} do
    conn |> visit(~p"/target-apps/#{target_app}") |> fill_in("Name", with: "Ballots")

    assert_has(session, "p", text: "follows these steps in Ballots")
  end

  defp send_edit(session, text, version) do
    unwrap(session, fn view ->
      view
      |> Phoenix.LiveViewTest.element("#test-plan-editor")
      |> Phoenix.LiveViewTest.render_change(%{"text" => text, "version" => version})
    end)
  end

  # For a button that the screen no longer shows.
  defp send_click(session, event, params \\ %{}) do
    unwrap(session, &Phoenix.LiveViewTest.render_click(&1, event, params))
  end

  defp version(session) do
    session
    |> query("#test-plan-editor input[name=version]")
    |> LazyHTML.attribute("value")
    |> hd()
  end

  defp text(session), do: session |> query("#test-plan-editor-field") |> LazyHTML.text()

  defp query(session, selector) do
    session.view
    |> Phoenix.LiveViewTest.render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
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
