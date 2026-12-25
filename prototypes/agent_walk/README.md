# PROTOTYPE: an agent walks a test plan

Throwaway code for [issue 18](https://github.com/zorn/monkey_pilot/issues/18). Do not merge it. The issue holds the results.

It resets and starts a copy of Flick, has Claude Code walk `plans/ballot.md` through a browser, asks a second session for likely sources, and stops Flick. Output goes to `runs/<run name>/`.

**Every run resets a database.** Use a scratch copy of Flick, with its own Postgres on port 5419:

```sh
docker run -d --name monkey-pilot-spike-db -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:5419:5432 postgres:18
mix deps.get
WALK_SHELL=/opt/homebrew/bin/fish ./walk.sh <flick copy> 4601 my-run sonnet
```

`WALK_SHELL` is the shell that finds `mix`. The first run downloads a browser into Playwright's shared cache, and that install can delete older browser builds there.
