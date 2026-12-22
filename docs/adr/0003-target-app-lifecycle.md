# Target App Lifecycle

A test run is only worth repeating if it starts from the same place every time, and one plan can't assume the plan before it finished cleanly. On 2026-12-22 we chose to have MonkeyPilot stop, reset, and start the target app before every run, with a start command and a reset command saved for that target app. The user confirms before each run, because the reset erases the app's local data.

## Consequences & Tradeoffs

We first decided that the user would start the target app, which is simpler and leaves their environment alone. That fails once a reset is needed, because most apps can't reset their data while they are running. Several runs in a row also need a reset between them, with nobody at the keyboard.

Both commands are required, so an app with no way to reset its data can't be tested yet. We accept that, because without a known start a result can't be reproduced. We ask for only one starting state per target app, since asking for several is too much work for its developers. A test plan that needs more data creates it through the app. More sophisticated apps will probably need several starting states, and we will revisit this when we test one.

MonkeyPilot stops only what it started. If something else already answers at the app's URL, the run does not begin. When an app supports a separate port and database, MonkeyPilot suggests using them, so a reset leaves the developer's own data alone. Many apps can't do this, so nothing may depend on it.
