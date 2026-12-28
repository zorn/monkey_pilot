defmodule MonkeyPilotWeb.Browser.TestPlanEditorTest do
  @moduledoc """
  What the test plan editor does in the browser itself, which `PhoenixTest` can't see.

      mix test --only browser

  See `docs/browser-tests.md`.
  """

  # A test of the browser counts, and even kills, every browser that this run has open. So
  # no two modules that open one may overlap.
  use MonkeyPilot.DataCase, async: true, group: :browser

  alias MonkeyPilot.AppServer
  alias MonkeyPilot.Browser
  alias MonkeyPilot.FakeAiTool
  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans
  alias Phoenix.LiveView

  @moduletag :browser
  # The first run downloads the browser.
  @moduletag timeout: :timer.minutes(10)

  setup_all do
    ProcessConfig.put(:browser, Browser.Chromium)
    :ok = Browser.install(fn _progress -> :ok end)
    # The test is about the JavaScript as it is now.
    Mix.Task.run("assets.build")
    :ok
  end

  setup ~M{tmp_dir} do
    ProcessConfig.put(:browser, Browser.Chromium)
    FakeAiTool.use_with(readiness: :ready)

    {:ok, target_app} =
      TargetApps.create_target_app(%{
        name: "Flick",
        folder: GitRepo.create!(Path.join(tmp_dir, "flick")),
        url: "http://localhost:4010",
        expected_branch: "main"
      })

    test_plan = TestPlans.create_from_outline(target_app)
    {:ok, browser} = Browser.open(AppServer.start(), "12")
    on_exit(fn -> Browser.close(browser) end)
    {:ok, action} = Browser.navigate(browser, "/test-plans/#{test_plan.id}")
    ~M{browser, action, test_plan}
  end

  test "the browser asks before it drops an unsaved edit, and only then", ~M{browser, action} do
    editor = ref(action, "textbox")
    {:ok, _action} = Browser.click(browser, editor)
    {:ok, action} = Browser.fill(browser, editor, "# Vote on a ballot")
    assert action.page.snapshot =~ "Unsaved changes"

    {:ok, action} = Browser.click(browser, ref(action, ~s(button "Save")))
    assert action.page.snapshot =~ "No unsaved changes"
    {:ok, action} = Browser.navigate(browser, action.page.url)
    assert action.dialogs == []

    editor = ref(action, "textbox")
    {:ok, _action} = Browser.click(browser, editor)
    {:ok, action} = Browser.fill(browser, editor, "# Vote twice")
    {:ok, action} = Browser.navigate(browser, action.page.url)
    assert [_question] = action.dialogs
    assert action.page.snapshot =~ "Vote on a ballot"
  end

  test "the bar counts while the user types, and Enter carries a list on",
       ~M{browser, action} do
    editor = ref(action, "textbox")
    {:ok, action} = Browser.fill(browser, editor, "## 1. Vote\n\n## 2. Count\n\n- Open it.")
    assert action.page.snapshot =~ "2 steps, 0 expected results"

    {:ok, _action} = Browser.press_key(browser, "Enter")
    {:ok, action} = Browser.press_key(browser, "X")
    assert action.page.snapshot =~ ~r/- Open it\.\s*- X/
  end

  test "a field with the cursor shows a text that another window saved",
       ~M{browser, action, test_plan} do
    {:ok, _action} = Browser.click(browser, ref(action, "textbox"))
    {:ok, _test_plan} = TestPlans.update_text(test_plan, "# Count the votes")

    {:ok, action} = Browser.press_key(browser, "Shift")
    assert action.page.snapshot =~ ~r/textbox.*# Count the votes/s
    assert action.page.snapshot =~ "No unsaved changes"
  end

  describe "after a lost connection" do
    test "an edit and its cursor stay, and the user chooses", ~M{browser, action, test_plan} do
      editor = ref(action, "textbox")
      {:ok, _action} = Browser.click(browser, editor)
      {:ok, _action} = Browser.fill(browser, editor, "# Vote on a ballot")
      {:ok, _action} = Browser.press_key(browser, "ArrowLeft")
      lose_connection_during(fn -> TestPlans.update_text(test_plan, "# Count the votes") end)

      wait_for(browser, "This test plan changed in another window")
      {:ok, action} = Browser.press_key(browser, "X")
      assert action.page.snapshot =~ ~r/textbox.*# Vote on a balloXt/s
      assert action.page.snapshot =~ "Unsaved changes"

      {:ok, action} = Browser.click(browser, ref(action, ~s(button "Keep my edit")))
      {:ok, _action} = Browser.click(browser, ref(action, ~s(button "Save")))
      assert TestPlans.get_test_plan!(test_plan.id).text == "# Vote on a balloXt"
    end

    test "a field with the cursor but no edit shows the new text",
         ~M{browser, action, test_plan} do
      {:ok, _action} = Browser.click(browser, ref(action, "textbox"))
      lose_connection_during(fn -> TestPlans.update_text(test_plan, "# Count the votes") end)

      wait_for(browser, ~r/textbox.*# Count the votes/s)
      {:ok, action} = Browser.read(browser)
      assert action.page.snapshot =~ "No unsaved changes"
      refute action.page.snapshot =~ "changed in another window"
    end
  end

  # The screen's process hears nothing of the change, and then ends. The browser connects
  # again by itself, as it does after any lost connection.
  defp lose_connection_during(change) do
    [pid] =
      for %{pid: pid, view: MonkeyPilotWeb.TestPlanLive} <- LiveView.Debug.list_liveviews(),
          {:ok, %{endpoint: AppServer}} <- [LiveView.Debug.socket(pid)],
          do: pid

    :ok = :sys.suspend(pid)
    {:ok, _changed} = change.()
    Process.exit(pid, :kill)
  end

  defp wait_for(browser, text) do
    StandInApp.wait_until(fn ->
      {:ok, action} = Browser.read(browser)
      action.page.snapshot =~ text
    end)
  end

  # The page's snapshot names each element that can be used.
  defp ref(action, element) do
    [_match, ref] = Regex.run(~r/#{Regex.escape(element)}.*?\[ref=(\w+)\]/, action.page.snapshot)
    ref
  end
end
