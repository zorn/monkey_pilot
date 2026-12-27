# Command Line History

A place to record generator or other prompts used to create notable files.

## December 18, 2026

### Desktop shell

The Tauri shell in `tauri/` follows the [ElixirKit Tauri guide](https://hexdocs.pm/elixirkit/tauri.html). We did not run the `create.tauri.app` generator. Instead, the files started as a copy of ElixirKit's own example, `deps/elixirkit/examples/tauri_project/src-tauri`, which is the generator's output with the guide's changes applied. Its default Tauri icons were placeholders.

The Rust and Tauri prerequisites on macOS (see the [Tauri prerequisites](https://tauri.app/start/prerequisites/)), on rustc 1.95.0 and tauri-cli 2.11.2:

```
xcode-select --install
curl --proto '=https' --tlsv1.2 https://sh.rustup.rs -sSf | sh
cargo install tauri-cli --version "^2" --locked
```

The Xcode Command Line Tools are enough for the desktop app. Full Xcode is needed only for iOS.

### Phoenix project

New Phoenix project, generated with Phoenix installer v1.8.19 on Elixir 1.20.4 and Erlang/OTP 29.

```
mix archive.install hex phx_new
mix phx.new monkey_pilot --no-ecto
```

We skip the default Ecto setup because MonkeyPilot starts as a desktop app with no Postgres database. Persistence comes later, as a custom Ecto setup, probably on SQLite.
