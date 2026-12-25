# Real Data Needs a Release

[ADR 0005](0005-one-data-folder.md) keeps a copy run from source away from the installed app's data folder, but a desktop app built locally to try a branch would still open it. On 2026-12-25 we chose to let only an official release build open that folder, because an unfinished migration in a test build could damage a real archive.

## Decision Made

- **Release builds are marked.** The release process sets a flag at build time. A build without the flag counts as a development build, so forgetting the flag is the safe mistake.
- **Development builds get their own folder.** A packaged one has no checkout to keep data in, so it uses `MonkeyPilot Dev` in the platform's per-user data folder. Like a copy run from source, it refuses the installed app's folder even when `MONKEY_PILOT_DATA_DIR` points there.
- **Every migration starts with a backup.** MonkeyPilot copies the database before it changes the structure. If the copy fails, it does not migrate.

## Consequences & Tradeoffs

A developer who uses MonkeyPilot for their own work needs a marked release build to reach their real archive. A plain `cargo tauri build` is not enough.

The backup covers what the flag can't: a faulty migration in a real release. It holds the database only, because migrations do not change the capture files.
