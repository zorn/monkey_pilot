MonkeyPilot is an open source QA tool for small teams without a tester. Automated test personas walk a web or mobile app before each release, following plain-English test plans that live in the app's repo. Each run captures screenshots, recordings, and bug reports that cite the app's code, and the runs build an archive of how the app changes from release to release. MonkeyPilot is built with Elixir and Phoenix LiveView, and it ships first as a desktop app in a Tauri shell. The app module is `MonkeyPilot` and the web module is `MonkeyPilotWeb`.

## Project guidelines

- **Before you write or edit code, read [`CODING_STANDARDS.md`](CODING_STANDARDS.md).** It is the index of how code is written here, and it links each rule's authoritative home
- Use `mix precommit` alias when you are done with all changes and fix any pending issues
- Add every new CI check to the `precommit` alias in `mix.exs`. `precommit` mirrors every CI check except the pull request title lint, including the Rust, actionlint, and Betterleaks checks, so a green local run predicts a green pull request
- Branch each pull request from an up-to-date `main`, not from whatever is checked out: `git switch main && git pull`, then `git switch -c <name>`. Branching off another feature branch stacks the two, so the new pull request inherits the other's commits.
- Use the already included and available `:req` (`Req`) library for HTTP requests, **avoid** `:httpoison`, `:tesla`, and `:httpc`. Req is included by default and is the preferred HTTP client for Phoenix apps
- The browser pipeline sets a strict Content-Security-Policy in `lib/monkey_pilot_web/router.ex`. A new outside script, analytics snippet, or inline `<script>` is blocked until the policy allows it, so check the browser console for CSP errors when something fails to load. Dev hides `unsafe-eval` and `frame-ancestors` violations, because Tidewave loosens the policy there

### Area-specific conventions

Conventions that matter for only one part of the tree live in `.claude/rules/`. Claude loads them when it reads a matching file, so they stay out of unrelated sessions:

| Rule file | Loads when Claude reads |
|---|---|
| `.claude/rules/rust-tauri.md` | `tauri/**` |

Because they load on read, a session that creates a new file in an area may not have seen them yet. Open the matching rule directly before starting new work there.

### Inspecting the running app

The Tidewave MCP server connects you to the running dev app. Prefer it to guessing from the source:

- `project_eval` runs Elixir code inside the app. Use it to check what a function returns or to reproduce a bug
- `get_logs` reads the app's logs. Use it after a request misbehaves
- `get_docs` and `get_source_location` look up docs and source for the exact dependency versions this project uses

Every call needs the `port` of the running app. Use the `PORT` set in the shell that started the server. Without one, use the `PORT` in `.env.worktree` at the project root. The worktrunk hooks in zorn/dotfiles write that file in each git worktree. Without either, use 4140. Another worktree or app may be running on that port, so a call that connects can still reach the wrong app. Before you trust any result, run `File.cwd!()` through `project_eval` and check that it returns your own project root. If the path differs, or a call cannot connect, ask for the right port. Do not try others.

### Taking a screenshot

`bin/screenshot <url> <output.png> [width] [height]` saves a picture of a page from the running app, and it fails when the page, a frame in it, or a stylesheet does not load, or when a LiveView does not connect. Use it to check how a change looks, instead of writing a browser script. A component is on its own page under `/storybook`, such as `/storybook/elements/button`. Save the picture outside the repo.

### Phoenix v1.8 guidelines

- **Always** begin your LiveView templates with `<Layouts.app flash={@flash} ...>` which wraps all inner content
- The `MyAppWeb.Layouts` module is aliased in the `my_app_web.ex` file, so you can use it without needing to alias it again
- Anytime you run into errors with no `current_scope` assign:
  - You failed to follow the Authenticated Routes guidelines, or you failed to pass `current_scope` to `<Layouts.app>`
  - **Always** fix the `current_scope` error by moving your routes to the proper `live_session` and ensure you pass `current_scope` as needed
- Phoenix v1.8 moved the `<.flash_group>` component to the `Layouts` module. You are **forbidden** from calling `<.flash_group>` outside of the `layouts.ex` module
- `core_components.ex` imports an `<.icon name="hero-x-mark" class="w-5 h-5"/>` component for hero icons. **Always** use the `<.icon>` component for icons, **never** use `Heroicons` modules or similar
- **Build every screen from Joystick**, the app's component library, such as `<Joystick.field>` for a form input and `<Joystick.button>` for a button. See [Joystick](CODING_STANDARDS.md#joystick) before you add or change a component

