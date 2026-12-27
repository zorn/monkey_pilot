defmodule MonkeyPilotWeb.AiToolLiveTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool

  test "a ready Claude Code can be used", ~M{conn} do
    FakeAiTool.use_with(readiness: :ready)

    conn
    |> visit(~p"/settings/ai-tool")
    |> assert_has("h1", text: "Set up your AI tool")
    |> assert_has("main", text: "Installed on this computer and signed in.")
    |> refute_has("main code")
    |> click_link("Use Claude Code")
    |> assert_path(~p"/settings")
  end

  for {readiness, says, command} <- [
        {:not_installed, "Not installed on this computer.",
         "curl -fsSL https://claude.ai/install.sh | bash"},
        {:not_signed_in, "Installed on this computer, but not signed in.", "claude auth login"},
        {:could_not_check, "Could not check whether it is installed and signed in.",
         "claude auth status"}
      ] do
    test "when Claude Code is #{readiness}, the screen says what to do and checks again",
         ~M{conn} do
      FakeAiTool.use_with(readiness: unquote(readiness))

      session =
        conn
        |> visit(~p"/settings/ai-tool")
        |> assert_has("main", text: unquote(says))
        |> assert_has("main code", text: unquote(command), exact: true)
        |> refute_has("main a", text: "Use Claude Code")

      FakeAiTool.use_with(readiness: :ready)

      session
      |> click_button("Check again")
      |> assert_has("main", text: "Installed on this computer and signed in.")
      |> refute_has("main", text: unquote(says))
    end
  end

  test "a check that takes a while is written out", ~M{conn} do
    test = self()

    FakeAiTool.use_with(
      readiness: fn ->
        send(test, {:checking, self()})

        receive do
          readiness -> readiness
        end
      end
    )

    session =
      conn
      |> visit(~p"/settings/ai-tool")
      |> assert_has("main", text: "Checking whether it is installed and signed in.")
      |> assert_has("button:disabled", text: "Check again")

    assert_receive {:checking, check}
    send(check, :ready)

    session
    |> assert_has("main", text: "Installed on this computer and signed in.")
    |> assert_has("button:enabled", text: "Check again")
  end

  test "a check that crashes could not be checked", ~M{conn} do
    FakeAiTool.use_with(readiness: fn -> exit(:shutdown) end)

    conn
    |> visit(~p"/settings/ai-tool")
    |> assert_has("main", text: "Could not check whether it is installed and signed in.")
  end

  test "a user who adds a target app can set up the AI tool first", ~M{conn} do
    FakeAiTool.use_with(readiness: :not_installed)

    conn
    |> visit(~p"/target-apps/new")
    |> click_link("Set up AI tool")
    |> assert_path(~p"/settings/ai-tool")
    |> assert_has("title", text: "Set up your AI tool")
  end

  test "OpenAI and local models are not available yet", ~M{conn} do
    FakeAiTool.use_with(readiness: :ready)

    session = visit(conn, ~p"/settings/ai-tool")

    for name <- ["OpenAI", "Local model"] do
      assert_has(session, "label", text: "#{name} Not available yet.")
    end

    assert_has(session, "input[type=radio]:disabled", count: 2)
  end
end
