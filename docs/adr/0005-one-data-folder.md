# One Data Folder

> **Extended by [ADR 0006](0006-real-data-needs-a-release.md)** — only an official release build may open the installed app's folder, and every migration starts with a database backup.

MonkeyPilot has to keep target apps, test plans, and an archive of test runs with many large captures. On 2026-12-25 we chose SQLite, through Ecto, for the records and plain files for the captures, together in one data folder on the user's machine and outside the target app's repo. One folder is easy to find, back up, and erase, and a second copy of MonkeyPilot can be given its own.

## Decision Made

- **Database:** target apps, test plans, test runs, results, findings, and actions.
- **Files:** screenshots, videos, and the raw agent and server logs.
- **Location:** the installed app uses the platform's per-user data folder, which is `~/Library/Application Support/MonkeyPilot` on macOS. `MONKEY_PILOT_DATA_DIR` overrides it.
- **Development and tests:** a copy run from source defaults to a Git-ignored folder in its own checkout, and refuses to open the installed app's folder even when the override points there. Tests use temporary folders.
- **One copy at a time:** MonkeyPilot locks its data folder, and a second copy that finds it locked does not start.
- **Browsers:** they live in the per-user cache folder, separated by Playwright version, not in the data folder.

## Consequences & Tradeoffs

LocalCents, whose architecture we otherwise follow, uses files alone because each of its books is one self-contained document. MonkeyPilot has related records to list and count, which a database does better. The cost is that the database and the files can disagree, so all capture files go through one module.

We use MonkeyPilot for our own work while we develop it, so development must never damage a real archive. An unmerged migration could do that, which is why the installed app's folder is refused and not only avoided by default. The lock protects a running test: on launch, MonkeyPilot stops whatever its last session left running, so a second copy on the same folder would stop the first copy's target app.

Claude Code reads instructions from parent folders as well as the one it starts in. With development data inside the checkout, an agent started in a run's folder would read MonkeyPilot's own `CLAUDE.md`. The agent that walks a test plan therefore starts in a temporary folder outside any repo, which also keeps [ADR 0004](0004-runner-never-sees-the-code.md) intact.

The proof of concept is only validated on macOS. Linux and Windows are later goals, so the location comes from the platform and is never a hard-coded macOS path.

A web version would replace SQLite with a server database and the files with cloud storage. To keep that change contained, the database stores paths relative to the data folder, and the browser loads captures through a MonkeyPilot URL.

Every run is kept in full until the user removes it. The runs we measured in the first prototype take 10–13 MB each, so the archive passes 1 GB at about 100 runs. The user needs a way to see how much space it takes and to clean it up.