### JS and CSS guidelines

- **Use Tailwind CSS classes and custom CSS rules** to create polished, responsive, and visually stunning interfaces.
- Tailwindcss v4 **no longer needs a tailwind.config.js** and uses a new import syntax in `app.css`:

      @import "tailwindcss" source(none);
      @source "../css";
      @source "../js";
      @source "../../lib/my_app_web";

- **Always use and maintain this import syntax** in the app.css file for projects generated with `phx.new`
- **Never** use `@apply` when writing raw css
- **Always** manually write your own Tailwind-based components for a unique, world-class design
- Out of the box **only the app.js and app.css bundles are supported**
  - You cannot reference an external vendor'd script `src` or link `href` in the layouts
  - You must import the vendor deps into app.js and app.css to use them
  - **Never write inline <script>custom js</script> tags within templates**

### UI/UX & design guidelines

- **Produce world-class UI designs** with a focus on usability, aesthetics, and modern design principles
- **Follow the [visual language guide](docs/visual-language/README.md).** Only the plane scene animates. The rest of the app changes instantly, so add no transitions
- Ensure **clean typography, spacing, and layout balance** for a refined, premium look
- Focus on **delightful details** like hover effects

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues (`zorn/monkey_pilot`) with the `gh` CLI. See [`docs/agents/issue-tracker.md`](docs/agents/issue-tracker.md).

### Domain docs

Single-context layout: the [`docs/ubiquitous_language.md`](docs/ubiquitous_language.md) glossary and the decisions in [`docs/adr/`](docs/adr/).

<!-- usage-rules-start -->
<!-- igniter-start -->
## igniter usage
_A code generation and project patching framework_

[igniter usage rules](deps/igniter/usage-rules.md)
<!-- igniter-end -->
<!-- mdex-start -->
## mdex usage
_Fast and extensible Markdown for Elixir_

[mdex usage rules](deps/mdex/usage-rules.md)
<!-- mdex-end -->
<!-- phoenix:ecto-start -->
## phoenix:ecto usage
[phoenix:ecto usage rules](deps/phoenix/usage-rules/ecto.md)
<!-- phoenix:ecto-end -->
<!-- phoenix:elixir-start -->
## phoenix:elixir usage
[phoenix:elixir usage rules](deps/phoenix/usage-rules/elixir.md)
<!-- phoenix:elixir-end -->
<!-- phoenix:html-start -->
## phoenix:html usage
[phoenix:html usage rules](deps/phoenix/usage-rules/html.md)
<!-- phoenix:html-end -->
<!-- phoenix:liveview-start -->
## phoenix:liveview usage
[phoenix:liveview usage rules](deps/phoenix/usage-rules/liveview.md)
<!-- phoenix:liveview-end -->
<!-- phoenix:phoenix-start -->
## phoenix:phoenix usage
[phoenix:phoenix usage rules](deps/phoenix/usage-rules/phoenix.md)
<!-- phoenix:phoenix-end -->
<!-- playwright-start -->
## playwright usage
_Elixir client for Playwright: a port of the official JavaScript client._

[playwright usage rules](deps/playwright/usage-rules.md)
<!-- playwright-end -->
<!-- sobelow-start -->
## sobelow usage
_Security-focused static analysis for Elixir & the Phoenix framework_

[sobelow usage rules](deps/sobelow/usage-rules.md)
<!-- sobelow-end -->
<!-- usage_rules-start -->
## usage_rules usage
_A config-driven dev tool for Elixir projects to manage AGENTS.md files and agent skills from dependencies_

[usage_rules usage rules](deps/usage_rules/usage-rules.md)
<!-- usage_rules-end -->
<!-- usage_rules:elixir-start -->
## usage_rules:elixir usage
[usage_rules:elixir usage rules](deps/usage_rules/usage-rules/elixir.md)
<!-- usage_rules:elixir-end -->
<!-- usage_rules:otp-start -->
## usage_rules:otp usage
[usage_rules:otp usage rules](deps/usage_rules/usage-rules/otp.md)
<!-- usage_rules:otp-end -->
<!-- usage-rules-end -->
