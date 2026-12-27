# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# Everything that calls Playwright is in this one module, by design.
defmodule MonkeyPilot.Browser.Chromium do
  @moduledoc """
  The real browser: headless Chromium, driven by Playwright. This is the only code
  that calls `playwright_ex`.

  It is installed in MonkeyPilot's own cache folder, with each Playwright version
  apart from the others. An install in Playwright's shared cache could delete the
  browsers of other programs. See [ADR 0005](0005-one-data-folder.md).

  Each open browser has its own Playwright process, so stopping that process stops
  everything that belongs to the browser.
  """

  @behaviour MonkeyPilot.Browser

  alias MonkeyPilot.Browser.Action
  alias MonkeyPilot.Browser.Address
  alias MonkeyPilot.Browser.Page, as: PageText
  alias Playwright.Browser
  alias Playwright.BrowserContext
  alias Playwright.BrowserType
  alias Playwright.ConsoleMessage
  alias Playwright.Dialog
  alias Playwright.Driver
  alias Playwright.Frame
  alias Playwright.Keyboard
  alias Playwright.Locator
  alias Playwright.Page
  alias Playwright.Request
  alias Playwright.Response
  alias Playwright.Route

  @enforce_keys [:url, :supervisor, :browser, :context, :page, :events]
  defstruct @enforce_keys

  # Headless Chromium, and FFmpeg, which a later step needs to record videos.
  @downloads ["chromium-headless-shell", "ffmpeg"]
  @download_folders ["chromium_headless_shell-", "ffmpeg-"]

  # An element that is covered or gone fails after this long.
  @action_ms 5_000
  @navigation_ms 10_000
  @settle_ms 6_000
  # Between the two times that a page must be settled.
  @settle_pause_ms 120
  @stop_ms 5_000

  # Pages without LiveView have no `data-phx-session`, so only the first line counts.
  @settled """
  () => {
    if (document.readyState !== 'complete') return false;
    const views = Array.from(document.querySelectorAll('[data-phx-session]'));
    if (!views.every(view => view.classList.contains('phx-connected'))) return false;
    return !document.querySelector(
      '.phx-click-loading, .phx-change-loading, .phx-submit-loading, .phx-keydown-loading, ' +
      '.phx-keyup-loading, .phx-blur-loading, .phx-focus-loading');
  }
  """

  # Reports where a click lands. It leaves nothing in the page's own storage.
  @report_pointer """
  if (window === window.top) {
    const report = window.__monkeyPilotPointer;
    addEventListener('pointerdown', event => report(event.clientX, event.clientY), true);
  }
  """

  ## Installing

  @impl MonkeyPilot.Browser
  def installed? do
    Driver.installed?(driver_options()) and Enum.all?(@download_folders, &downloaded?/1)
  end

  # Playwright writes the marker last, so half a download does not count.
  defp downloaded?(prefix) do
    folders =
      case File.ls(browsers_folder()) do
        {:ok, folders} -> folders
        {:error, _reason} -> []
      end

    Enum.any?(folders, fn folder ->
      String.starts_with?(folder, prefix) and
        File.exists?(Path.join([browsers_folder(), folder, "INSTALLATION_COMPLETE"]))
    end)
  end

  @impl MonkeyPilot.Browser
  def install(on_progress) do
    if installed?(), do: :ok, else: download(on_progress)
  end

  defp download(on_progress) do
    _ = on_progress.(%{item: "Playwright", percent: 0})
    :ok = Driver.install(driver_options())
    _ = on_progress.(%{item: "Playwright", percent: 100})
    download_browser(on_progress)
  rescue
    error -> {:error, "MonkeyPilot can't download its browser. #{Exception.message(error)}"}
  end

  defp download_browser(on_progress) do
    {program, arguments} = Driver.executable(driver_options())

    port =
      Port.open({:spawn_executable, program}, [
        :binary,
        :exit_status,
        :stderr_to_stdout,
        args: Enum.concat([arguments, ["install"], @downloads]),
        env:
          Enum.map(environment(), fn {name, value} -> {to_charlist(name), to_charlist(value)} end)
      ])

    follow_download(port, on_progress, %{item: "Chromium", output: ""})
  end

  # Playwright prints which item it downloads, and then lines such as "| 40% of 95 MiB".
  defp follow_download(port, on_progress, download) do
    receive do
      {^port, {:data, data}} ->
        item =
          case Regex.run(~r/Downloading (.+?) (?:v?\d|\(|from)/, data) do
            [_line, item] -> item
            nil -> download.item
          end

        _ =
          with [_ | _] = percents <- Regex.scan(~r/(\d+)% of/, data) do
            [_text, percent] = List.last(percents)
            on_progress.(%{item: item, percent: String.to_integer(percent)})
          end

        output = String.slice(download.output <> data, -1_000, 1_000)
        follow_download(port, on_progress, %{item: item, output: output})

      {^port, {:exit_status, 0}} ->
        :ok

      {^port, {:exit_status, _status}} ->
        {:error, "MonkeyPilot can't download its browser. #{readable(download.output)}"}
    end
  end

  # Playwright adds a folder for its version to its own files, but not to the browsers.
  defp driver_options, do: [cache_dir: cache_folder()]
  defp browsers_folder, do: Path.join([cache_folder(), Driver.version(), "browsers"])
  defp environment, do: [{"PLAYWRIGHT_BROWSERS_PATH", browsers_folder()}]

  defp cache_folder do
    :user_cache |> :filename.basedir("MonkeyPilot") |> to_string() |> Path.join("playwright")
  end

  ## Starting and stopping

  @impl MonkeyPilot.Browser
  def start(url) do
    if installed?(), do: launch(url), else: {:error, "MonkeyPilot's browser is not installed."}
  end

  # An atom is never freed, but each test run makes only one name.
  # sobelow_skip ["DOS.ModuleConcat"]
  defp launch(url) do
    # Playwright logs every step at the debug level.
    :ok = Logger.put_application_level(:playwright, :info)

    # credo:disable-for-next-line Credo.Check.Warning.UnsafeToAtom
    name = Module.concat(__MODULE__, "Playwright#{System.unique_integer([:positive])}")

    case Playwright.Supervisor.start_link([name: name, env: environment()] ++ driver_options()) do
      {:ok, supervisor} ->
        try do
          {:ok, open_page(url, name, supervisor)}
        rescue
          error ->
            :ok = stop_supervisor(supervisor)
            {:error, "The browser did not start. #{readable(error)}"}
        end

      {:error, reason} ->
        {:error, "The browser did not start. #{inspect(reason)}"}
    end
  end

  defp open_page(url, name, supervisor) do
    browser =
      name
      |> Playwright.instance()
      |> Playwright.chromium()
      |> BrowserType.launch!(chromium_sandbox: true, timeout: 30_000)

    # A new context is a new profile. A service worker could fetch pages unseen.
    context =
      Browser.new_context!(browser,
        viewport: MonkeyPilot.Browser.viewport(),
        service_workers: :block
      )

    :ok = BrowserContext.set_default_timeout(context, @action_ms)

    {:ok, events} = Agent.start_link(fn -> [] end)
    record = fn event -> Agent.update(events, &[event | &1]) end

    _ =
      BrowserContext.expose_function!(context, "__monkeyPilotPointer", fn x, y ->
        _ = record.({:pointer, %{x: x, y: y}})
        nil
      end)

    _ = BrowserContext.add_init_script!(context, %{content: @report_pointer})
    _ = BrowserContext.route!(context, Address.outside(url), &stay_inside(&1, record))

    page = BrowserContext.new_page!(context)
    :ok = listen(page, context, record)

    %__MODULE__{
      url: url,
      supervisor: supervisor,
      browser: browser,
      context: context,
      page: page,
      events: events
    }
  end

  # Only requests outside the target app come here. Its pages may still load fonts and
  # scripts from elsewhere, and show another site in a frame.
  defp stay_inside(route, record) do
    request = Route.request(route)

    if Request.is_navigation_request(request) and main_frame?(request) do
      _ = record.({:left, Request.url(request)})
      # With this code, the browser keeps the page that it has.
      Route.abort(route, "aborted")
    else
      Route.continue(route)
    end
  end

  # A new tab asks for its page before its frame exists, and then this raises.
  defp main_frame?(request) do
    request |> Request.frame() |> Frame.parent_frame() |> is_nil()
  rescue
    _error -> true
  end

  defp listen(page, context, record) do
    _ =
      Page.on(page, :console, fn message ->
        if ConsoleMessage.type(message) == "error",
          do: record.({:console_error, ConsoleMessage.text(message)})
      end)

    _ = Page.on(page, :page_error, &record.({:page_error, Exception.message(&1)}))

    _ =
      Page.on(page, :request_failed, fn request ->
        failure = Request.failure(request)

        record.(
          {:failed_request,
           "#{Request.method(request)} #{Request.url(request)}: #{failure && failure.errorText}"}
        )
      end)

    _ =
      Page.on(page, :response, fn response ->
        if Response.status(response) >= 400 do
          request = Response.request(response)

          record.(
            {:failed_request,
             "#{Request.method(request)} #{Response.url(response)}: #{Response.status(response)}"}
          )
        end
      end)

    # Without this, the browser cancels every "Are you sure?".
    _ =
      Page.on(page, :dialog, fn dialog ->
        _ = record.({:dialog, Dialog.message(dialog)})
        Dialog.accept(dialog)
      end)

    _ = BrowserContext.on(context, :page, &record.({:new_tab, &1}))
    :ok
  end

  @impl MonkeyPilot.Browser
  def stop(%__MODULE__{} = state) do
    # A page that hangs could hold this up. Stopping Playwright then ends the browser.
    task = Task.async(fn -> Browser.close(state.browser) end)
    _ = Task.yield(task, @stop_ms) || Task.shutdown(task, :brutal_kill)
    :ok = stop_supervisor(state.supervisor)
    Agent.stop(state.events)
  catch
    :exit, _reason -> :ok
  end

  defp stop_supervisor(supervisor) do
    Supervisor.stop(supervisor)
  catch
    :exit, _reason -> :ok
  end

  ## Performing actions

  @impl MonkeyPilot.Browser
  def perform(%__MODULE__{} = state, :read), do: {look(state, %Action{type: :read}), %{}}

  def perform(%__MODULE__{} = state, :screenshot) do
    action = look(state, %Action{type: :screenshot})

    # A JPEG is smaller than a PNG, and the persona's model reads it as well.
    case Page.screenshot(state.page, type: :jpeg, quality: 70, scale: :css) do
      {:ok, image} -> {%{action | image: image}, %{}}
      {:error, error} -> {fail(action, error), %{}}
    end
  end

  def perform(%__MODULE__{} = state, {:navigate, url}) do
    act(state, %Action{type: :navigate, text: url}, fn ->
      Page.goto(state.page, url, timeout: @navigation_ms)
    end)
  end

  def perform(%__MODULE__{} = state, :go_back) do
    url = Page.url(state.page)

    act(state, %Action{type: :go_back}, fn ->
      with {:ok, nil} <- Page.go_back(state.page, timeout: @navigation_ms),
           ^url <- Page.url(state.page) do
        {:error, "There is no page to go back to."}
      else
        {:error, error} -> {:error, error}
        _went_back -> :ok
      end
    end)
  end

  def perform(%__MODULE__{} = state, {:click, ref}),
    do: act_on(state, ref, %Action{type: :click}, &Locator.click/1)

  def perform(%__MODULE__{} = state, {:fill, ref, text}),
    do: act_on(state, ref, %Action{type: :fill, text: text}, &Locator.fill(&1, text))

  def perform(%__MODULE__{} = state, {:select_option, ref, option}) do
    action = %Action{type: :select_option, text: option}
    act_on(state, ref, action, &Locator.select_option(&1, option))
  end

  def perform(%__MODULE__{} = state, {:press_key, key}) do
    act(state, %Action{type: :press_key, text: key}, fn ->
      state.page |> Page.keyboard() |> Keyboard.press(key)
    end)
  end

  def perform(%__MODULE__{} = state, {:wait, milliseconds}),
    do: act(state, %Action{type: :wait}, fn -> Process.sleep(milliseconds) end)

  # Scrolls first, so that both screenshots show the element, at the box's position.
  defp act_on(state, ref, action, function) do
    element = Page.get_by_ref(state.page, ref)

    with :ok <- Locator.scroll_into_view_if_needed(element),
         {:ok, %{} = box} <- Locator.bounding_box(element) do
      box = Map.new([:x, :y, :width, :height], &{&1, Map.get(box, &1)})
      act(state, %{action | box: box}, fn -> function.(element) end)
    else
      {:ok, _no_box} -> act(state, action, fn -> {:error, "The element is not visible."} end)
      {:error, error} -> act(state, action, fn -> {:error, error} end)
    end
  end

  defp act(state, action, function) do
    before = screenshot(state)
    url = Page.url(state.page)
    result = function.()
    settled? = settle(state.page)

    # The browser has one tab, so a page that opens in a new one is shown in this one.
    events = take_events(state)
    settled? = follow_new_tab(state, events) and settled?
    events = events ++ take_events(state)

    action =
      %{action | settled?: settled?}
      |> add(events)
      |> check_result(result)
      |> check_address(state, events, url)

    later = screenshot(state)

    screenshots =
      for {moment, {:ok, image}} <- [before: before, after: later], do: {moment, image}

    action =
      if length(screenshots) < 2 and action.error == nil,
        do: Action.fail(action, :capture_failed, "The browser could not take a screenshot."),
        else: action

    {look(state, action), Map.new(screenshots)}
  end

  defp check_result(action, {:error, message}) when is_binary(message),
    do: Action.fail(action, :failed, message)

  defp check_result(action, {:error, error}), do: fail(action, error)
  defp check_result(action, _done), do: action

  # The route stops a link to another site. A redirect to one gets past it, and so does
  # going back to the blank page that every browser starts with.
  defp check_address(action, state, events, url_before) do
    url = Page.url(state.page)
    left = List.keyfind(events, :left, 0)

    cond do
      left ->
        {:left, address} = left
        outside(action, address)

      Address.inside?(state.url, url) or url == url_before ->
        action

      String.starts_with?(url, "chrome-error:") ->
        message = "The page did not load. The target app may have stopped."
        if action.error, do: action, else: Action.fail(action, :failed, message)

      true ->
        _ = Page.goto(state.page, url_before, timeout: @navigation_ms)
        _ = settle(state.page)

        if url == "about:blank",
          do: Action.fail(action, :failed, "There is no page to go back to."),
          else: outside(action, url)
    end
  end

  defp outside(action, address) do
    message = "This leads to #{address}, outside the target app, so the browser did not go there."
    Action.fail(action, :outside_target_app, message)
  end

  defp follow_new_tab(state, events) do
    tabs = for {:new_tab, tab} <- events, do: tab

    addresses =
      Enum.map(tabs, fn tab ->
        _ = Page.wait_for_load_state(tab, :domcontentloaded)
        address = Page.url(tab)
        _ = Page.close(tab)
        address
      end)

    case Enum.find(addresses, &Address.inside?(state.url, &1)) do
      nil ->
        true

      address ->
        _ = Page.goto(state.page, address, timeout: @navigation_ms)
        settle(state.page)
    end
  end

  # LiveView clears its loading class just before a redirect starts, so the page must
  # be settled twice in a row at the same address.
  defp settle(page), do: settle(page, now() + @settle_ms)

  defp settle(page, deadline) do
    cond do
      settled_twice?(page, deadline) -> true
      Page.is_closed(page) or now() >= deadline -> false
      true -> settle(page, deadline)
    end
  end

  defp settled_twice?(page, deadline) do
    with {:ok, _handle} <-
           Page.wait_for_function(page, @settled, nil, timeout: max(deadline - now(), 1)),
         url = Page.url(page),
         :ok <- Process.sleep(@settle_pause_ms),
         {:ok, true} <- Page.evaluate(page, @settled) do
      Page.url(page) == url
    else
      _not_yet -> false
    end
  end

  defp now, do: System.monotonic_time(:millisecond)

  defp screenshot(state), do: Page.screenshot(state.page, type: :png, scale: :css)

  # Adds a fresh snapshot, and what happened since the last one.
  defp look(state, action) do
    action =
      with {:ok, title} <- Page.title(state.page),
           {:ok, snapshot} <- Page.aria_snapshot(state.page, mode: :ai) do
        page = %PageText{url: Page.url(state.page), title: title, snapshot: snapshot}
        %{action | page: page}
      else
        {:error, error} -> if action.error, do: action, else: fail(action, error)
      end

    add(action, take_events(state))
  end

  defp take_events(state), do: Agent.get_and_update(state.events, &{Enum.reverse(&1), []})

  defp add(action, events) do
    pointers = for {:pointer, pointer} <- events, do: pointer

    %{
      action
      | pointer: List.last(pointers) || action.pointer,
        dialogs: action.dialogs ++ for({:dialog, message} <- events, do: message),
        page_errors: add(action.page_errors, events, :page_error),
        console_errors: add(action.console_errors, events, :console_error),
        failed_requests: add(action.failed_requests, events, :failed_request)
    }
  end

  defp add(texts, events, kind) do
    new = for {^kind, text} <- events, not harmless?(kind, text), do: text
    Enum.uniq(texts ++ new)
  end

  # Chromium repeats each failed request in the console.
  defp harmless?(:console_error, "Failed to load resource:" <> _rest), do: true
  # Phoenix reloads pages in development, and its socket drops when a page closes.
  defp harmless?(:console_error, text), do: text =~ "/phoenix/live_reload/socket"
  # The browser cancels what a page still loads when it leaves that page.
  defp harmless?(:failed_request, text),
    do: text =~ "net::ERR_ABORTED" or text =~ "/favicon.ico"

  defp harmless?(:page_error, _text), do: false

  defp fail(action, %Playwright.TargetClosedError{}),
    do: Action.fail(action, :closed, "The browser stopped.")

  defp fail(action, error), do: Action.fail(action, :failed, readable(error))

  # Playwright colors its messages for a terminal, and adds a long log of its steps.
  defp readable(error) when is_exception(error), do: error |> Exception.message() |> readable()

  defp readable(text),
    do: text |> String.replace(~r/\e\[[0-9;]*m/, "") |> String.slice(0, 600) |> String.trim()
end
