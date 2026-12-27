//! The native desktop shell for MonkeyPilot.
//!
//! Tauri starts the Phoenix app as a child process and opens a WebView window
//! on it once Phoenix reports that it is ready. The UI is Phoenix LiveView, except
//! for two native dialogs: the folder picker, and the reason why the app can't
//! start. See `.claude/rules/rust-tauri.md` and
//! `docs/adr/0001-desktop-first-tauri-shell.md`.

use std::sync::{Arc, Mutex};

use tauri::Manager;
use tauri_plugin_dialog::{DialogExt, FilePath, MessageDialogKind};

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let pubsub = elixirkit::PubSub::listen("tcp://127.0.0.1:0").expect("failed to listen");

    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_dialog::init())
        .setup(move |app| {
            let app_handle = app.handle().clone();
            let refusal = Arc::new(Mutex::new(None));
            let received_refusal = refusal.clone();
            let answers = pubsub.clone();

            pubsub.subscribe("messages", move |msg| {
                if let Some(port) = ready_port(msg) {
                    create_window(&app_handle, port);
                } else if let Some(reason) = refusal_reason(msg) {
                    *received_refusal.lock().unwrap() = Some(reason);
                } else if let Some(request) = pick_folder_request(msg) {
                    pick_folder(&app_handle, answers.clone(), request);
                } else {
                    println!("[rust] {}", String::from_utf8_lossy(msg));
                }
            });

            let app_handle = app.handle().clone();

            tauri::async_runtime::spawn_blocking(move || {
                let mut command = elixir_command(&app_handle);
                command.env("ELIXIRKIT_PUBSUB", pubsub.url());
                let status = command.status().expect("failed to start Elixir");

                // An app opened from the Finder has no terminal to print this in.
                let reason = refusal.lock().unwrap().take();
                if let Some(reason) = reason {
                    app_handle
                        .dialog()
                        .message(reason)
                        .title("MonkeyPilot can't start")
                        .kind(MessageDialogKind::Error)
                        .blocking_show();
                }

                app_handle.exit(status.code().unwrap_or(1));
            });

            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

/// The port in a `ready:<port>` message, or `None` for any other message.
fn ready_port(msg: &[u8]) -> Option<u16> {
    std::str::from_utf8(msg)
        .ok()?
        .strip_prefix("ready:")?
        .parse()
        .ok()
}

/// The reason in a `refused:<reason>` message, or `None` for any other message.
fn refusal_reason(msg: &[u8]) -> Option<String> {
    let reason = std::str::from_utf8(msg).ok()?.strip_prefix("refused:")?;
    Some(reason.to_owned())
}

/// The request in a `pick_folder:<request>` message, or `None` for any other message.
fn pick_folder_request(msg: &[u8]) -> Option<String> {
    let request = std::str::from_utf8(msg)
        .ok()?
        .strip_prefix("pick_folder:")?;
    Some(request.to_owned())
}

/// Shows the system's folder picker over the main window, and answers on the
/// `folder_picker` topic when the user is done.
fn pick_folder(app_handle: &tauri::AppHandle, pubsub: elixirkit::PubSub, request: String) {
    let mut dialog = app_handle.dialog().file();

    if let Some(window) = app_handle.get_webview_window("main") {
        dialog = dialog.set_parent(&window);
    }

    dialog.pick_folder(move |folder| {
        let answer = folder_answer(&request, folder);

        if let Err(error) = pubsub.broadcast("folder_picker", answer.as_bytes()) {
            eprintln!("[rust] could not send the picked folder: {error}");
        }
    });
}

/// `<request>:<path>`, with an empty path when the user picked no folder.
fn folder_answer(request: &str, folder: Option<FilePath>) -> String {
    let path = folder.and_then(|folder| folder.into_path().ok());
    let path = path.unwrap_or_default();
    format!("{request}:{}", path.display())
}

fn create_window(app_handle: &tauri::AppHandle, port: u16) {
    let url = format!("http://127.0.0.1:{port}")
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
        // A placeholder that suits only a local desktop app, never a web
        // deployment. Distribution will need a generated secret.
        command.env(
            "SECRET_KEY_BASE",
            "8u5k8V3n0kq1X2p7f5WmH6dYb4rT9sLzQeA1cJvN0gR3xU7oP2iK6hM9wE4tF8yB",
        );
        command
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_ready_message_carries_the_port() {
        assert_eq!(ready_port(b"ready:14123"), Some(14123));
    }

    #[test]
    fn other_messages_are_not_ready() {
        assert_eq!(ready_port(b"hello"), None);
        assert_eq!(ready_port(b"already:14123"), None);
    }

    #[test]
    fn the_refused_message_carries_the_reason() {
        assert_eq!(
            refusal_reason("refused:In use: “data”".as_bytes()),
            Some("In use: “data”".to_owned())
        );
        assert_eq!(refusal_reason(b"ready:14123"), None);
    }

    #[test]
    fn the_pick_folder_message_carries_the_request() {
        assert_eq!(
            pick_folder_request(b"pick_folder:42"),
            Some("42".to_owned())
        );
        assert_eq!(pick_folder_request(b"ready:14123"), None);
    }

    #[test]
    fn the_answer_names_the_request_and_the_folder() {
        let folder = FilePath::Path("/code/my: flick".into());
        assert_eq!(folder_answer("42", Some(folder)), "42:/code/my: flick");
        assert_eq!(folder_answer("42", None), "42:");
    }

    #[test]
    fn a_ready_message_needs_a_valid_port() {
        assert_eq!(ready_port(b"ready"), None);
        assert_eq!(ready_port(b"ready:"), None);
        assert_eq!(ready_port(b"ready:99999"), None);
    }
}
