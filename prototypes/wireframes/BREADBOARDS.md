# Breadboards: the full loop

These breadboards settle the places in MonkeyPilot, what a user finds at each one, and how they connect. They follow [Shape Up, chapter 4](https://basecamp.com/shapeup/1.3-chapter-04). An underlined name is a place, the lines below it are its affordances, and an arrow shows where an affordance leads. They say nothing about layout. The [wireframes](index.html) do that.

## The story

A developer is about to release and wants to know if they can ship. They start a run, walk away, and come back to a report they can act on.

## First launch

A new user can read a real report before they set anything up. The demo target app is **Remember the Bananas**, a small to-do app with bugs planted in it.

```text
Welcome                                  Target app: Remember the Bananas
-------                                  --------------------------------
What MonkeyPilot does                    "A sample app, with bugs planted in it"
See a sample report  -> Run: ended       Test plans, ready to run
Try the demo         -> Demo             Archive, with the sample run
Add your own app     -> Add target app   Run              -> Start run
                                         Add your own app -> Add target app
                                         Remove the demo  -> Welcome
```

## Setup

```text
Add target app                           Suggested flows
--------------                           ---------------
Pick folder                              Crucial flows found in the repo
Name, URL, expected branch               Draft this flow  -> Test plan
Shell, start and reset commands          Write my own     -> Test plan
Starting state note                      Skip for now     -> Target app
Save                 -> Suggested flows
```

## The loop

```text
Target app (home)                        Test plan
-----------------                        ---------
Switch target app                        Goal, steps, expected results
Live run or latest report -> Run         Edit
Plans, with last result   -> Test plan   Past runs        -> Run: ended
Suggest more flows -> Suggested flows    Run              -> Start run
Archive              -> Archive
App settings         -> Add target app

Start run                                Archive
---------                                -------
"This erases the app's local data"       Past runs of this target app
Branch, commit, uncommitted changes      Open a run       -> Run: ended
Release label (optional)
First run only: Claude Code check, browser download
Reset and run        -> Run: live

Run: live                                Run: ended (the report)
---------                                -----------------------
Plan, current step marked                How it ended, and counts
Latest screenshot, action note           Bugs, with evidence
Findings so far                          Plan with results
Time and usage against limits            Suggestions, plan corrections
Stop                 -> Run: ended       Run details
(finishes)           -> Run: ended       Copy finding as Markdown
                                         Screenshot       -> Capture viewer
                                         Edit plan        -> Test plan
                                         Run again        -> Start run
                                         Delete run       -> Archive
```

## Anywhere

```text
Everywhere                               Settings
----------                               --------
Run in progress      -> Run: live        Time and usage limits
Settings             -> Settings         Disk space: total, and by target app
                                         Remove old runs
```

## Three ways to organize it

```text
A. Target app        B. Test plans       C. Runs
-------------        -------------       -------
Switch target app    All plans, by app   Live run or latest report
Plans + last result  Last result         Past runs, all apps
Archive              Plan -> its runs    New run -> pick a plan
"How is this app     "What do I          "What happened while
 doing?"              check?"             I was away?"
```

A is the recommended home. The commands, the release, and the archive all belong to a target app. A also covers C's best moment by putting the live run or the latest report at the top.

## Settled along the way

- Saving a target app leads straight to suggested flows, so setup does not end on an empty screen.
- The reset warning and the release details share one place, because the user has to stop there anyway. It is the last chance to notice the wrong branch.
- A live run turns into its report in the same place.
- Bugs open inside the report, so one page answers "can I ship?"
- Disk space sits in Settings, beside the run limits.
- Claude Code and browser checks wait until the first run, so they don't stand in front of the sample report.
- Remember the Bananas is an ordinary target app with its setup done. MonkeyPilot serves it, so it needs no Git folder or commands. This is an exception to [how a user adds a target app](https://github.com/zorn/monkey_pilot/issues/14).
- The proof of concept draws the demo, and building it comes after the loop works on Flick.
