defmodule MonkeyPilot.BrowserTest do
  # The browser behind it is the fake one. `chromium_test.exs` drives the real one.
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.Browser
  alias MonkeyPilot.Captures

  setup do
    {:ok, browser} = Browser.open("http://localhost:4000", "12")
    on_exit(fn -> Browser.close(browser) end)
    ~M{browser}
  end

  test "an action's screenshots are saved as captures of the test run", ~M{browser} do
    assert {:ok, first} = Browser.navigate(browser, "/todos/new")
    assert {:ok, second} = Browser.fill(browser, "e4", "Buy bananas")

    assert first.before == "captures/12/001-before.png"
    assert first.after == "captures/12/001-after.png"
    assert second.before == "captures/12/002-before.png"
    assert {:ok, <<137, "PNG", _rest::binary>>} = Captures.read(second.after)
  end

  test "a screenshot that can't be saved is an error, with the page", ~M{browser} do
    {:ok, _path} = Captures.save("12", "001-before.png", "in the way")

    assert {:error, action} = Browser.navigate(browser, "/")
    assert action.error.reason == :capture_failed
    assert action.page.title == "To-dos"
  end

  test "a ref must be in the latest page snapshot", ~M{browser} do
    {:ok, home} = Browser.navigate(browser, "/")
    assert home.page.snapshot =~ ~s(link "New to-do" [ref=e3])
    assert {:ok, form} = Browser.click(browser, "e3")
    assert form.page.url == "http://localhost:4000/todos/new"

    assert {:error, action} = Browser.click(browser, "e3")
    assert action.error.reason == :unknown_ref
    assert action.page == form.page
  end

  test "only pages of the target app can be opened", ~M{browser} do
    for address <- [
          "https://example.com/",
          "//example.com",
          "http://localhost:4001/",
          "http://localhost:40001/",
          "https://localhost:4000/",
          "http://localhost:4000@example.com/",
          "file:///etc/hosts",
          "javascript:alert(1)",
          "not an address"
        ] do
      assert {:error, action} = Browser.navigate(browser, address)
      assert action.error.reason == :outside_target_app, "#{address} was opened"
    end

    for address <- ["", "/todos/new", "todos/new?a=1#b", "http://localhost:4000", "?q=http://x"] do
      assert {:ok, _action} = Browser.navigate(browser, address)
    end
  end

  test "a closed browser returns an error", ~M{browser} do
    assert Browser.close(browser) == :ok
    assert Browser.close(browser) == :ok
    assert {:error, action} = Browser.read(browser)
    assert action.error.reason == :closed
  end

  test "a target app needs a web address" do
    for url <- ["", "localhost:4000", "file:///etc", "http://", "http://a b"] do
      assert {:error, _message} = Browser.open(url, "13")
    end
  end
end
