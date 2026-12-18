# MonkeyPilot

MonkeyPilot is an open source QA tool for small teams without a tester. This file is the domain glossary: the canonical words for MonkeyPilot's core concepts.

## Language

**Target app**:
The web or mobile app that MonkeyPilot tests, as opposed to MonkeyPilot itself. A target app's own repo holds its test plans.\
_Avoid_: the app, the product, the project

**Test plan**:
A plain-English description of what to check in a target app, kept in that app's repo so it changes along with the code. A test plan can start from a fresh app with no data or from seeded data, and it can involve one persona or several who interact. When the target app's behavior changes, MonkeyPilot opens a pull request that updates the plan to match.\
_Avoid_: test script, test case

**Persona**:
The point of view an automated tester takes while following a test plan, such as an everyday user, a newcomer who doesn't know the product, or a troublemaker who tries to break things. Each persona tests the same target app with different knowledge and intent, so each finds different problems.\
_Avoid_: agent, bot, user

**Run**:
One pass of a test plan against one release of a target app, with its personas. A run captures screenshots, recordings, and bug reports that cite the target app's code.\
_Avoid_: test run, session, execution

**Archive**:
The collected runs for a target app, kept over time. The archive shows how the target app looked and behaved from release to release.\
_Avoid_: history, log
