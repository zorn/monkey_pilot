# Competitors

A survey of existing tools that overlap with MonkeyPilot. Research date: 2026-11-19, except CodeRabbit Verify, which was added on 2026-12-22. All pricing is a snapshot from the same dates. Claims come from vendor sites, docs, and GitHub repos, cited inline. "Not stated" means the vendor does not publish it.

## Findings first

The core loop is crowded. Many vendors already run AI agents against a web or mobile build from plain-English steps, self-heal tests, and attach video and traces to bug reports. QA Wolf, Momentic, Spur, testRigor, KaneAI, QA.tech, Autify, Ranger, and CodeRabbit Verify all do a version of this.

Several MonkeyPilot pieces exist only in partial form. Playwright's Planner agent writes Markdown test plans into the repo. Momentic stores YAML tests in the repo, and its Mo agent reads the source and opens draft PRs. Checksum opens PRs to fix broken tests. QA Wolf supports multi-user flows. Nobody I found combines these, and two pieces look open: named personas as a product feature, and an agent that keeps the human-readable plan (not the test code) current through PRs.

Two notable exits in 2026: [Octomind shut down](https://octomind.dev/blog/a-letter-to-our-users-customers-and-readers/), and [Lost Pixel is sunsetting](https://www.lost-pixel.com/pricing) after joining Figma. [Propolis](https://www.ycombinator.com/companies/propolis), a YC "swarm of browser agents" QA startup, says Datadog acquired it.

## AI and agent QA testers (commercial)

| Tool | What it does | Web / mobile | Runs where | Open source | Pricing as of 2026-11-19 |
|---|---|---|---|---|---|
| [QA Wolf](https://www.qawolf.com/) | AI agents create, run, and maintain tests; managed tiers add a human QA team | Web, iOS, Android, desktop | Vendor cloud | Tests are exportable Playwright/Appium code; platform not open source | $1 per web run, $2 per mobile or desktop run; managed tiers by quote |
| [Momentic](https://momentic.ai/) | YAML tests in your repo plus Mo, an exploratory "AI QA engineer" | Web, iOS, Android | Vendor cloud; local runs | Not stated | Free $0 ($50 usage); Scale $500/mo; Enterprise custom |
| [Checksum](https://checksum.ai) | Generates and heals Playwright tests in your repo, opens PRs | Web (mobile not stated) | Your CI | Not stated | Priced by workflows maintained; no dollar figures |
| [testRigor](https://testrigor.com/) | Plain-English E2E tests | Web, iOS, Android, Windows desktop | Vendor cloud | No | Free public tier; Pay As You Go and Enterprise, no figures |
| [Spur](https://www.spurtest.com/) | Plain-English tests run across web, iOS, Android | Web, iOS, Android | Vendor cloud | No | Annual plans by run volume; no figures |
| [Ranger](https://www.ranger.net/) | Verifies a coding agent's work in a browser, returns verdict plus evidence | Web (mobile not stated) | Not stated | No | Free $0 (5 reviews); Growth $50/user/mo; Enterprise usage-based |
| [QA.tech](https://qa.tech) | Fleet of QA agents, exploratory testing, PR-triggered runs | Web; mobile on Growth+ | Vendor cloud | No | Trial $0; Starter $89/mo; Growth and Enterprise custom |
| [CodeRabbit Verify](https://www.coderabbit.ai/verify) | Generates user journeys from the repo and test scenarios from a PR diff, then runs them in a live browser | Web (mobile not stated) | Vendor cloud | Not stated | As of 2026-12-22: free during trial, then usage-based in "Carrots"; no dollar figures |
| [TestSprite](https://www.testsprite.com) | Plan, generate, run, report loop with MCP for coding agents | Web (mobile not stated) | Vendor cloud | No | Free $0; $19, $39, $69/mo tiers; Enterprise from $199/mo |
| [KaneAI](https://www.testmuai.com/kane-ai/) (TestMu, formerly LambdaTest) | Natural-language authoring, exports to Playwright/Selenium/Appium | Web, iOS, Android | Local CLI or vendor cloud | No | $17, $89, $179 per agent/mo annual; Enterprise custom |
| [Autify Aximo](https://autify.com) | AI test automation with credits per step | Web, mobile; desktop on Enterprise | Cloud; on-prem on Enterprise | No | Free trial; Core $99/mo; Team $450/mo (annual); Enterprise custom |
| [mabl](https://www.mabl.com) | Agentic testing, auto-heal, failure triage | Web; mobile add-on | Cloud; free local runs | No | Custom quote from 500 credits/mo |
| [Rainforest QA](https://www.rainforestqa.com) | AI Test Planner, no-code plain-English tests, replays | Not stated | Not stated | No | Talk to sales |
| [Meticulous](https://www.meticulous.ai) | Builds visual E2E suite from recorded sessions, comments on PRs | Web | Vendor cluster | No | Not stated |
| [Reflect](https://reflect.run) (SmartBear) | No-code tests made of English steps | Web; mobile add-on | Vendor cloud | No | Premium, Advanced, Enterprise by credits; no figures |
| [Qodex](https://qodex.ai) | API, web UI, and security tests plus PR review | Web, API | Vendor cloud | No | Individual $0; Startup from $1,299/project/mo; Scale from $2,500 |
| [Bug0](https://bug0.com) | Managed AI QA with a forward-deployed engineer | Web | Your repo and CI | Library under FSL-1.1-Apache-2.0 | $2,500/mo flat; Enterprise custom |
| [Applitools Autonomous](https://applitools.com/platform/autonomous/) | Plain-English functional tests next to Visual AI | Web; real devices as add-on | Cloud; on-prem add-on | No | Starter $667/mo annual; Professional and Enterprise custom |

### Notes on the closest ones

**QA Wolf.** Agents create flows from a natural-language request through an MCP server in your coding agent, reproduce every failure, and send bug reports with "video, trace, code, and logs" to your issue tracker ([home](https://www.qawolf.com/)). It is the only vendor I found that markets multi-user tests: "Multiple users on separate devices can share state and interact without race conditions," with a guest-in-Chrome and host-on-iPhone booking example ([how it works](https://www.qawolf.com/how-it-works)). Tests are "open-source Playwright and Appium code you can export anytime." Where the code lives is not stated. Pricing is per run: web $1, mobile and desktop $2, with an example of about $1,083/mo for 50 daily web tests ([pricing](https://www.qawolf.com/pricing)). It covers the run, multiplayer, and evidence parts of MonkeyPilot. It does not describe personas, human-readable plans in the repo, or self-hosting.

**Momentic.** "Tests are YAML files in the user's repository," runnable on your machine and in CI, with Chromium, iOS simulators, and Android emulators ([docs](https://momentic.ai/docs/)). Its Mo agent "explores the app with parallel agents," reads code and diffs "through read-only Git access," and a Coder agent can "open a draft PR" with regression tests ([Mo docs](https://momentic.ai/docs/mo)). Personas are not mentioned. Free tier has 30-day results retention; Scale is $500/mo of usage at rates like $0.0125 per test step and $0.1875 per iOS simulator minute ([pricing](https://momentic.ai/pricing)). This is the closest single product to MonkeyPilot: tests in the repo, exploratory agents, source access, and PRs. The gaps are personas, multiplayer, a long-term archive, and open source.

**Checksum.** Delivers "real code: Playwright for end-to-end tests that lives in your repository," and when a test fails it "opens a PR for your review" ([home](https://checksum.ai)). Tiers are 50, 200, and 400+ maintained workflows, with no dollar figures ([pricing](https://checksum.ai/product/pricing)). It covers the "agent keeps tests current via PRs" idea, but for test code, not a human-readable plan.

**Spur.** "Tests are written once in natural language and run across web, iOS, and Android," with customers supplying .ipa or .apk builds ([home](https://www.spurtest.com/)). Pricing is "Annual plans based on test-run volume - not per seat." It covers the build-in, plain-language-plan, run-across-platforms parts.

**Ranger.** Pitched at coding-agent workflows: "Run ranger go. Ranger spins up a browser, tests your feature, and returns a verdict," with "Screenshots, recordings, and traces" attached to PRs ([home](https://www.ranger.net/)). Free $0 for 5 reviews, Growth $50/user/mo ([pricing](https://www.ranger.net/pricing)). It overlaps with the per-change verification use, not the long-running QA function.

**QA.tech.** "A fleet of QA Agents" that run manual testing workflows from natural-language goals, with exploratory testing and "Dynamic PR testing" where you tag a bot in a PR. Mobile builds (APK or iOS) run on Growth and Enterprise. Starter is $89/mo for 50 credits; only executions use credits ([pricing](https://qa.tech/pricing)).

**CodeRabbit Verify** (checked 2026-12-22). "An agentic QA platform that generates user journeys and tests them against your app," from the code review company. You comment `@coderabbitai verify` on a PR, or run journeys "on demand or on a schedule." It reads the repo to propose journeys with a goal, steps, and expected outcome, and you can edit them before saving. It starts the app in CodeRabbit's own sandbox. Results come with recordings, screenshots, and logs, and a bug can be handed to its Coding Agent for a fix. A check that cannot finish is reported apart from an app bug: "A blocked or incomplete check is not a passing result" ([Verify](https://www.coderabbit.ai/verify)). It overlaps with MonkeyPilot on plain-language plans, source access, and evidence. The page does not mention personas, mobile apps, self-hosting, where saved journeys live, or how long results are kept.

**testRigor.** "All tests are always in plain English," across web, iOS, Android, and Windows desktop ([home](https://testrigor.com/)). Its free tier makes "All tests and test results ... PUBLIC" ([sign-up](https://testrigor.com/sign-up/)).

**KaneAI.** Plans, authors, runs, and updates tests from plain language. Kane CLI runs locally on Chrome, an iOS Simulator, or an Android Emulator, and tests export to Playwright, Selenium, and Appium ([KaneAI](https://www.testmuai.com/kane-ai/)). This is the clearest "local desktop runner" among commercial tools.

**Autify.** Aximo pricing is credit-based with model multipliers (Sonnet 5.5 at 1x web, 1.5x mobile). Enterprise adds on-prem hosting and desktop testing. "Script generation via MCP" lets coding agents write Playwright, Selenium, or Cypress code that the user owns ([pricing](https://autify.com/pricing)).

**Octomind (shut down).** Octomind's blog posted "A letter to our users, customers and readers" announcing the closure ([letter](https://octomind.dev/blog/a-letter-to-our-users-customers-and-readers/)). The octomind.dev domain did not resolve when I checked on 2026-11-19, so I could not read the letter's date or text directly. It was an AI agent product for Playwright web tests.

**Propolis (acquired).** "Swarms of autonomous browser agents that test for you" that send bug reports with "videos, traces, and reproduction steps" to Slack, Linear, or GitHub. Its YC page says Datadog acquired it ([YC](https://www.ycombinator.com/companies/propolis)). Its own site did not resolve on 2026-11-19.

## Amp Orbs

[Amp Orbs](https://ampcode.com) are "cloud sandboxes where agents run without supervision," with a fresh orb per thread, and agents keep working "after you close your laptop" ([home](https://ampcode.com)). The agent can "install dependencies, run your app, spawn browsers, and test its work end to end," and the docs say to "Tell it to prove that its changes work before you look at them" ([Orbs manual](https://ampcode.com/manual/orbs)). Amp's "Putting an agent in an orb" note describes forwarding browser console output into a server log and saving screenshots and recordings under `.amp/in/artifacts/` ([note](https://ampcode.com/notes/putting-an-agent-in-an-orb)). I found no dedicated QA product or QA skill in Amp's own pages. Orb pricing is per hour by size, from $0.08 (`a1.tiny`) to $2.13 (`a1.3xlarge`), billed per minute, with self-hosted orbs free on Hobby, Individual, and Teams plans ([sizes and costs](https://ampcode.com/docs/orbs/sizes-and-costs)). Orbs look like infrastructure MonkeyPilot could run on, not a competitor.

## Open source building blocks

| Project | What it does | License | Stars (2026-11-19) | Web / mobile | Hosted option and price as of 2026-11-19 |
|---|---|---|---|---|---|
| [Playwright](https://github.com/microsoft/playwright) plus [test agents](https://playwright.dev/docs/test-agents) | Planner writes Markdown plans to `specs/`; Generator writes tests; Healer repairs failing tests | Apache-2.0 | 100.6k | Web | None |
| [Playwright MCP](https://github.com/microsoft/playwright-mcp) | MCP server driving a browser via accessibility snapshots, screenshots, video | Apache-2.0 | 39.9k | Web, mobile emulation | None |
| [browser-use](https://github.com/browser-use/browser-use) | Python library for AI browser agents | MIT | 121.5k | Web | Cloud browsers $0.06/hr, credits pay-as-you-go ([pricing](https://browser-use.com/pricing)) |
| [Stagehand](https://github.com/browserbase/stagehand) | SDK with natural-language act, observe, extract | MIT | 26.1k | Web | Browserbase; pricing not stated on [stagehand.dev](https://www.stagehand.dev/) |
| [Skyvern](https://github.com/Skyvern-AI/skyvern) | AI browser workflow automation | AGPL-3.0 | 23.5k | Web | Hobby $29/mo, Pro $149/mo ([pricing](https://www.skyvern.com/pricing)) |
| [Maestro](https://github.com/mobile-dev-inc/Maestro) | YAML flows for mobile and web UI; Studio desktop app | Apache-2.0 | 16.5k | iOS, Android, web | Cloud $250/device/mo; Local free ([pricing](https://maestro.dev/pricing)) |
| [Midscene](https://github.com/web-infra-dev/midscene) | Vision-based GUI agent and natural-language YAML E2E tests | MIT | 15.6k | Web, Android, iOS, desktop | None |
| [mobile-mcp](https://github.com/mobile-next/mobile-mcp) | MCP server for agents to drive iOS and Android simulators and devices | Apache-2.0 | 10.7k | iOS, Android | None |
| [Shortest](https://github.com/antiwork/shortest) | Plain-English tests in `*.test.ts` files, run by Claude on Playwright | MIT | 5.7k | Web, API | None |
| [Bug0 qa-agent](https://github.com/bug0inc/qa-agent) | Natural-language Playwright steps with Redis caching and self-heal | FSL-1.1-Apache-2.0 | 1.3k | Web | Bug0 managed service |

Notes. The Playwright Planner output is "A Markdown test plan saved as `specs/basic-operations.md`" ([test agents](https://playwright.dev/docs/test-agents)), which is very close to MonkeyPilot's "repo stores the test plans." Midscene's HTML report "records screenshots, inputs, outputs, errors, and Agent replay for every step" ([Midscene](https://midscenejs.com/)), the nearest open source thing to a run archive. Maestro's site does not mention AI test generation ([docs](https://docs.maestro.dev/)); its pricing page lists "Self-healing with local agents" and "Maestro MCP" without detail. Stagehand positions itself away from testing: "Playwright was built for testing, Stagehand is built for agents." Bug0's FSL license is source-available, converting to Apache-2.0 later, not OSI open source today.

## Test case and test plan management

| Tool | What it does | Runs where | Open source | Pricing as of 2026-11-19 |
|---|---|---|---|---|
| [TestRail](https://www.testrail.com/pricing/) | Test case management; AI test case and automation generation, MCP server | Cloud; on-prem on Professional+ | No | Essentials $22, Professional $38, Enterprise $78 per user/mo annual |
| [Qase](https://qase.io/pricing) | Test case management; AI test generation, MCP server, "Quality Supervisor" skills | Cloud | No | Free (4 users); Teams $35/user/mo annual; Enterprise custom |
| [Xray](https://www.getxray.app/) | Jira app; AI creates manual or BDD cases and automation scripts | Jira Cloud (Data Center not stated) | No | Not stated on vendor site; via Atlassian Marketplace |
| [Zephyr](https://smartbear.com/test-management/zephyr/) | Jira-native test management; AI step suggestions, self-healing locators | Jira; on-prem | No | Not stated on vendor site; via Atlassian Marketplace |
| [Testmo](https://www.testmo.com/pricing/) | Manual, automated, and exploratory test management | Cloud | No | Team $59/mo (5 users); Business $249/mo; Enterprise $599/mo |
| [Kiwi TCMS](https://kiwitcms.org/) | Open source test plans, cases, runs; API includes MCP | Self-host Docker or hosted | [GPL-2.0](https://github.com/kiwitcms/kiwitcms) | Self Support $35/mo; Private Tenant $150/mo; Enterprise $600/mo |
| [Testomat.io](https://testomat.io/pricing/) | Test management with Markdown export and import to git | Cloud; on-prem on Enterprise | No | Free (2 users); Professional $27–30/user/mo; Enterprise custom |

Testomat.io is the only vendor I found that sells "test plans as files in the repo." Its CLI exports manual cases as Markdown, and "Pull requests and code reviews in Git allow team members to collaborate on test cases" before the CLI syncs them back ([feature page](https://testomat.io/features/export-import-version-controll-integration/)). The PRs are human-authored; no agent proposes them. None of these tools run the plans with agents. They store plans and results.

## Visual regression and screenshot archives

| Tool | What it does | Open source | Web / mobile | Pricing as of 2026-11-19 |
|---|---|---|---|---|
| [Chromatic](https://www.chromatic.com/pricing) | Visual tests from Storybook (Playwright and Cypress pages linked) | CLI is [MIT](https://github.com/chromaui/chromatic-cli); service no | Desktop browsers; React Native page linked | Free 5k snapshots; Starter $179/mo; Pro $399/mo |
| [Percy](https://www.browserstack.com/pricing?product=percy) (BrowserStack) | Visual testing with a "Visual Review Agent" on paid plans | No | Web; real mobile on Desktop & Mobile plan | Free 5k screenshots; Desktop $199/mo; Desktop & Mobile $599/mo (annual) |
| [Applitools Eyes](https://applitools.com/pricing/) | Visual AI checkpoints | No | Web; real devices add-on | Starter $667/mo annual |
| [Argos](https://argos-ci.com/pricing) | Screenshot review, "100% agent-ready" CLI and API, media sharing to PRs | [MIT](https://github.com/argos-ci/argos) | Any screenshot | Hobby free 5k; Pro $100/mo, 1-year media retention |
| [Lost Pixel](https://www.lost-pixel.com/pricing) | Visual regression; "joining Figma" and "sunsetting the product" | [MIT](https://github.com/lost-pixel/lost-pixel) | Web | Free 7k; Startup $100; Business $250; Scale $670 per month |

These tools archive screenshots per build and diff them. Retention is the key archive number: Percy Free keeps 1 month and Desktop keeps 1 year; Argos Pro keeps 1 year. None ties screenshots to a human-readable test plan or a persona's run.

## Personas and multiplayer

No vendor I checked advertises named personas (everyday, informed, uninformed, bad actor) as a feature. Momentic's Mo takes a brief with test accounts and expected behavior, which is the nearest input ([Mo docs](https://momentic.ai/docs/mo)). Persona-driven agent testing shows up in research instead: an arXiv preprint tests web apps with "9 testing personas across 4 scenarios" using a multi-agent LLM committee ([arXiv 2512.21352](https://arxiv.org/html/2512.21352v1)). Qodex is the only one with a security angle, with OWASP-aligned probes such as SQL injection, XSS, and IDOR ([pricing](https://qodex.ai/pricing)), close to the bad-actor persona.

QA Wolf is the only vendor with explicit multi-user, cross-device flows ([how it works](https://www.qawolf.com/how-it-works)).

## Synthesis

**Crowded.**
1. Running AI agents against a web build from plain-English steps, with self-healing. At least a dozen vendors.
2. Bug reports with video, trace, and reproduction steps sent to issue trackers.
3. Hosted iOS and Android execution from an uploaded build (QA Wolf, Momentic, Spur, KaneAI, QA.tech).
4. Per-PR checks that comment results on the pull request (Meticulous, Ranger, QA.tech, Qodex, Checksum, CodeRabbit Verify).
5. Visual screenshot diffing with build history (Chromatic, Percy, Argos, Applitools).

**Partially covered.**
1. Plans as files in the repo. Playwright Planner writes Markdown specs; Momentic stores YAML; Testomat.io syncs Markdown. None keeps a prose plan current with agent-authored PRs when behavior changes. Checksum and Momentic open PRs for test code and regression tests only.
2. Reading source to cite code in reports. Momentic Mo reads repos read-only, and CodeRabbit Verify reads the repo and the PR diff. CodeRabbit's page does not say whether its reports cite specific code. Others do not state source access.
3. Multiplayer. QA Wolf only.
4. Local or desktop runs. KaneAI CLI, Maestro Studio, Momentic local runs, and the open source tools run locally. None markets an "overnight QA run on my laptop" desktop app.

**Open.**
1. Personas as a first-class concept, including the uninformed user who tests whether the product teaches itself.
2. Agent-maintained human-readable plans: the plan is the source of truth, and the agent proposes plan diffs via PR.
3. A long-term run archive tied to plans and personas, for "how did this screen look in March." Current tools keep 30 days to 1 year, per build, not per plan.
4. Open source and self-host for the whole loop. The open source pieces (Playwright agents, Midscene, Maestro, Shortest, Kiwi TCMS, Argos) each cover one layer. No one ships them as one self-hostable QA function.
5. Seeded-data hooks for plans. No vendor page I read describes a standard hook for seeding app data before a plan runs.

**Closest competitors to study further.**
1. **Momentic.** Repo-stored YAML tests, exploratory Mo agent with source access and draft PRs, web and mobile.
2. **QA Wolf.** Multi-user cross-device flows, agent-reproduced failures, exportable Playwright/Appium, per-run pricing.
3. **Playwright test agents.** Free, open source Planner/Generator/Healer with Markdown plans in `specs/`; the likely base layer and the thing a free alternative would build on.
4. **Checksum.** Agent opens PRs in your repo to keep tests current.
5. **Spur or KaneAI.** Natural-language plans run across web, iOS, and Android; KaneAI adds a local CLI that matches the desktop idea.
