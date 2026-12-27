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

- **Phoenix v1.8 conventions**, such as the `<Layouts.app flash={@flash} ...>` wrapper and the `<.input>` and `<.icon>` components, are in [`AGENTS.md`](AGENTS.md), with the Phoenix usage rules it links.

## Visual language

- **The look of the app** has its rules in [`docs/visual-language/README.md`](docs/visual-language/README.md) and its exact values in `look.css` beside it. Read the README before you build or change UI.

## Testing

- **Every test module runs `async: true`.** A synchronous test module holds up the suite, because ExUnit runs those one at a time after the asynchronous ones finish. Credo's `Refactor.PassAsyncInTestCases` check requires the option.

- **Test observable behavior through the narrowest public surface.** Prefer a context's public API over its internal modules. Those tests survive refactors.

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
