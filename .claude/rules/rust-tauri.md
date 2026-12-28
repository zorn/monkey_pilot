---
paths:
  - "tauri/**"
---

# Tauri and Rust

MonkeyPilot uses [Tauri v2](https://tauri.app/) to package the Phoenix LiveView app as a desktop application. Tauri is a thin native shell: it starts the Phoenix server as a child process and opens a WebView window on it. Why the app is shaped this way: [ADR 0001](../../docs/adr/0001-desktop-first-tauri-shell.md). This file is adapted from LocalCents's rule of the same name.

## How it works

1. Rust creates an `elixirkit::PubSub` listener on a random TCP port.
2. Rust starts the Elixir process (see dev and release below) and passes the PubSub URL in the `ELIXIRKIT_PUBSUB` environment variable.
3. Once the endpoint is up, `MonkeyPilot.Application` sends `"ready:<port>"`, with the port Phoenix listens on, on the `"messages"` PubSub topic.
4. Rust responds with `create_window()`, which opens the `main` WebView window on `http://127.0.0.1:<port>`. Only `config/runtime.exs` decides the port. The shell never works it out itself. A worktree on another port therefore opens its own app.
5. When the app can't use its data folder, it sends `"refused:<reason>"` instead and stops. Rust then shows the reason in a native dialog and exits.
6. When the user chooses a folder, `MonkeyPilotWeb.FolderPicker` sends `"pick_folder:<request>"`. Rust shows the native folder picker and answers `"<request>:<path>"` on the `"folder_picker"` topic, with an empty path when the user cancels.
7. When the shell exits, `ElixirKit.PubSub`'s `on_exit` stops the Elixir app with it.

The UI is entirely Phoenix LiveView. Tauri adds nothing but the native window, that dialog, and the folder picker.

## ElixirKit

`elixirkit` is a Mix dependency that ships a Rust crate at `deps/elixirkit/elixirkit_rs`, so `mix deps.get` must run before any `cargo` command. It provides two things:

- **`PubSub`**: a TCP bridge. Rust listens, and Elixir connects and sends messages. This is the only channel between Rust and Elixir.
- **Command helpers**: `elixirkit::mix(task, args)` builds a `mix` command, and `elixirkit::release(dir, name)` builds a command that runs an Elixir release.

Do not add another channel, such as Tauri commands or a custom socket, without a strong reason. The PubSub bridge is the intended extension point.

## Dev and release

`elixir_command()` in `tauri/src/lib.rs` picks the Elixir command by build mode:

- **Debug (`cargo tauri dev`)** runs `mix phx.server` from the project root, one directory above `tauri/`. Code reloading works as it does in a browser.
- **Release (`cargo tauri build`)** runs the Elixir release bundled in the app's resource directory. `beforeBuildCommand` in `tauri.conf.json` builds it into `tauri/target/rel`:

  ```
  MIX_ENV=prod mix do compile + assets.deploy + release --overwrite --path tauri/target/rel
  ```

  The release gets `PHX_SERVER=true`, `PHX_HOST=127.0.0.1`, and a placeholder `SECRET_KEY_BASE`.

`tauri.conf.json` bundles `target/rel` as a resource, and the Tauri build script fails when that folder is missing. `beforeDevCommand` creates it for `cargo tauri dev`. Before a plain `cargo` command, such as `cargo clippy`, run `mkdir -p tauri/target/rel` once.

Every release build counts as a development build for now, because nothing sets the `:official_release` config yet. It keeps its data in `MonkeyPilot Dev`. Never set that config to try out a build, because it opens the installed app's real data. See [ADR 0006](../../docs/adr/0006-real-data-needs-a-release.md).

## Rust guidelines

- Run `cargo tauri dev` from the project root to develop the desktop app, not `cargo run`.
- Run `cargo tauri build` to produce the release app bundle. Output lands in `tauri/target/release/bundle/`. The bundle is not signed or notarized, so it runs only on the machine that built it.
- The crate's lib name is `monkey_pilot_lib`. The `_lib` suffix avoids a Windows linker conflict with the binary name.
- Keep Rust minimal. Business logic belongs in Elixir. Rust handles only the native window, the two native dialogs, and the process lifecycle.
- Do not add Tauri commands (`#[tauri::command]`) for work that Phoenix and LiveView can do.
- The `SECRET_KEY_BASE` in `lib.rs` is a placeholder for local desktop use only, never a web deployment.
- The Rust Quality workflow (`.github/workflows/rust-quality.yaml`) runs `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, and `cargo test` in `tauri/`. `mix precommit` runs the same three, so run it before you push.
