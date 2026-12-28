defmodule MonkeyPilotWeb.FolderChooserTest do
  use MonkeyPilotWeb.FeatureCase, async: true

  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.ProcessConfig

  setup ~M{tmp_dir} do
    FakeAiTool.use_with(readiness: :not_installed)
    {:ok, repo: GitRepo.create!(Path.join(tmp_dir, "flick"))}
  end

  defp choose_folder(session, folder, button \\ "Choose folder") do
    session
    |> click_button(button)
    |> fill_in("Folder", with: folder)
    |> click_button("Use this folder")
  end

  describe "the folder" do
    test "must be picked before the target app can be created", ~M{conn, repo} do
      conn
      |> visit(~p"/")
      |> click_link("Add target app")
      |> assert_has("h1", text: "Add target app")
      |> assert_has("nav a[aria-current=page]", text: "Add target app")
      |> assert_has("b", text: "No folder picked")
      |> assert_has("button[disabled]", text: "Create target app")
      |> choose_folder(repo)
      |> assert_has("b", text: "flick")
      |> assert_has("button:not([disabled])", text: "Create target app")
      |> assert_has("button", text: "Choose another folder")
      |> refute_has("label", text: "Folder", exact: true)
    end

    test "fills in the name exactly as spelled, and the default branch", ~M{conn, tmp_dir} do
      origin = GitRepo.create!(Path.join(tmp_dir, "origin"), branch: "release/next")
      clone = GitRepo.clone!(origin, Path.join(tmp_dir, "my-Ballot_app"))
      GitRepo.git!(clone, ["switch", "--quiet", "--create", "main"])

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(clone)
      |> assert_has("input", label: "Name", value: "my-Ballot_app")
      |> assert_has("input", label: "Expected branch", value: "release/next")
    end

    test "without a remote, its main branch is the default one", ~M{conn, repo} do
      GitRepo.git!(repo, ["switch", "--quiet", "--create", "feature"])

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("input", label: "Name", value: "flick")
      |> assert_has("input", label: "Expected branch", value: "main")
    end

    test "without a remote or a main branch, the current branch is used", ~M{conn, tmp_dir} do
      repo = GitRepo.create!(Path.join(tmp_dir, "bananas"), branch: "trunk")

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> assert_has("input", label: "Expected branch", value: "trunk")
    end

    test "can be a folder inside a repo", ~M{conn, repo} do
      folder = Path.join(repo, "apps/web")
      File.mkdir_p!(folder)

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(folder)
      |> assert_has("input", label: "Name", value: "web")
    end

    test "can have a name that ends in a space, beside one without", ~M{conn, repo} do
      _repo = GitRepo.create!(repo <> " ", branch: "trunk")

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo <> " ")
      |> assert_has("input", label: "Expected branch", value: "trunk")
    end

    test "is refused by its exact name, and not swapped for the one without the space",
         ~M{conn} do
      outside = GitRepo.outside_any_repo!()
      GitRepo.create!(Path.join(outside, "app"))
      File.mkdir!(Path.join(outside, "app "))

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(Path.join(outside, "app "))
      |> assert_has(".joystick-mistake", text: "This folder is not in a Git repo.")
    end

    test "is found when the pasted path has spaces around it", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder("  #{repo} ")
      |> assert_has("input", label: "Name", value: "flick")
    end

    test "is refused with a reason outside a Git repo", ~M{conn} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(GitRepo.outside_any_repo!())
      |> assert_has(".joystick-mistake", text: "This folder is not in a Git repo.")
      |> assert_has("b", text: "No folder picked")
      |> assert_has("button[disabled]", text: "Create target app")
    end

    test "is refused with a reason when it is missing or not a whole path", ~M{conn, repo} do
      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(Path.join(repo, "nowhere"))
      |> assert_has(".joystick-mistake", text: "There is no folder at this path.")
      |> fill_in("Folder", with: "code/flick")
      |> click_button("Use this folder")
      |> assert_has(".joystick-mistake", text: "Type the whole path, starting with / or ~.")
    end

    test "can be changed, which replaces only the values the user left alone",
         ~M{conn, repo, tmp_dir} do
      bananas = GitRepo.create!(Path.join(tmp_dir, "bananas"), branch: "trunk")

      conn
      |> visit(~p"/target-apps/new")
      |> choose_folder(repo)
      |> fill_in("Expected branch", with: "stable")
      |> choose_folder(bananas, "Choose another folder")
      |> assert_has("input", label: "Name", value: "bananas")
      |> assert_has("input", label: "Expected branch", value: "stable")
    end

    test "that disappears before the target app is created is refused", ~M{conn, repo} do
      session = conn |> visit(~p"/target-apps/new") |> choose_folder(repo)
      File.rename!(repo, repo <> "-moved")

      session
      |> fill_in("URL", with: "http://localhost:4010")
      |> click_button("Create target app")
      |> assert_has("h1", text: "Add target app")
      |> assert_has(".joystick-mistake", text: "There is no folder at this path.")
    end
  end

  describe "in the desktop app" do
    # The test plays the Tauri shell, at the other end of a real bridge.
    setup do
      number = System.unique_integer([:positive])
      # credo:disable-for-lines:2 Credo.Check.Warning.UnsafeToAtom
      shell = :"shell_#{number}"
      bridge = :"bridge_#{number}"
      start_supervised!({ElixirKit.PubSub, listen: "tcp://127.0.0.1:0", name: shell})
      url = ElixirKit.PubSub.url(shell)
      start_supervised!({ElixirKit.PubSub, connect: url, name: bridge})
      :ok = ElixirKit.PubSub.subscribe(shell, "messages")
      ProcessConfig.put(:shell_bridge, bridge)
      {:ok, shell: shell}
    end

    defp answer_picker(shell, path) do
      assert_receive "pick_folder:" <> request
      ElixirKit.PubSub.broadcast(shell, "folder_picker", "#{request}:#{path}")
    end

    test "the native picker chooses the folder", ~M{conn, repo, shell} do
      session = conn |> visit(~p"/target-apps/new") |> click_button("Choose folder")
      answer_picker(shell, repo)

      session
      |> assert_has("input", label: "Name", value: "flick")
      |> assert_has("button", text: "Choose another folder")
    end

    test "the native picker can be cancelled, and a bad folder is refused", ~M{conn, shell} do
      session = conn |> visit(~p"/target-apps/new") |> click_button("Choose folder")
      answer_picker(shell, "")

      session =
        session |> assert_has("b", text: "No folder picked") |> click_button("Choose folder")

      answer_picker(shell, GitRepo.outside_any_repo!())
      assert_has(session, ".joystick-mistake", text: "This folder is not in a Git repo.")
    end

    @tag :capture_log
    test "a native picker that breaks says so, and can be tried again",
         ~M{conn, repo, shell} do
      bridge = ProcessConfig.fetch!(:shell_bridge)
      # A process that knows nothing of a bridge.
      # credo:disable-for-next-line Credo.Check.Warning.UnsafeToAtom
      broken = :"broken_#{System.unique_integer([:positive])}"

      start_supervised!(%{
        id: broken,
        start: {Agent, :start_link, [fn -> nil end, [name: broken]]}
      })

      ProcessConfig.put(:shell_bridge, broken)

      session =
        conn
        |> visit(~p"/target-apps/new")
        |> click_button("Choose folder")
        |> assert_has(".joystick-mistake",
          text: "MonkeyPilot couldn't show the folder picker. Try again."
        )

      ProcessConfig.put(:shell_bridge, bridge)
      session = click_button(session, "Choose folder")
      answer_picker(shell, repo)

      session
      |> assert_has("input", label: "Name", value: "flick")
      |> refute_has(".joystick-mistake")
    end
  end
end
