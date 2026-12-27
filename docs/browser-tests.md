# Browser Tests

One test suite drives the real browser. It checks that MonkeyPilot can install Chromium, act on a small LiveView app, and save what it saw. It is not part of `mix precommit` or CI, because it needs a large download and takes about a minute. Every other test uses `MonkeyPilot.Browser.Fake`.

## Run the suite

```console
mix test --only browser
```

The first run downloads about 370 MB, and later runs use the same files. Run the suite after a change to `MonkeyPilot.Browser` or its modules, and after an upgrade of `playwright_ex`.

The tests are in `test/monkey_pilot/browser/chromium_test.exs`. The app that they test is `MonkeyPilot.TestTargetApp`, in `test/support/`, and it runs on a free port of its own.

## Where the browser lives

MonkeyPilot keeps Playwright and its browser in its own folder inside the platform's cache folder, such as `~/Library/Caches/MonkeyPilot/playwright` on macOS. Each Playwright version has a folder there. MonkeyPilot never uses Playwright's shared cache, because an install there can delete the browsers of other programs.

An upgrade of Playwright downloads a new browser and leaves the old version's folder behind. You can delete that folder at any time.

## Check for leftovers

The suite checks that closing a browser stops all of its processes. To check by hand, run this when no copy of MonkeyPilot has a browser open. It prints nothing when all is well:

```console
pgrep -fl MonkeyPilot/playwright
```
