# Desktop-First Tauri Shell

> **Extended by [ADR 0005](0005-one-data-folder.md)** — persistence, left open here, is SQLite and plain files in one data folder.

MonkeyPilot could run in the cloud, where a team deploys it to test each release, or on a developer's own computer. On 2026-12-18 we chose the desktop first: the Phoenix LiveView app ships inside a Tauri shell, through `elixirkit`, the same way LocalCents does. A desktop app can use the platform tools that mobile testing needs, such as Xcode for iOS and the Android tools, which a cloud runner would have to provide separately (iOS needs macOS runners). It also fits the first use case, where a developer starts MonkeyPilot at the end of the day and reads its reports the next morning.

## Consequences & Tradeoffs

A cloud version can come later. The app still runs in a plain browser with `mix phx.server`, so the LiveView code does not depend on the shell. Persistence is a separate choice that is still open. The project starts with no Ecto and no Postgres, and a later decision will record how it stores data, probably in SQLite.
