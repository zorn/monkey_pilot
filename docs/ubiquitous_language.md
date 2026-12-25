# MonkeyPilot

MonkeyPilot is an open source QA tool for small teams without a tester. This file is the domain glossary: the canonical words for MonkeyPilot's core concepts.

## Language

**Target app**:
The web or mobile app that MonkeyPilot tests, as opposed to MonkeyPilot itself.\
_Avoid_: the app, the product, the project

**Starting state**:
The one known condition a target app is reset to before every test run, such as empty or filled with sample data. For now, a target app has a single starting state, and a test plan that needs other data creates it through the app (see [ADR 0003](adr/0003-target-app-lifecycle.md)).\
_Avoid_: seed data, fixtures

**Test plan**:
A plain-English description of one crucial user flow in a target app, such as registering an account, written so that an agent or a person can follow it. It stands alone, with a goal, steps, and expected results, and it never depends on another plan having run. It lives in MonkeyPilot for now, and moving it into the target app's repo is a later goal.\
_Avoid_: test script, test case

**Expected result**:
What must be true after a step in a test plan, stated so that two people would judge it the same way. Not a "check," because that word is vague and also names CI jobs.\
_Avoid_: assertion, expectation

**Persona**:
The point of view an automated tester takes while following a test plan, such as an everyday user, a newcomer who doesn't know the product, or a troublemaker who tries to break things. The test plan sets the flow and its expected results, and the persona decides how to walk it, so each persona finds different problems. The first persona is the QA tester, who follows the steps as written and reports anything else that looks wrong.\
_Avoid_: agent, bot, user

**Test run**:
One pass of a test plan against one release of a target app, by a persona, from the app's starting state. Only one test run happens at a time. It captures screenshots, recordings, and findings. "Run" is fine as a short form once the meaning is clear.\
_Avoid_: session, execution

**Finding**:
Something a persona reports during a test run. Every finding is a bug, a suggestion, or a plan correction.\
_Avoid_: issue, defect

**Bug**:
A finding that something in the target app is broken: an expected result that was not met, or an obvious fault such as an error page. A bug may name a likely source in the target app's code, which is added after the persona finishes (see [ADR 0004](adr/0004-runner-never-sees-the-code.md)).

**Suggestion**:
A finding about something in the target app that works but confused the persona.

**Plan correction**:
A finding that the test plan is out of date or unclear, as opposed to a fault in the target app. MonkeyPilot reports it and never changes the plan itself.

**Archive**:
The collected test runs for a target app, kept over time. The archive shows how the target app looked and behaved from release to release.\
_Avoid_: history, log
