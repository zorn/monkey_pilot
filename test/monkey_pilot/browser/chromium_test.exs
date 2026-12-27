defmodule MonkeyPilot.Browser.ChromiumTest do
  @moduledoc """
  Drives the real browser through the public API of `MonkeyPilot.Browser`.

      mix test --only browser

  See `docs/browser-tests.md`.
  """

  # A test of the browser counts, and even kills, every browser that this run has open. So
  # no two modules that open one may overlap.
  use MonkeyPilot.DataCase, async: true, group: :browser

  alias MonkeyPilot.Browser
  alias MonkeyPilot.Captures
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.TestTargetApp

  @moduletag :browser
  # The first run downloads the browser.
  @moduletag timeout: :timer.minutes(10)

  setup_all do
    ProcessConfig.put(:browser, Browser.Chromium)

    :ok =
      Browser.install(fn progress -> IO.write("\r#{progress.item}: #{progress.percent}%   ") end)

    %{url: TestTargetApp.start()}
  end

  setup ~M{url} do
    ProcessConfig.put(:browser, Browser.Chromium)
    {:ok, browser} = Browser.open(url, "12")
    on_exit(fn -> Browser.close(browser) end)
    ~M{browser}
  end

  test "it is installed, and installing it again does nothing" do
    assert Browser.installed?()
    assert Browser.install(fn _progress -> flunk("downloaded again") end) == :ok
  end

  describe "on a LiveView page" do
    setup ~M{browser} do
      {:ok, action} = Browser.navigate(browser, "/")
      ~M{action}
    end

    test "a form can be filled in and sent", ~M{browser, action, url} do
      assert action.page.url == url <> "/"
      assert action.page.title == "Test target app"
      assert action.settled?

      assert {:ok, action} = Browser.fill(browser, ref(action, "textbox"), "Bananas")
      assert action.text == "Bananas"
      assert {:ok, action} = Browser.select_option(browser, ref(action, "combobox"), "Green")
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Save")))
      assert action.page.snapshot =~ "Saved Bananas in g"
    end

    test "a key goes to the element with the focus", ~M{browser, action} do
      {:ok, _action} = Browser.fill(browser, ref(action, "textbox"), "By key")

      assert {:ok, action} = Browser.press_key(browser, "Enter")
      assert action.text == "Enter"
      assert action.page.snapshot =~ "Saved By key in r"
      assert {:error, action} = Browser.press_key(browser, "Banana")
      assert action.error.message =~ "Banana"
    end

    test "an action waits for a slow answer from the server", ~M{browser, action} do
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Slow")))
      assert action.page.snapshot =~ "Count 1"
      assert action.settled?
    end

    test "an action waits for the page that the server leads to", ~M{browser, action, url} do
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Slow leave")))
      assert action.page.url == url <> "/other"
      assert action.page.snapshot =~ "Other page"
    end

    test "going back returns to the earlier page", ~M{browser, action, url} do
      {:ok, action} = Browser.click(browser, ref(action, ~s(link "Other")))
      assert action.page.url == url <> "/other"

      assert {:ok, action} = Browser.go_back(browser)
      assert action.page.url == url <> "/"
      assert action.page.snapshot =~ "Test page"

      assert {:error, action} = Browser.go_back(browser)
      assert action.error.message == "There is no page to go back to."
      assert action.page.url == url <> "/"
    end

    test "waiting shows what the server sent later", ~M{browser, action} do
      refute action.page.snapshot =~ "Late news"
      :ok = TestTargetApp.send_news()
      assert {:ok, action} = Browser.wait(browser, 0.5)
      assert action.page.snapshot =~ "Late news"
    end
  end

  test "a LiveView inside a plain page is connected before the next action", ~M{browser} do
    assert {:ok, action} = Browser.navigate(browser, "/nested")
    assert action.page.snapshot =~ "Connected: true"
  end

  describe "on a page without LiveView" do
    setup ~M{browser} do
      {:ok, action} = Browser.navigate(browser, "/plain")
      ~M{action}
    end

    test "a click records its box, its pointer, and both screenshots", ~M{browser, action} do
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Low")))
      assert action.page.snapshot =~ ~s(button "Clicked")

      assert %{x: x, y: y, width: width, height: height} = action.box
      assert action.pointer.x > x and action.pointer.x < x + width
      assert action.pointer.y > y and action.pointer.y < y + height
      # The button is far down the page, so the page scrolled to it first.
      assert y > 0 and y + height <= 800

      assert {:ok, before} = Captures.read(action.before)
      assert {:ok, later} = Captures.read(action.after)
      assert png_size(before) == {1280, 800}
      assert png_size(later) == {1280, 800}
      refute before == later
    end

    test "a screenshot is an image for the persona", ~M{browser} do
      assert {:ok, action} = Browser.screenshot(browser)
      assert <<0xFF, 0xD8, 0xFF, _rest::binary>> = action.image
      assert action.page.title == "Plain page"
    end

    test "what goes wrong is recorded with its action", ~M{browser, action, url} do
      assert action.console_errors == []
      assert action.page_errors == []
      assert action.failed_requests == []

      {:ok, action} = Browser.click(browser, ref(action, ~s(button "Log")))
      assert action.console_errors == ["Broken on purpose"]

      {:ok, action} = Browser.click(browser, ref(action, ~s(button "Throw")))
      assert action.console_errors == []
      assert [thrown] = action.page_errors
      assert thrown =~ "Thrown on purpose"

      # The console's own message about the same request is left out.
      {:ok, action} = Browser.click(browser, ref(action, ~s(button "Fetch")))
      assert action.failed_requests == ["GET #{url}/missing: 404"]
      assert action.console_errors == []

      {:ok, action} = Browser.click(browser, ref(action, ~s(button "Warn")))
      assert action.console_errors == []
      assert action.failed_requests == []
    end

    test "a dialog is accepted, and its message is kept", ~M{browser, action} do
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Delete")))
      assert action.dialogs == ["Are you sure?"]
      assert action.page.snapshot =~ ~s(button "Deleted")
    end

    test "an element that can't be clicked fails within the time limit", ~M{browser, action} do
      ref = ref(action, ~s(button "Disabled"))
      {time, result} = :timer.tc(fn -> Browser.click(browser, ref) end, :millisecond)

      assert {:error, action} = result
      assert action.error.reason == :failed
      assert action.error.message =~ "not enabled"
      assert action.page.title == "Plain page"
      assert time < 10_000
    end

    test "a page that hangs returns an error, and the browser still closes",
         ~M{browser, action} do
      ref = ref(action, ~s(button "Hang"))
      {time, result} = :timer.tc(fn -> Browser.click(browser, ref) end, :millisecond)

      assert {:error, action} = result
      assert action.error.reason == :timeout
      assert time < 25_000
      assert Browser.close(browser) == :ok
    end

    test "a link that leaves the target app is not followed", ~M{browser, action, url} do
      for name <- ["Outside", "Outside tab", "Redirect outside"] do
        assert {:error, action} = Browser.click(browser, ref(action, ~s(link "#{name}"))), name
        assert action.error.reason == :outside_target_app
        assert action.page.url == url <> "/plain"
        assert action.failed_requests == []
      end
    end

    test "a page for a new tab opens in the same one", ~M{browser, action, url} do
      assert {:ok, action} = Browser.click(browser, ref(action, ~s(link "New tab")))
      assert action.page.url == url <> "/other"
      assert action.page.snapshot =~ "Other page"

      assert {:ok, action} = Browser.go_back(browser)
      assert action.page.url == url <> "/plain"
    end
  end

  test "a page may show another site in a frame", ~M{browser} do
    assert {:ok, action} = Browser.navigate(browser, "/framed")
    assert action.page.snapshot =~ "Plain page"
    assert {:ok, action} = Browser.click(browser, ref(action, ~s(button "Log")))
    assert action.console_errors == ["Broken on purpose"]
  end

  test "each browser has a fresh profile and the same window", ~M{browser, url} do
    visits = "Visits 1, window 1280 x 800"
    assert {:ok, action} = Browser.navigate(browser, "/storage")
    assert action.page.snapshot =~ visits
    assert {:ok, action} = Browser.navigate(browser, "/storage")
    assert action.page.snapshot =~ "Visits 2"

    {:ok, other} = Browser.open(url, "13")
    assert {:ok, action} = Browser.navigate(other, "/storage")
    assert action.page.snapshot =~ visits
    assert Browser.close(other) == :ok
  end

  test "a target app that is not running is an error" do
    {:ok, browser} = Browser.open("http://localhost:1", "13")
    assert {:error, action} = Browser.navigate(browser, "/")
    assert action.error.reason == :failed
    assert Browser.close(browser) == :ok
  end

  describe "processes" do
    test "the sandbox is on, and closing leaves nothing running", ~M{browser} do
      {:ok, _action} = Browser.navigate(browser, "/plain")
      processes = browser_processes()
      assert Enum.any?(processes, fn {_pid, command} -> command =~ "--type=renderer" end)
      refute Enum.any?(processes, fn {_pid, command} -> command =~ "--no-sandbox" end)

      assert Browser.close(browser) == :ok
      assert running(processes) == []
    end

    test "the browser closes with the process that opened it", ~M{url} do
      others = browser_processes()
      test = self()

      {:ok, opener} =
        Task.start(fn ->
          {:ok, browser} = Browser.open(url, "13")
          send(test, {:browser, browser})
          Process.sleep(:infinity)
        end)

      assert_receive {:browser, browser}, 30_000
      processes = browser_processes() -- others
      refute processes == []
      monitor = Process.monitor(browser)
      Process.exit(opener, :kill)

      assert_receive {:DOWN, ^monitor, :process, _pid, _reason}, 30_000
      assert running(processes) == []
    end

    test "closing during an action ends it at once, and leaves nothing running",
         ~M{browser} do
      {:ok, action} = Browser.navigate(browser, "/plain")
      processes = browser_processes()
      ref = ref(action, ~s(button "Hang"))
      :ok = TestTargetApp.subscribe()
      clicking = Task.async(fn -> Browser.click(browser, ref) end)
      assert_receive :hanging, 15_000

      {time, :ok} = :timer.tc(fn -> Browser.close(browser) end, :millisecond)

      assert time < 10_000
      assert {:error, %{error: %{reason: :closed}}} = Task.await(clicking)
      assert running(processes) == []
    end

    test "a browser that crashes is an error", ~M{browser} do
      for {pid, command} <- browser_processes(), not (command =~ "run-driver") do
        System.cmd("kill", ["-9", pid], stderr_to_stdout: true, env: [])
      end

      assert {:error, action} = Browser.navigate(browser, "/")
      assert action.error.reason == :closed
    end
  end

  # Playwright and Chromium, but only those that this test run started.
  defp browser_processes do
    {table, 0} = System.cmd("ps", ["-axww", "-o", "pid=,ppid=,command="], env: [])

    rows =
      for line <- String.split(table, "\n", trim: true) do
        [pid, parent, command] = String.split(line, ~r/\s+/, parts: 3, trim: true)
        {pid, parent, command}
      end

    for {pid, command} <- children(System.pid(), Enum.group_by(rows, &elem(&1, 1))),
        command =~ "playwright",
        do: {pid, command}
  end

  defp children(parent, by_parent) do
    by_parent
    |> Map.get(parent, [])
    |> Enum.flat_map(fn {pid, _parent, command} ->
      [{pid, command} | children(pid, by_parent)]
    end)
  end

  defp running(processes) do
    Enum.filter(processes, fn {pid, _command} ->
      match?({_output, 0}, System.cmd("kill", ["-0", pid], stderr_to_stdout: true, env: []))
    end)
  end

  # The ref of the element that a snapshot describes with `description`.
  defp ref(action, description) do
    [_line, ref] =
      Regex.run(~r/- #{Regex.escape(description)}.*?\[ref=(\w+)\]/, action.page.snapshot)

    ref
  end

  defp png_size(<<137, "PNG", _::96, width::32, height::32, _rest::binary>>), do: {width, height}
end
