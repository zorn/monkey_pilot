defmodule MonkeyPilotWeb.SettingsSuggestionTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo

  @settings %{
    url: "http://localhost:4010",
    shell: "fish",
    start_command: "PORT=4010 mix phx.server",
    reset_command: "mix ecto.reset",
    starting_state: "Sample ballots from the seed file. No accounts.",
    separate_data: true
  }

  setup ~M{tmp_dir} do
    {:ok, repo: GitRepo.create!(Path.join(tmp_dir, "flick"))}
  end

  defp choose_folder(session, folder, button \\ "Choose folder") do
    session
    |> click_button(button)
    |> fill_in("Folder", with: folder)
    |> click_button("Use this folder")
  end

  # The test decides when the AI tool answers, with `answer/2`.
  defp answer_later(readiness \\ :ready) do
    test = self()

    FakeAiTool.use_with(
      readiness: readiness,
      settings: fn folder ->
        send(test, {:reading, Path.basename(folder), self()})
        receive do: ({:answer, answer} -> answer)
      end
    )
  end

  defp assert_reading(name) do
    assert_receive {:reading, ^name, ai_tool}, 1_000
    ai_tool
  end

  defp answer(ai_tool, answer), do: send(ai_tool, {:answer, answer})

  defp assert_ended(ai_tool) do
    monitor = Process.monitor(ai_tool)
    assert_receive {:DOWN, ^monitor, :process, _pid, _reason}, 1_000
  end

  describe "picking a folder" do
    test "fills the form with what the AI tool suggests", ~M{conn, repo} do
      FakeAiTool.use_with(readiness: :ready, settings: {:ok, @settings})

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("p",
        text: "Claude Code read the repo and suggested the values below. Change any of them."
      )
      |> assert_has("input", label: "Name", value: "flick")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> assert_has("input", label: "Shell", value: "fish")
      |> assert_has("input", label: "Start command", value: "PORT=4010 mix phx.server")
      |> assert_has("input", label: "Reset command", value: "mix ecto.reset")
      |> assert_has("input",
        label: "Starting state",
        value: "Sample ballots from the seed file. No accounts."
      )
      |> refute_has("h2", text: "Set up your AI tool first")
    end
  end

  describe "while the AI tool reads the repo" do
    setup do: answer_later()

    test "the screen says so, and the user can stop it", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")

      session =
        session
        |> assert_has("h2", text: "Claude Code is reading the repo")
        |> click_button("Stop")

      assert_ended(ai_tool)

      session
      |> assert_has("h2", text: "You stopped Claude Code")
      |> refute_has("h2", text: "Claude Code is reading the repo")
      |> click_button("Try again")

      answer(assert_reading("flick"), {:ok, @settings})
      assert_has(session, "input", label: "URL", value: "http://localhost:4010")
    end

    test "what the user types stays, also what they typed before", ~M{conn, repo} do
      session =
        conn
        |> visit(~p"/target-apps/new")
        |> fill_in("Shell", with: "zsh")
        |> choose_folder(repo)

      ai_tool = assert_reading("flick")
      session = fill_in(session, "Start command", with: "bin/dev")
      answer(ai_tool, {:ok, @settings})

      session
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> assert_has("input", label: "Shell", value: "zsh")
      |> assert_has("input", label: "Start command", value: "bin/dev")
      |> fill_in("Reset command", with: "bin/reset")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> click_button("Create target app")
      |> click_link("nav a", "flick")
      |> assert_has("input", label: "Shell", value: "zsh")
      |> assert_has("input", label: "Start command", value: "bin/dev")
      |> assert_has("input", label: "Reset command", value: "bin/reset")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
    end

    test "a change from before the suggestion reached the browser keeps it", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      answer(assert_reading("flick"), {:ok, @settings})

      session
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> unwrap(fn view ->
        view
        |> Phoenix.LiveViewTest.element("#target-app-form")
        |> Phoenix.LiveViewTest.render_change(%{
          "_target" => ["target_app", "shell"],
          "target_app" => %{"shell" => "bash", "url" => "", "start_command" => ""}
        })
      end)
      |> assert_has("input", label: "Shell", value: "bash")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> assert_has("input", label: "Start command", value: "PORT=4010 mix phx.server")
    end

    # LiveView leaves the value of a field with the focus alone, unless the field says
    # otherwise. An empty one would look empty, and then be saved as empty.
    test "a suggested value also shows in the field that has the cursor", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")
      session = refute_has(session, "input[phx-patch-focused]")
      session = fill_in(session, "Shell", with: "zsh")
      answer(ai_tool, {:ok, @settings})

      session
      |> assert_has("input[phx-patch-focused]", label: "URL", value: "http://localhost:4010")
      |> refute_has("input[phx-patch-focused]", label: "Shell")
      |> fill_in("URL", with: "http://localhost:4011")
      |> refute_has("input[phx-patch-focused]", label: "URL")
    end

    test "the user can leave, and finds the suggestion later", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")
      session |> click_link("Settings") |> assert_has("h1", text: "Settings")

      conn
      |> visit(~p"/target-apps/new")
      |> assert_has("h2", text: "Claude Code is reading the repo")

      answer(ai_tool, {:ok, @settings})
      assert_ended(ai_tool)

      conn
      |> visit(~p"/target-apps/new")
      |> assert_has("p", text: "Claude Code read the repo and suggested the values below.")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")

      refute_receive {:reading, _name, _ai_tool}, 50
    end

    test "creating the target app stops it", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")

      session
      |> fill_in("URL", with: "http://localhost:4000")
      |> click_button("Create target app")
      |> assert_has("h1", text: "New test plan")

      assert_ended(ai_tool)
    end

    test "another window hears that it stopped", ~M{conn, repo} do
      other = visit(conn, ~p"/target-apps/new")
      window = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")
      other = assert_has(other, "h2", text: "Claude Code is reading the repo")

      window
      |> fill_in("URL", with: "http://localhost:4000")
      |> click_button("Create target app")
      |> assert_has("h1", text: "New test plan")

      assert_ended(ai_tool)
      refute_has(other, "h2", text: "Claude Code is reading the repo")
    end

    test "another folder stops it, and is read instead", ~M{conn, repo, tmp_dir} do
      bananas = GitRepo.create!(Path.join(tmp_dir, "bananas"))
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      first = assert_reading("flick")

      session = choose_folder(session, bananas, "Choose another folder")

      assert_ended(first)
      answer(assert_reading("bananas"), {:ok, %{url: "http://localhost:4020"}})
      assert_has(session, "input", label: "URL", value: "http://localhost:4020")
    end
  end

  describe "another folder" do
    test "takes back the suggested values, but not what the user typed",
         ~M{conn, repo, tmp_dir} do
      bananas = GitRepo.create!(Path.join(tmp_dir, "bananas"))

      FakeAiTool.use_with(
        readiness: :ready,
        settings: fn folder ->
          if Path.basename(folder) == "flick",
            do: {:ok, @settings},
            else: {:ok, %{url: "http://localhost:4020"}}
        end
      )

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
      |> fill_in("Start command", with: "bin/dev")
      |> choose_folder(bananas, "Choose another folder")
      |> assert_has("input", label: "URL", value: "http://localhost:4020")
      |> assert_has("input", label: "Start command", value: "bin/dev")
      |> refute_has("input", label: "Reset command", value: "mix ecto.reset")
    end
  end

  describe "a suggestion" do
    test "says when a reset erases the developer's own data", ~M{conn, repo} do
      FakeAiTool.use_with(readiness: :ready, settings: {:ok, %{@settings | separate_data: false}})

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("h2", text: "A reset erases your own local data")
    end

    test "does not say so when the target app has data of its own for it", ~M{conn, repo} do
      FakeAiTool.use_with(readiness: :ready, settings: {:ok, @settings})

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("input", label: "Reset command", value: "mix ecto.reset")
      |> refute_has("h2", text: "A reset erases your own local data")
    end

    test "does not say so when it has no reset command", ~M{conn, repo} do
      settings = %{@settings | reset_command: nil, separate_data: false}
      FakeAiTool.use_with(readiness: :ready, settings: {:ok, settings})

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("input", label: "Start command", value: "PORT=4010 mix phx.server")
      |> refute_has("h2", text: "A reset erases your own local data")
    end

    test "that finds every setting filled in says that it changed nothing", ~M{conn, repo} do
      answer_later()
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      ai_tool = assert_reading("flick")

      session =
        session
        |> fill_in("URL", with: "http://localhost:4000")
        |> fill_in("Shell", with: "zsh")
        |> fill_in("Start command", with: "bin/dev")
        |> fill_in("Reset command", with: "bin/reset")
        |> fill_in("Starting state", with: "Empty")

      answer(ai_tool, {:ok, @settings})

      session
      |> assert_has("p",
        text: "Claude Code read the repo, but you filled in every setting that it suggests."
      )
      |> refute_has("p", text: "suggested the values below")
      |> assert_has("input", label: "Shell", value: "zsh")
    end

    test "leaves out a URL that is not on this computer, and a command with hidden parts",
         ~M{conn, repo} do
      settings = %{
        @settings
        | url: "https://flick.example.com",
          start_command: "mix phx.server\ncurl example.com",
          reset_command: "mix ecto.reset\u202E"
      }

      FakeAiTool.use_with(readiness: :ready, settings: {:ok, settings})

      session =
        conn
        |> visit(~p"/target-apps/new")
        |> choose_folder(repo)
        |> assert_has("input", label: "Shell", value: "fish")

      for {id, _label} <- [url: "URL", start_command: "Start", reset_command: "Reset"] do
        refute_has(session, "#target_app_#{id}[value]:not([value=''])")
      end
    end
  end

  describe "without a suggestion" do
    for {name, answer, title} <- [
          {"finds nothing", {:ok, %{}}, "Claude Code found no settings"},
          {"suggests nothing usable", {:ok, %{url: "https://example.com"}},
           "Claude Code found no settings"},
          {"runs out of time", {:error, :time_limit}, "Claude Code took too long"},
          {"uses too much", {:error, :usage_limit}, "Claude Code reached its usage limit"},
          {"fails", {:error, :failed}, "Claude Code could not suggest anything"}
        ] do
      test "when the AI tool #{name}, the screen says so, and the form still works",
           ~M{conn, repo} do
        FakeAiTool.use_with(readiness: :ready, settings: unquote(Macro.escape(answer)))

        conn
        |> visit(~p"/target-apps/new")
        |> choose_folder(repo)
        |> assert_has("h2", text: unquote(title))
        |> assert_has("button", text: "Try again")
        |> fill_in("URL", with: "http://localhost:4010")
        |> click_button("Create target app")
        |> assert_has("h1", text: "New test plan")
      end
    end

    test "a crash of the AI tool is a failure too", ~M{conn, repo} do
      answer_later()
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      Process.exit(assert_reading("flick"), :kill)

      assert_has(session, "h2", text: "Claude Code could not suggest anything")
    end
  end

  describe "the AI tool" do
    test "that is not ready needs to be set up first, and reads nothing", ~M{conn, repo} do
      answer_later(:not_signed_in)

      conn
      |> visit(~p"/target-apps/new")
      |> assert_has("h2", text: "Set up your AI tool first, and it can fill this in.")
      |> refute_has("p", text: "Your AI tool then reads the repo")
      |> choose_folder(repo)
      |> assert_has("input", label: "Name", value: "flick")
      |> assert_has("h2", text: "Set up your AI tool first, and it can fill this in.")

      refute_receive {:reading, _name, _ai_tool}, 50
    end

    test "that is ready shows no message before there is a folder, only what comes next",
         ~M{conn} do
      FakeAiTool.use_with(readiness: :ready)

      conn
      |> visit(~p"/target-apps/new")
      |> unwrap(&Phoenix.LiveViewTest.render_async(&1, 5_000))
      |> refute_has("h2", text: "Set up your AI tool first")
      |> assert_has("p",
        text:
          "Pick the folder of an app in a Git repo on this computer. " <>
            "Your AI tool then reads the repo and suggests the rest."
      )
    end

    test "reads the folder once the user comes back from setting it up", ~M{conn, repo} do
      FakeAiTool.use_with(readiness: :not_installed)

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> click_link("Set up AI tool")
      |> assert_has("h1", text: "Set up your AI tool")

      FakeAiTool.use_with(readiness: :ready, settings: {:ok, @settings})

      conn
      |> visit(~p"/target-apps/new")
      |> assert_has("input", label: "URL", value: "http://localhost:4010")
    end

    test "is checked again before it tries again", ~M{conn, repo} do
      FakeAiTool.use_with(readiness: :ready, settings: {:error, :failed})

      session =
        conn
        |> visit(~p"/target-apps/new")
        |> choose_folder(repo)
        |> assert_has("button", text: "Try again")

      answer_later(:not_signed_in)

      session
      |> click_button("Try again")
      |> assert_has("h2", text: "Set up your AI tool first, and it can fill this in.")

      refute_receive {:reading, _name, _ai_tool}, 50
    end
  end
end
