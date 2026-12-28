# MonkeyPilot

**Automated QA for teams without a tester.**

MonkeyPilot is an open source QA tool: automated testers walk through your web or mobile app before each release, following test plans that you write in plain English. MonkeyPilot keeps the test plans for now, and moving them into your repo is a later goal.

MonkeyPilot is in early development. From source, it can run a test plan against a web app on your computer, with your own Claude Code. [Check a real walk](docs/real-walk.md) shows how.

## Run MonkeyPilot locally on macOS

MonkeyPilot is a Phoenix LiveView app that runs as a macOS desktop app inside a [Tauri](https://tauri.app/) shell. The same app also runs in a web browser, which is handy for quick UI work.

### Prerequisites

Install these once. The [Tauri prerequisites](https://tauri.app/start/prerequisites/) page has more detail.

1. **Xcode Command Line Tools**, which provide the compiler and the macOS SDK. Full Xcode is not needed for the desktop app.

   ```sh
   xcode-select --install
   ```

2. **Erlang and Elixir**, at the versions in `.tool-versions`. With [asdf](https://asdf-vm.com/) and its `erlang` and `elixir` plugins, run this from the project root:

   ```sh
   asdf install
   ```

3. **Rust**, through [rustup](https://rustup.rs/):

   ```sh
   curl --proto '=https' --tlsv1.2 https://sh.rustup.rs -sSf | sh
   ```

4. **The Tauri CLI**, which adds the `cargo tauri` command:

   ```sh
   cargo install tauri-cli --version "^2" --locked
   ```

### Set up the project

From the project root, fetch the Elixir dependencies and the asset tools:

```sh
mix setup
```

Run `mix setup` before the first desktop build. The desktop shell builds against a Rust crate that ships inside the `elixirkit` Elixir dependency.

### Launch the desktop app

From the project root:

```sh
cargo tauri dev
```

This starts the Phoenix server and opens a MonkeyPilot window once the server is ready. The first launch compiles the Rust dependencies and takes a few minutes. Later launches take seconds.

While it runs:

- Changes to Elixir code, templates, and CSS reload in the window, as they do in a browser.
- Server logs print in the terminal.
- Quitting the app (`⌘Q`) stops the Phoenix server and ends `cargo tauri dev`.

To run on a port other than 4140, set `PORT`. The server and the window both use it:

```sh
PORT=4141 cargo tauri dev
```

A second copy from the same checkout needs its own [data folder](#where-the-data-is) too:

```sh
PORT=4141 MONKEY_PILOT_DATA_DIR=/path/to/another/folder cargo tauri dev
```

### Where the data is

A copy run from source keeps its database and files in `data/` in its checkout, which Git ignores. Delete that folder while the app is stopped to start over. Set `MONKEY_PILOT_DATA_DIR` to use another folder.

Only one copy of MonkeyPilot can use a data folder at a time, and that includes `iex -S mix`. A second copy says so and does not start. A copy run from source never opens the installed app's folder. MonkeyPilot also refuses a folder that a newer version has used, for example after you switch to an older branch.

### Run the checks

Before you commit, run the same checks CI runs:

```sh
mix precommit
```

Besides the Mix checks, it lints the GitHub workflows with actionlint, scans for secrets with Betterleaks, and checks the Rust shell with cargo. Install the two extra tools once. actionlint comes from Homebrew:

```sh
brew install actionlint
```

Betterleaks must be version 1.10.1, the version CI pins. Homebrew now installs Betterleaks 2, which drops the flags `precommit` uses, so install the 1.10.1 release binary instead. On Apple silicon:

```sh
curl -fsSLO https://github.com/betterleaks/betterleaks/releases/download/v1.10.1/betterleaks_1.10.1_darwin_arm64.tar.gz
echo "ca91eb3b006f15478411f235b5e2712fb15cea74f6701ebadc2364efe0af1403  betterleaks_1.10.1_darwin_arm64.tar.gz" | shasum -a 256 --check
tar -xzf betterleaks_1.10.1_darwin_arm64.tar.gz betterleaks
mkdir -p ~/.local/bin && mv betterleaks ~/.local/bin/
```

Make sure `~/.local/bin` is on your `PATH`, and run `betterleaks version` to confirm it prints `1.10.1`. If Homebrew already installed 1.10.1 for you, run `brew pin betterleaks` instead, so `brew upgrade` leaves it alone.

### Run it in a browser instead

From the project root:

```sh
iex -S mix phx.server
```

Then visit [`localhost:4140`](http://localhost:4140). In a [parallel worktree](#parallel-worktrees-optional), use the port that the server prints when it starts.

### Browse the components

The app's screens are built from Joystick, its component library. In development, [Phoenix Storybook](https://github.com/phenixdigital/phoenix_storybook) shows each component at [`localhost:4140/storybook`](http://localhost:4140/storybook).

### Take a screenshot

With the app running, `bin/screenshot` saves a picture of a page:

```sh
bin/screenshot http://localhost:4140 /tmp/home.png
```

It needs [Node](https://nodejs.org/) 22.7 or later, and Chromium or Google Chrome. Nothing else in the project needs either one.

### Connect a coding agent

In development, the app includes [Tidewave](https://github.com/tidewave-ai/tidewave_phoenix), an open source MCP server that lets a coding agent evaluate code in the running app, read its logs, and look up docs. You don't need a Tidewave subscription.

The repo's `.mcp.json` sets it up for Claude Code:

1. Run `mix setup` if you haven't yet. The connection runs through a Mix task, `mix tidewave.proxy`, so the dependencies must be installed.
2. Start the app with `cargo tauri dev` or `mix phx.server`.
3. Start Claude Code from the project root, and approve the `tidewave` server when it asks.
4. Run `/mcp` and check that `tidewave` is connected. A connected status only shows that the proxy started. To test the whole path, ask Claude to read the app's logs.

The agent sends the app's port with each call. If you set `PORT` yourself, tell the agent which port you used. In a [parallel worktree](#parallel-worktrees-optional), the agent reads the port from `.env.worktree`.

Tidewave can run any code on your machine, and it has no login. It accepts only local requests, but any program on your machine can use it. The shared `.claude/settings.json` leaves `project_eval` out of its `allow` list, because that tool can run commands that your other permission rules would block. Claude Code asks before each call in its default permission mode, and auto mode reviews each call instead. Tidewave is a dev-only dependency and is never part of a release build.

### Parallel worktrees (optional)

MonkeyPilot is set up for [worktrunk](https://worktrunk.dev) (`wt`), which creates git worktrees so that several copies of the app, or several coding agents, can run side by side. Nothing else here depends on it. A normal checkout keeps port 4140.

A worktree made with `wt` and the hooks from [zorn/dotfiles](https://github.com/zorn/dotfiles) gets its own copy of `_build` and `deps`, and its own port. The port is in the worktree's `.env.worktree`, which `config/runtime.exs` reads in development. A `PORT` set in the shell still wins. The desktop app and the browser version both use it.

The Rust build is not copied, so the first `cargo tauri dev` or `mix precommit` in a worktree compiles the Rust dependencies again.

[The worktree runbook](https://github.com/zorn/dotfiles/blob/main/worktrunk/README.md) covers setup, daily use, and removal.

### Build a standalone app bundle

To try a release build, which bundles its own Erlang runtime and needs no `mix`:

```sh
cargo tauri build
```

The app lands at `tauri/target/release/bundle/macos/MonkeyPilot.app`. To launch it with its logs in the terminal (this works in bash, zsh, and fish):

```sh
open -W --stdout $(tty) --stderr $(tty) tauri/target/release/bundle/macos/MonkeyPilot.app
```

It keeps its data in `~/Library/Application Support/MonkeyPilot Dev`, apart from an installed release.

The bundle is not signed or notarized, so it is for trying a release build on your own Mac, not for sharing.
