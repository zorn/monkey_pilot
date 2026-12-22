# Driving a Browser

Research for [issue 12](https://github.com/zorn/monkey_pilot/issues/12). Sources checked on 2026-12-22. "Probe" marks something I ran myself, described at the end.

## Recommendation

**Use `playwright_ex` 1.66 with Playwright's headless Chromium.** Elixir code keeps control of the browser, and the agent gets a small set of actions that we define. The library installs its own Node and browser at runtime, so the user needs neither, and it works inside an Elixir release (probe).

**Main risk: the library is very young in its current form.** Version 1.x is a [rewrite](https://github.com/ftes/playwright_ex/blob/main/CHANGELOG.md) whose first stable release came out on 2026-12-09, and [one person](https://github.com/ftes/playwright_ex/graphs/contributors) wrote most of it. Keep every call to it behind one MonkeyPilot module.

**Fallback: Playwright MCP.** It runs on the same Playwright engine and gives the agent a similar text view of the page. We would lose direct control of each step, but not the overall approach.

**Second risk: LiveView timing.** An agent that reads the page too early sees old content and may report a bug that is not there. No tool here handles this for us. The spike needs its own "wait for LiveView" step, described below.

## Comparison

| | `playwright_ex` | Playwright MCP | Playwright test agents | Direct CDP (`cdp_ex`) |
|---|---|---|---|---|
| Agent's view | Accessibility snapshot with element refs, screenshots | Same | Same family of MCP tools | Screenshots and HTML; we build the snapshot |
| Actions | By ref, role, label, or coordinate | By ref; coordinates are opt-in | Writes and runs test files | By CSS selector or text |
| Screenshots | Yes | Yes | Through Playwright Test | Yes |
| Video | Yes | Opt-in | Through Playwright Test | No helper |
| Traces | Yes | Opt-in | Through Playwright Test | No Playwright trace |
| Console | Yes | Yes | Through Playwright Test | Raw events only |
| Network errors | Yes | Yes | Through Playwright Test | Yes |
| Needs Node | Yes, installs its own | Yes, 20 or newer | Yes, plus a test project | No |
| Needs a browser | Downloads one | Downloads one, or uses Chrome | Downloads one | Uses installed Chrome |
| License | Apache-2.0 | Apache-2.0 | Apache-2.0 | MIT |
| Latest release | 1.66.0, 2026-12-21 | 0.0.88, 2026-12-17 | 1.66.1, 2026-12-17 | 0.15.0, 2026-12-22 |

Versions and licenses come from [Hex](https://hex.pm/packages/playwright_ex), [npm](https://www.npmjs.com/package/@playwright/mcp), and [Hex again for `cdp_ex`](https://hex.pm/packages/cdp_ex).

## The options

### `playwright_ex`

It is a [port of the official JavaScript client](https://github.com/ftes/playwright_ex#readme) that follows Playwright's version numbers.

- **Seeing and acting.** [`Page.aria_snapshot/2`](https://hexdocs.pm/playwright_ex/Playwright.Page.html#aria_snapshot/2) with `mode: :ai` returns text such as `button "Submit" [ref=e2]`. [`Page.get_by_ref/2`](https://hexdocs.pm/playwright_ex/Playwright.Page.html#get_by_ref/2) turns that ref into something to click.
- **Capture.** Its [feature list](https://github.com/ftes/playwright_ex/blob/main/guides/introduction/whats-ported.md) covers screenshots, video, traces, console messages, page errors, and network events. [`Screencast`](https://playwright.dev/docs/api/class-screencast) also streams JPEG frames, which could feed a live view of the run.
- **Dependency line.** Use `{:playwright, "~> 1.66.0", hex: :playwright_ex}`. The Hex package named `playwright` is a different library.

### Playwright MCP

[Playwright MCP](https://github.com/microsoft/playwright-mcp) is Microsoft's server that exposes the browser as agent tools. It suits an agent loop that already speaks MCP. For an Elixir loop, it adds a second protocol and makes our own waits and per-step screenshots harder to enforce. It also states that it is "**not** a security boundary."

### Playwright test agents

The [planner, generator, and healer](https://playwright.dev/docs/test-agents) are instructions and MCP tools for a coding agent such as Claude Code. They produce Playwright Test files. The healer skips a test when it believes the app is broken, while MonkeyPilot needs that reported. They are the wrong shape for a run, but the planner is worth studying for [issue 15](https://github.com/zorn/monkey_pilot/issues/15).

### Direct CDP

[`cdp_ex`](https://github.com/patrols/cdp_ex) is the best current Elixir client I found. It needs no Node, which makes the app much smaller. The cost is work: its source has no accessibility snapshot or video helper. Chrome's [accessibility tree and screencast commands](https://github.com/ChromeDevTools/devtools-protocol/blob/master/json/browser_protocol.json) are marked experimental. Revisit it if download size becomes a real problem.

## Fit with the agent loop

The [companion research](claude-access-and-agent-loop.md) recommends Anthropic's browser toolset, where [our code runs each action](https://platform.claude.com/docs/en/agents-and-tools/tool-use/browser-use-tool). `playwright_ex` covers what that toolset needs, with two details to handle:

- **Refs must stay stable.** Anthropic says not to renumber refs until the tab navigates. Playwright resolves refs against its latest snapshot, and an unchanged button went from `e8` to `e14` after LiveView updates (probe). We need our own ref mapping, or a clear "stale ref" error that makes the agent read the page again.
- **Console and network tools are off by default.** Record both for the report either way, and decide separately whether the agent sees them.

## LiveView

LiveView updates arrive over a WebSocket, so page load and network activity do not show when the page is ready.

- **Before the first action, wait for the connection.** The author of `playwright_ex` [warns](https://github.com/ftes/phoenix_test_playwright#liveview-not-connected) that an action taken before LiveView connects is lost. In the probe, LiveView was not connected when page load finished. Waiting for the `phx-connected` class fixed it.
- **After an action, wait for the server's reply.** LiveView keeps a [loading class](https://github.com/phoenixframework/phoenix_live_view/blob/v1.2.18/guides/client/syncing-changes.md#optimistic-uis-via-loading-classes), such as `phx-click-loading`, on the element until the server acknowledges the event. With a 1.5-second handler, the snapshot was still old 500 ms after the click. It was correct once the class cleared (probe).
- **Updates the server pushes later have no such signal.** The agent needs a plain "wait" action and a second look before it reports something missing.

Playwright MCP waits a fixed 500 ms after an action, then for any HTTP requests it saw. I read this in the `playwright-core` [1.66.1 package](https://www.npmjs.com/package/playwright-core/v/1.66.1) (`waitForCompletion`). I infer that it would miss a slow LiveView reply, but I did not run it.

In Flick, the ballot editor's [drag handle](https://github.com/zorn/flick/blob/main/lib/flick_web/live/ballots/editor_live.ex) is hidden from accessibility tools, but labeled "Move answer up/down" buttons do the same job. The agent can reorder answers without dragging.

## Shipping it in a Tauri app

**Download on first use.** The app would call [`Playwright.Driver.install/1` and `install_browsers/2`](https://hexdocs.pm/playwright_ex/Playwright.Driver.html), which do not need Mix. In the probe, a production release did this and then drove the browser.

| Piece | Size on disk (probe, Apple silicon) |
|---|---|
| Node | 141 MB |
| Playwright driver | 14 MB |
| Headless Chromium | 210 MB |
| FFmpeg, for video | 3 MB |

A visible browser window needs the full Chromium build, which is a separate download. An installed Chrome also works through [`:channel` or `:executable_path`](https://hexdocs.pm/playwright_ex/getting-started.html), but its version then varies by user.

**Bundling is possible but harder.** Tauri can copy [extra files](https://v2.tauri.app/develop/resources/) into the app. On macOS, the Node binary that the library installs carries the `get-task-allow` entitlement (probe), and Apple [rejects notarization](https://developer.apple.com/documentation/security/resolving-common-notarization-issues) for apps that include it. We would have to re-sign Node first.

**Turn on Chromium's sandbox.** Both [Playwright](https://playwright.dev/docs/api/class-browsertype#browser-type-launch-option-chromium-sandbox) and [`cdp_ex`](https://github.com/patrols/cdp_ex#installation) leave it off by default. The probe did not test it on.

A first-use download needs a progress screen, an offline message, and a repeat after each Playwright upgrade, because [each version needs its own browser build](https://playwright.dev/docs/browsers).

## What I could not verify

- **Behavior against Flick itself.** I did not run Flick. The probe used a small LiveView page.
- **A packaged, signed Tauri build.** I tested an Elixir release from a terminal on one Apple silicon Mac, not Windows, Linux, or a notarized app.
- **How quickly a stale ref fails.** Playwright's default action timeout is 30 seconds, so the spike should set a shorter one.
- **Clean shutdown.** The full probe did not exit after its last step, and I stopped it by hand. A smaller script without the LiveView server exited normally, so I suspect the test server, but I did not confirm it.
- **Long-run stability** of `playwright_ex` 1.x.

## The probe

I built a throwaway Elixir release outside this repo, with `playwright_ex` 1.66.0 and a one-page LiveView. It had a form, a button with a 1.5-second handler, and a message that arrived after 3 seconds. The script installed the driver and browser, read snapshots, clicked by ref, filled the form, and saved a screenshot, a trace, and a video. All of those steps succeeded.
