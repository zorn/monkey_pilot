//! The native desktop shell for MonkeyPilot.
//!
//! Tauri starts the Phoenix app as a child process and opens a WebView window
//! on it once Phoenix reports that it is ready. All UI is Phoenix LiveView. See
//! `.claude/rules/rust-tauri.md` and `docs/adr/0001-desktop-first-tauri-shell.md`.

use tauri::Manager;

/// The port Phoenix listens on when `PORT` is not set, matching `config/runtime.exs`.
const DEFAULT_PORT: &str = "4000";

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let pubsub = elixirkit::PubSub::listen("tcp://127.0.0.1:0").expect("failed to listen");

    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .setup(move |app| {
            let app_handle = app.handle().clone();

            pubsub.subscribe("messages", move |msg| {
                if msg == b"ready" {
                    create_window(&app_handle);
                } else {
                    println!("[rust] {}", String::from_utf8_lossy(msg));
                }
            });

            let app_handle = app.handle().clone();

            tauri::async_runtime::spawn_blocking(move || {
                let mut command = elixir_command(&app_handle);
                command.env("ELIXIRKIT_PUBSUB", pubsub.url());
                let status = command.status().expect("failed to start Elixir");

                app_handle.exit(status.code().unwrap_or(1));
            });

            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

/// The port Phoenix listens on. Phoenix reads the same `PORT` variable, so a
/// worktree that runs on another port opens its own app, not the one on 4000.
fn port() -> String {
    std::env::var("PORT").unwrap_or_else(|_| DEFAULT_PORT.to_string())
}

fn create_window(app_handle: &tauri::AppHandle) {
    let url = format!("http://127.0.0.1:{}", port())
        .parse()
        .expect("the app URL is valid");

    tauri::WebviewWindowBuilder::new(app_handle, "main", tauri::WebviewUrl::External(url))
        .title("MonkeyPilot")
        .inner_size(1200.0, 800.0)
        .build()
        .expect("failed to open the main window");
}

/// Runs `mix phx.server` from the project root in a debug build
/// (`cargo tauri dev`), and the bundled Elixir release in a release build.
fn elixir_command(app_handle: &tauri::AppHandle) -> std::process::Command {
    if cfg!(debug_assertions) {
        let mut command = elixirkit::mix("phx.server", &[]);
        command.current_dir("..");
        command
    } else {
        let rel_dir = app_handle
            .path()
            .resource_dir()
            .expect("Tauri could not resolve the resource directory")
            .join("rel");
        let mut command = elixirkit::release(&rel_dir, "monkey_pilot");
        command.env("PHX_SERVER", "true");
        command.env("PHX_HOST", "127.0.0.1");
        command.env("PORT", port());
        // A placeholder that suits only a local desktop app, never a web
        // deployment. Distribution will need a generated secret.
        command.env(
            "SECRET_KEY_BASE",
            "8u5k8V3n0kq1X2p7f5WmH6dYb4rT9sLzQeA1cJvN0gR3xU7oP2iK6hM9wE4tF8yB",
        );
        command
    }
}
