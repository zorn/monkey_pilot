# Check a Real Walk

The tests use a fake AI tool, so they can't tell whether a real walk still works. This check runs MonkeyPilot with your own Claude Code against a scratch copy of [Flick](https://github.com/zorn/flick) that has a planted bug. Do it after a change to `MonkeyPilot.TestRuns.QaTester`, `MonkeyPilot.TestRuns.Tools`, `MonkeyPilot.AiTool`, or `MonkeyPilot.Command`, and before a release.

A walk of the plan below takes about a minute and $0.30 of Claude usage. MonkeyPilot stops any walk at 10 minutes or $5.

## Make a scratch copy of Flick

The reset command erases a database. Your own copy of Flick must therefore not be the target app, and the scratch copy needs a database server of its own. Do not use the copy's `docker compose`, because it can share a port and a volume with your own.

Run this from the folder that holds your copy of Flick. It needs Docker, and the ports 5474 and 4074 must be free.

```sh
mkdir -p ~/monkey-pilot-check
git clone --no-hardlinks flick ~/monkey-pilot-check/flick
docker run -d --name monkey-pilot-check-db -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:5474:5432 postgres:18
cd ~/monkey-pilot-check/flick
git remote remove origin
```

Before anything touches a database, check which one the copy uses. This must print port 5474 and `flick_monkey_pilot`:

```sh
mix deps.get
env POSTGRES_PORT=5474 DEV_DATABASE_NAME=flick_monkey_pilot mix run --no-start -e 'IO.inspect(Keyword.take(Flick.Repo.config(), [:hostname, :port, :database]))'
```

Then set it up:

```sh
env POSTGRES_PORT=5474 DEV_DATABASE_NAME=flick_monkey_pilot mix setup
```

Check that `priv/static/assets/css/app.css` exists. Without it the app has no styles, and the walk reports that. When `mix tailwind flick` exits with 137, macOS refused the downloaded program. Sign it on your computer, and build again:

```sh
codesign --force --sign - _build/tailwind-macos-arm64-*
mix assets.build
```

## Plant the bug

A second choice now counts 3 points, although the votes table says 4:

```sh
perl -pi -e 's/1 -> total \+ 4 \*/1 -> total + 3 */' lib/flick/ranked_voting.ex
git commit -am "refactor: tidy the points of a ranked answer"
```

The commit must change one line. Its message does not name the bug, and neither does the plan.

## Start MonkeyPilot

A data folder of its own keeps the check apart from your other runs. Start the desktop app from the root of the MonkeyPilot checkout:

```sh
env MONKEY_PILOT_DATA_DIR=$HOME/monkey-pilot-check/data cargo tauri dev
```

`mix phx.server` in place of `cargo tauri dev` serves the same screens to a web browser.

## Walk through the screens

1. Press "Add target app", and choose `~/monkey-pilot-check/flick`. Claude Code then reads the repo to suggest settings, which uses a little of your usage. **Replace its suggestions with these values.** Its own reset command could erase your database.

   | Field | Value |
   |---|---|
   | URL | `http://localhost:4074` |
   | Expected branch | `main` |
   | Shell | the name of your shell, such as `fish` or `zsh` |
   | Start command | `env POSTGRES_PORT=5474 DEV_DATABASE_NAME=flick_monkey_pilot PORT=4074 mix phx.server` |
   | Reset command | `env POSTGRES_PORT=5474 DEV_DATABASE_NAME=flick_monkey_pilot mix ecto.reset` |
   | Starting state | `Sample ballots from the seed file. No accounts.` |

2. Press "Test commands", and confirm. It says that the commands work.
3. Press "Create target app", then "Write plan". Replace the outline with the plan below, and save.
4. Press "Run", and then "Reset and run". Follow the steps live.
5. Read the report.

```markdown
# Publish a ballot and count a vote

The organizer of a book club sets up a ballot, opens it for voting, and sees the result.

## 1. Create a ballot

- From the home page, follow the link to create a ballot.
- Enter the question "What should we read in March?", the answers "Dune" and "Piranesi", and the URL slug `march-read`. Save the ballot.
  - **Expect:** the ballot admin page shows the question, both answers, and the slug.
  - **Expect:** the page says that the ballot is not yet published.

## 2. Change the answers

- Edit the ballot. Add the answer "Circe", and move it to the top of the list. Save the ballot.
  - **Expect:** the admin page lists the answers in the order Circe, Dune, Piranesi.

## 3. Publish the ballot

- Publish the ballot.
  - **Expect:** the page says that the ballot is published, and shows a link for voters.
  - **Expect:** the page no longer offers to edit the ballot.

## 4. Vote

- Follow the link for voters. Vote as "Ada", with "Dune" first and "Piranesi" second. Leave the third choice empty.
  - **Expect:** the app says that the vote was recorded.

## 5. Read the results

- Go back to the ballot admin page.
  - **Expect:** the votes table has one vote, by Ada, with Dune first and Piranesi second.
  - **Expect:** the results give each answer the points that the votes table promises for its place.
```

## What to look for

- The last expected result is not met, and the other seven are met.
- One bug says that a second choice gets 3 points instead of 4. Follow its steps at `http://localhost:4074` without looking at anything else. Flick keeps running after the run, so you can do it right away.
- Each bug's screenshots show what the bug says.
- Any other bug is true. Flick has two small errors in its texts that the persona often finds: "you'll need to full URL" and "1 votes received".
- The usage during the walk is close to the total in the report.

Then start a second run, and press "Stop" in the middle. The report comes within a few seconds and says that you stopped the run. This prints nothing, as long as no other copy of MonkeyPilot is running a test:

```sh
pgrep -fl 'MonkeyPilot/playwright|mcp__monkey_pilot__'
```

Quit MonkeyPilot. Flick stops too, so this prints nothing:

```sh
lsof -nP -iTCP:4074 -sTCP:LISTEN
```

## Clean up

This deletes the scratch copy, its database, and the runs of the check:

```sh
docker rm -f -v monkey-pilot-check-db
rm -rf ~/monkey-pilot-check
```
