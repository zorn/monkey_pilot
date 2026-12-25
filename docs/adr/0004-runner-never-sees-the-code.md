# Runner Never Sees the Code

A bug that points to the target app's code is quicker to fix, but an agent that has read the code may judge the app by what the code intends instead of what the screen shows. On 2026-12-25 we chose to split a test run in two. The agent that walks the test plan gets the plan and the browser, with no access to the target app's code. After the walk, a separate agent session reads the code and may add a "likely source" to each bug.

## Consequences & Tradeoffs

The second session costs extra time and usage, and it can't ask the first one what it saw, so each bug must hold enough evidence to stand alone. It may only add a likely source, and only when it is confident. It can't edit, drop, or add bugs, because that would let the code back into the judgment.

Claude Code reads instructions and files from the folder it starts in, so the walk must start outside the target app's folder and without tools that read files.

Claude still drafts test plans from the code, so a plan can carry the code's assumptions into a run. The user's review of the plan is the guard against that.
