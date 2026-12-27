# Coding standards

How code is written in MonkeyPilot. This file is an index. When a rule already has an authoritative home, such as a guide or a decision, this file links there instead of restating it. A rule with no other home is written out here in full.

Links run one way: `AGENTS.md` points here, and this file points onward. Keep it current as conventions land. When a rule gets its own guide or decision, replace its text here with a link.

The list starts small on purpose. It grows from conventions the code actually follows, not from conventions planned in advance.

## Elixir and Phoenix

- **`@impl` names the behaviour, never `true`.** Write `@impl Application`, `@impl Supervisor`, `@impl Phoenix.LiveView`, and so on. The module name says which contract a callback belongs to. Credo's `Readability.ImplTrue` check enforces this.

- **Public functions have a `@spec`.** Credo's `Readability.Specs` check enforces this. For a function component, alias the LiveView types once and use the short form:

  ```elixir
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @spec my_component(Socket.assigns()) :: Rendered.t()
  def my_component(assigns) do
  ```

- **Discard an ignored return with `_ = expr`.** When a call's result does not matter, bind it to `_` so the choice is explicit.

- **Phoenix v1.8 conventions**, such as the `<Layouts.app flash={@flash} ...>` wrapper and the `<.icon>` component, are in [`AGENTS.md`](AGENTS.md), with the Phoenix usage rules it links.

## Data

- **Add a migration with `mix ecto.gen.migration <name>`, and restart the app to run it.** MonkeyPilot migrates its own database when it starts, after it locks the data folder and makes a backup. `mix ecto.migrate` refuses to run, because it would skip both.

- **Everything global belongs to a data folder.** That covers the database, files, limits, and PubSub topics. Send messages with `subscribe/1` and `broadcast/2` in `MonkeyPilot.DataFolder`, never with `Phoenix.PubSub`. A long-lived process is given its data folder when it starts, as that module's docs show. When there may be only one of a process in each data folder, name it with `via/2`.

## Visual language

- **The look of the app** has its rules in [`docs/visual-language/README.md`](docs/visual-language/README.md) and its exact values in `look.css` beside it. Read the README before you build or change UI.

## Joystick

Joystick is the component library in `lib/monkey_pilot_web/joystick/`. Phoenix Storybook shows it at `/storybook` in development.

- **A component goes in one of three tiers.** Elements are the smallest parts and know nothing of the domain. Composites know the domain. Layouts arrange whatever they are given.

- **A component is not done until it has a story** in the same tier under `storybook/`. A test fails when one is missing.

- **The library holds only what the app renders.** A component arrives with the first screen that needs it.

- **An attribute that takes an already formatted value ends in `_display`.**

- **Colors are named by their job.** `joystick.css` takes its values from the visual language's `look.css`, and Tailwind's own palette is turned off. Add a color there with a name for its job, and to the Colors story.

- **There is no npm.** Outside JS and CSS is vendored in `assets/vendor/`.

- **Storybook gets the app's Content-Security-Policy**, which blocks a story with `container: :iframe`. Give a story that needs a certain size a styled `:div` container.

## Testing

- **Every test module runs `async: true`.** A synchronous test module holds up the suite, because ExUnit runs those one at a time after the asynchronous ones finish. Credo's `Refactor.PassAsyncInTestCases` check requires the option.

- **Each test has its own data folder.** Use `MonkeyPilotWeb.FeatureCase` to drive the screens, which suits most tests, `MonkeyPilotWeb.ConnCase` for a bare request, and `MonkeyPilot.DataCase` for a context's API. Each test gets a real, migrated SQLite database, so there is no Ecto sandbox. To swap another global setting, such as a fake, read it with `MonkeyPilot.ProcessConfig` and `put/2` the fake in the test.

- **Test observable behavior through the narrowest public surface.** Prefer a context's public API over its internal modules. Those tests survive refactors.

- **The real browser has its own suite,** `mix test --only browser`, which `mix precommit` and CI leave out. Run it after a change to `MonkeyPilot.Browser` or an upgrade of `playwright_ex`. Every other test gets a fake browser. See [`docs/browser-tests.md`](docs/browser-tests.md).

- **A change to what the persona is told, or to its tools, needs a real walk.** The tests use a fake AI tool, so they can't judge it. See [`docs/real-walk.md`](docs/real-walk.md).

- **Coverage is a local tool, not a gate.** See [`docs/testing-coverage.md`](docs/testing-coverage.md).

## Architecture

- **Module boundaries.** Each context is a top-level boundary that exports only its API. See [`docs/module-boundaries.md`](docs/module-boundaries.md).

- **Decisions.** Architecture decisions live in [`docs/adr/`](docs/adr/). Write one only when a choice is hard to reverse, surprising without context, and the result of a real trade-off. Never rewrite an existing decision. See [`docs/adr/about.md`](docs/adr/about.md).

- **Content-Security-Policy.** The `:browser` pipeline in `lib/monkey_pilot_web/router.ex` sets a strict policy. An inline `<script>` needs the `nonce={@csp_nonce}` attribute, and an outside source needs an entry in the policy. Keep the policy a string literal, because Sobelow reads it statically.

## Static analysis

- **`mix precommit` must pass before a change is done.** The `precommit` alias in [`mix.exs`](mix.exs) lists the exact checks.

- **A Credo skip carries a reason.** When a check is wrong for one file, turn it off for that file with a `# credo:disable-for-this-file` comment and say why. The skips on generated Phoenix files are tracked in [#3](https://github.com/zorn/monkey_pilot/issues/3).

## Commits and pull requests

- Commits and pull requests carry no AI attribution or co-authorship trailers. Attribution goes to the human author.
- Pull request titles follow Conventional Commits with a lowercase subject, such as `feat: add the test plan editor`.
