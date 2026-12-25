defmodule AgentWalk.Browser do
  @moduledoc """
  PROTOTYPE. The one module that talks to `playwright_ex`.

  Every action: scroll to the target, screenshot, act, wait for LiveView,
  screenshot, and append the action's data to `actions.jsonl`.
  """
  use GenServer

  alias Playwright.{Browser, BrowserContext, BrowserType, ConsoleMessage, Locator}
  alias Playwright.{Keyboard, Page, Request, Response, Video}

  @viewport %{width: 1280, height: 800}
  @action_timeout 5_000
  @settle_timeout 6_000

  # Records where the pointer really was, to compare with the target's box.
  # sessionStorage survives a page load that the click itself causes.
  @pointer_script """
  addEventListener('pointerdown', e => {
    try { sessionStorage.setItem('__walk_pointer', JSON.stringify({x: e.clientX, y: e.clientY})) } catch (_) {}
  }, true)
  """

  @settled """
  () => {
    if (document.readyState !== 'complete') return false;
    const root = document.querySelector('[data-phx-main]');
    if (!root) return true;
    if (!root.classList.contains('phx-connected')) return false;
    return !document.querySelector(
      '.phx-click-loading,.phx-change-loading,.phx-submit-loading,.phx-keydown-loading,.phx-keyup-loading,.phx-blur-loading,.phx-focus-loading');
  }
  """

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  def call(action), do: GenServer.call(__MODULE__, action, 60_000)

  @impl GenServer
  def init(opts) do
    dir = Keyword.fetch!(opts, :dir)
    File.mkdir_p!(Path.join(dir, "shots"))

    browser =
      BrowserType.launch!(Playwright.chromium(Playwright.instance()), chromium_sandbox: true)

    context =
      Browser.new_context!(browser,
        viewport: @viewport,
        record_video: %{dir: Path.join(dir, "video"), size: @viewport}
      )

    BrowserContext.set_default_timeout(context, @action_timeout)
    page = BrowserContext.new_page!(context)
    Page.add_init_script!(page, %{content: @pointer_script})
    me = self()

    Page.on(page, :console, fn m ->
      if ConsoleMessage.type(m) in ["error", "warning", :error, :warning],
        do: send(me, {:event, "console_#{ConsoleMessage.type(m)}", ConsoleMessage.text(m)})
    end)

    Page.on(page, :page_error, fn e -> send(me, {:event, "page_error", Exception.message(e)}) end)

    Page.on(page, :request_failed, fn r ->
      send(me, {:event, "request_failed", "#{Request.method(r)} #{Request.url(r)}"})
    end)

    Page.on(page, :response, fn r ->
      if Response.status(r) >= 400,
        do: send(me, {:event, "http_error", "#{Response.status(r)} #{Response.url(r)}"})
    end)

    {:ok,
     %{
       browser: browser,
       context: context,
       page: page,
       dir: dir,
       base: opts[:base],
       n: 0,
       step: nil
     }}
  end

  @impl GenServer
  def handle_info({:event, kind, text}, state) do
    log(state, "events.jsonl", %{kind: kind, text: text, step: state.step, after_action: state.n})
    {:noreply, state}
  end

  def handle_info(_other, state), do: {:noreply, state}

  @impl GenServer
  def handle_call({:step, step}, _from, state), do: {:reply, :ok, %{state | step: step}}
  def handle_call(:url, _from, state), do: {:reply, Page.url(state.page), state}
  def handle_call(:read, _from, state), do: {:reply, view(state), state}

  def handle_call(:screenshot, _from, state),
    do: {:reply, {:image, Page.screenshot!(state.page, type: :jpeg, quality: 70)}, state}

  def handle_call({:wait, seconds}, _from, state) do
    Process.sleep(round(min(seconds, 10) * 1000))
    {:reply, view(state), state}
  end

  def handle_call({:navigate, target}, _from, state) do
    url = state.base |> URI.merge(target) |> URI.to_string()

    if URI.parse(url).authority == URI.parse(state.base).authority do
      act(state, "navigate", nil, %{url: url}, fn -> Page.goto(state.page, url) end)
    else
      {:reply, {:error, "Only pages on #{state.base} are allowed."}, state}
    end
  end

  def handle_call(:back, _from, state),
    do: act(state, "back", nil, %{}, fn -> Page.go_back(state.page) end)

  def handle_call({:click, ref}, _from, state) do
    target = Page.get_by_ref(state.page, ref)
    act(state, "click", target, %{ref: ref}, fn -> Locator.click(target) end)
  end

  def handle_call({:fill, ref, text}, _from, state) do
    target = Page.get_by_ref(state.page, ref)
    act(state, "fill", target, %{ref: ref, text: text}, fn -> Locator.fill(target, text) end)
  end

  def handle_call({:select, ref, value}, _from, state) do
    target = Page.get_by_ref(state.page, ref)

    act(state, "select", target, %{ref: ref, text: value}, fn ->
      Locator.select_option(target, value)
    end)
  end

  def handle_call({:press, key}, _from, state),
    do:
      act(state, "press", nil, %{key: key}, fn ->
        Keyboard.press(Page.keyboard(state.page), key)
      end)

  def handle_call(:close, _from, state) do
    video = Page.video(state.page)
    BrowserContext.close!(state.context)
    path = if video, do: Video.path!(video)
    Browser.close!(state.browser)
    {:stop, :normal, path, state}
  end

  defp act(state, kind, target, data, fun) do
    n = state.n + 1
    started = System.monotonic_time(:millisecond)
    if target, do: Locator.scroll_into_view_if_needed(target, timeout: 2_000)

    box =
      case target && Locator.bounding_box(target, timeout: 2_000) do
        {:ok, %{} = box} -> box
        _ -> nil
      end

    before_ms = shot(state, n, "before")
    Page.evaluate(state.page, "() => sessionStorage.removeItem('__walk_pointer')")
    acted = System.monotonic_time(:millisecond)
    result = fun.()
    act_ms = System.monotonic_time(:millisecond) - acted
    settled? = settle(state.page)
    settle_ms = System.monotonic_time(:millisecond) - acted - act_ms

    pointer =
      case Page.evaluate(state.page, "() => sessionStorage.getItem('__walk_pointer')") do
        {:ok, json} when is_binary(json) -> Jason.decode!(json)
        _ -> nil
      end

    after_ms = shot(state, n, "after")
    error = with {:error, e} <- result, do: e |> Exception.message() |> String.slice(0, 600)
    error = if is_binary(error), do: error

    log(
      state,
      "actions.jsonl",
      Map.merge(data, %{
        n: n,
        step: state.step,
        kind: kind,
        box: box,
        pointer: pointer,
        error: error,
        settled: settled?,
        act_ms: act_ms,
        settle_ms: settle_ms,
        shots_ms: before_ms + after_ms,
        total_ms: System.monotonic_time(:millisecond) - started,
        url: Page.url(state.page)
      })
    )

    state = %{state | n: n}

    reply =
      if error,
        do: {:error, "The action did not happen: #{error}\n\nCurrent page:\n" <> view(state)},
        else: view(state)

    {:reply, reply, state}
  end

  # LiveView clears its loading class just before a redirect starts, so one
  # settled reading is not enough. Ask for two in a row on the same URL.
  defp settle(page, tries \\ 6) do
    case Page.wait_for_function(page, @settled, nil, timeout: @settle_timeout) do
      {:ok, _} ->
        url = Page.url(page)
        Process.sleep(120)

        still? = match?({:ok, true}, Page.evaluate(page, "(#{@settled})()"))

        cond do
          still? and Page.url(page) == url -> true
          tries == 0 -> false
          true -> settle(page, tries - 1)
        end

      _ ->
        false
    end
  end

  defp view(state) do
    title =
      case Page.title(state.page) do
        {:ok, t} -> t
        _ -> "?"
      end

    snapshot =
      case Page.aria_snapshot(state.page, mode: :ai) do
        {:ok, s} -> s
        {:error, e} -> "(could not read the page: #{Exception.message(e)})"
      end

    "URL: #{Page.url(state.page)}\nTitle: #{title}\n\n#{snapshot}"
  end

  defp shot(state, n, label) do
    t = System.monotonic_time(:millisecond)
    name = "#{String.pad_leading(to_string(n), 3, "0")}-#{label}.png"
    Page.screenshot(state.page, path: Path.join([state.dir, "shots", name]))
    System.monotonic_time(:millisecond) - t
  end

  defp log(state, file, map) do
    line = Jason.encode!(Map.put(map, :at, DateTime.utc_now()))
    File.write!(Path.join(state.dir, file), [line, "\n"], [:append])
  end
end
