# Breadboards: the full loop

These breadboards settle the places in MonkeyPilot, what a user finds at each one, and how they connect. They follow [Shape Up, chapter 4](https://basecamp.com/shapeup/1.3-chapter-04). An underlined name is a place, the lines below it are its affordances, and an arrow shows where an affordance leads. They say nothing about layout. The [wireframes](index.html) do that.

## The story

A developer is about to release and wants to know if they can ship. They start a run, walk away, and come back to a report they can act on.

## How it is organized

The app drills down from left to right, like columns in macOS.

```text
Sidebar                    Plan column              Content
-------                    -----------              -------
Getting started (x)        Test plan                The selected plan,
Target app                 Runs            [Run]    run, page, or form
  Test plan, last result     Run in progress
  New test plan              Past runs, newest first
Add target app
Settings
```

The plan column only appears when a test plan is selected. A run in progress shows as the status of its plan, so it is visible from everywhere.

## First launch

```text
Getting started                          Set up your AI tool
---------------                          -------------------
What MonkeyPilot does                    Claude Code, found and signed in
See a sample report  -> Report           OpenAI, local model (not yet available)
Set up your AI tool  -> Set up           Check again
Try the demo         -> Demo             Use Claude Code -> Getting started
Test your own app    -> Add target app
Restore the demo, if it was removed
Dismiss, reopen from the Help menu
```

The demo and "Test your own app" are disabled until an AI tool is set up. The sample report never needs one.

## The demo

**Remember the Bananas** is a small to-do app with bugs planted in it. It is an ordinary target app that arrives set up, except that MonkeyPilot serves it, so it has no folder, URL, or commands.

```text
Remember the Bananas                     Its test plans
--------------------                     --------------
What it is                               Add and finish a to-do: sample report, 2 bugs
Remove the demo -> Getting started       Organize to-dos into lists: sample report, all met
                                         Finish a to-do on a specific date: never run
```

Removing it deletes everything in it. Restoring it, from Getting started or Settings, brings back the copy MonkeyPilot ships with.

## Setup

```text
Add target app                           Target app (existing)
--------------                           ---------------------
Banner: set up your AI tool first        The same fields, saved as they change
Choose folder                            Test commands
Name, from the folder name               Remove target app -> Confirm
URL, expected branch
Shell, start and reset commands
Starting state
Test commands
Create target app -> New test plan

New test plan                            Drafting
-------------                            --------
What a test plan is                      What the AI tool is doing now
Flows suggested from the repo            Stop drafting -> New test plan
Draft plan      -> Drafting              (finishes)    -> Test plan, to review
Suggest others
Write your own  -> Test plan, from an outline
```

## The loop

```text
Test plan                                Start a run
---------                                -----------
What it is for                           This erases the app's local data
The plan, as raw Markdown                Check what your local setup connects to
Save, Cancel                             Branch, commit, uncommitted changes
Leaving with an edit -> Save, discard,   Label (optional)
                        or keep editing  Something is already running -> Check again
Delete test plan     -> Confirm          Reset and run -> Run
Run                  -> Start a run      Cancel        -> Test plan

Run                                      Report
---                                      ------
Getting ready: browser download on       How it ended, in a sentence, then counts
  the first run, stop, reset, start      Bugs, with evidence
Steps, current one marked                Expected results
Latest screenshot, current action        Suggestions, plan corrections
Findings so far                          Run details, with viewport
Time and usage for the whole run         Copy as Markdown
Stop       -> Report                     Screenshot       -> Screenshot viewer
(finishes) -> Report                     Test plan used, a copy that never changes
(fails)    -> What went wrong,           Edit test plan   -> Test plan
              Try again                  Watch video, show logs
                                         Delete run       -> Confirm

Screenshot viewer
-----------------
Before and after one action
Hide overlay
Previous, next action
Show in Finder, watch video from here
Report -> Report
```

## Settings

```text
Settings                                 Clean up disk space
--------                                 -------------------
AI tool -> Set up your AI tool           Every run, oldest first
Time and usage limits                    Select all older than 90 days
Disk space, by target app                Remove -> Confirm
Clean up disk space -> Clean up          Settings -> Settings
Show in Finder
Restore the demo, if it was removed
```

## Settled along the way

- **Left to right.** We started from three structures: target apps, test plans, or runs as home. Test plans won, with target apps as the top level of the sidebar.
- **No separate archive page.** Runs live under their test plan. Deleting a plan deletes its runs. This replaces an earlier decision that the runs stay.
- **MonkeyPilot never deletes anything on its own.** Every deletion is a user's choice, with one confirmation that says what goes. A modal never opens another modal.
- **Settings and existing target apps save as they change.** Only a test plan has Save and Cancel, because saving an edit replaces its last result with "Needs a rerun."
- **One run at a time.** Run is disabled everywhere while a run is in progress. A plan can still be edited, because the run uses its own copy.
- **Time and usage are not progress bars.** They are limits, not something to wait for, and they belong to the whole run.
- **The AI tool comes before the first run.** Neither the demo nor a user's own app can run without it. The browser download waits for the first run.
- **The outside services warning makes no claims.** MonkeyPilot can't tell what a target app connects to, so it asks the developer to check. The demo doesn't show it.
- **The sidebar and the report answer "can I ship?"** There is no overall verdict and no release page.

## Agreed but not drawn

- "Write your own" starts from an outline: a goal, "Before you start," and one numbered section with an `**Expect:**` line.
- "Delete run" asks first, like the other deletions.
- While a run is in progress, other plans explain why Run is disabled.
- A half-filled "Add target app" form is kept when the user leaves it.
- "Start a run" warns when the repo is on an unexpected branch, and asks the user to leave the repo alone until the run ends.
- A target app can be created without its commands, but it can't be run.
- "Copy as Markdown" includes the commit, the viewport, and the screenshot's path, written with `~` so it holds no username.
