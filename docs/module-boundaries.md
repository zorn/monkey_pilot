# Module Boundaries

MonkeyPilot uses the [`boundary`](https://hexdocs.pm/boundary) library to keep its domain contexts isolated from one another and from the web layer. This document explains the rule, how the boundaries are arranged, and how a new context declares its own. The setup follows [Flick](https://github.com/zorn/flick/blob/main/docs/module-boundaries.md) and [LocalCents](https://github.com/zorn/local_cents/blob/main/docs/module-boundaries.md).

## The rule

> Call sites must go through a context's public API module. The context's internals are off-limits from the outside.

Without enforcement, nothing stops a LiveView from calling a helper buried inside a context. That couples the caller to an implementation detail, so a later change to the context breaks call sites it never promised to support.

Boundary turns the rule into a compile-time check. Each boundary lists the boundaries it may call (`deps`) and the modules of its own that others may call (`exports`). A reference that breaks either list is a compiler warning. `mix precommit` compiles with `--warnings-as-errors`, so the warning fails the build.

## The boundaries in this app

Every module belongs to exactly one boundary, chosen by its name. Each boundary declares itself with `use Boundary` in its root module.

| Boundary | Declared in | Exports | May depend on |
|---|---|---|---|
| `MonkeyPilot` | `lib/monkey_pilot.ex` | — | — |
| `MonkeyPilot.Command` | `lib/monkey_pilot/command.ex` | — | — |
| `MonkeyPilot.ProcessConfig` | `lib/monkey_pilot/process_config.ex` | — | — |
| `MonkeyPilot.Repo` | `lib/monkey_pilot/repo.ex` | — | `MonkeyPilot.ProcessConfig` |
| `MonkeyPilot.DataFolder` | `lib/monkey_pilot/data_folder.ex` | — | `MonkeyPilot.ProcessConfig`, `MonkeyPilot.Repo` |
| `MonkeyPilot.TargetApps` | `lib/monkey_pilot/target_apps.ex` | `Preparation`, `Release`, `SettingsSuggester`, `SettingsSuggestion`, `TargetApp` | `MonkeyPilot.AiTool`, `MonkeyPilot.Command`, `MonkeyPilot.DataFolder`, `MonkeyPilot.ProcessConfig`, `MonkeyPilot.Repo` |
| `MonkeyPilot.TestPlans` | `lib/monkey_pilot/test_plans.ex` | `TestPlan` | `MonkeyPilot.DataFolder`, `MonkeyPilot.Repo`, `MonkeyPilot.TargetApps` |
| `MonkeyPilot.AiTool` | `lib/monkey_pilot/ai_tool.ex` | — | `MonkeyPilot.Command`, `MonkeyPilot.ProcessConfig` |
| `MonkeyPilot.Captures` | `lib/monkey_pilot/captures.ex` | — | `MonkeyPilot.DataFolder` |
| `MonkeyPilot.Browser` | `lib/monkey_pilot/browser.ex` | `Action`, `Page` | `MonkeyPilot.Captures`, `MonkeyPilot.DataFolder`, `MonkeyPilot.ProcessConfig`, `Playwright` |
| `MonkeyPilot.TestRuns` | `lib/monkey_pilot/test_runs.ex` | `Action`, `ExpectedResult`, `Finding`, `PlanOutline`, `Step`, `TestRun` | `MonkeyPilot.AiTool`, `MonkeyPilot.Browser`, `MonkeyPilot.Captures`, `MonkeyPilot.DataFolder`, `MonkeyPilot.ProcessConfig`, `MonkeyPilot.Repo`, `MonkeyPilot.TargetApps`, `MonkeyPilot.TestPlans` |
| `MonkeyPilotWeb` | `lib/monkey_pilot_web.ex` | `Endpoint`, `Telemetry` | `MonkeyPilot.AiTool`, `MonkeyPilot.Captures`, `MonkeyPilot.ProcessConfig`, `MonkeyPilot.TargetApps`, `MonkeyPilot.TestPlans`, `MonkeyPilot.TestRuns` |
| `MonkeyPilot.Application` | `lib/monkey_pilot/application.ex` | — | `MonkeyPilot.DataFolder`, `MonkeyPilot.ProcessConfig`, `MonkeyPilot.TargetApps`, `MonkeyPilot.TestRuns`, `MonkeyPilotWeb` |
| `Storybook` | `lib/storybook.ex` | — | Not checked |

`MonkeyPilot.AiTool`, `MonkeyPilot.Browser`, `MonkeyPilot.Captures`, `MonkeyPilot.DataFolder`, `MonkeyPilot.TargetApps`, `MonkeyPilot.TestPlans`, and `MonkeyPilot.TestRuns` are domain contexts. `MonkeyPilot.Command`, `MonkeyPilot.ProcessConfig`, and `MonkeyPilot.Repo` are shared infrastructure that any context may depend on. The web layer never depends on `MonkeyPilot.Repo`, so a screen reaches the database only through a context.

In a test build, the modules in `test/support/`, such as `MonkeyPilot.TestDataFolder`, are top-level boundaries too. The parts of `MonkeyPilot.TestTargetApp` belong to its boundary.

A boundary's root module is always callable by a boundary that depends on it. That module is the public API. `exports` only adds more modules to the public surface, such as the structs a context hands to its callers.

The root `MonkeyPilot` boundary exports nothing, and nothing depends on it. It holds shared infrastructure, such as `MonkeyPilot.Mailer`, that no other boundary may call.

A boundary can depend only on a sibling, its parent, or a dependency of an ancestor, and it sees only what that boundary exports. A module left inside the root `MonkeyPilot` boundary is therefore unreachable. That is why each context is a top-level boundary, even though its name sits under `MonkeyPilot.*`.

`MonkeyPilot.Application` is top-level so that it can depend on `MonkeyPilot.DataFolder`, `MonkeyPilot.ProcessConfig`, `MonkeyPilot.TargetApps`, `MonkeyPilot.TestRuns`, and `MonkeyPilotWeb` to build the supervision tree.

`Storybook` claims the modules that Phoenix Storybook compiles from the stories in `storybook/`. They only present components in development, so their calls are not checked.

### Alias references are checked too

`mix.exs` sets `boundary: [default: [check: [aliases: true]]]`. By default, Boundary checks only function calls and struct expansions. A module named as a plain value, such as a Gettext backend in `use Gettext, backend: MonkeyPilotWeb.Gettext`, escapes that check. With alias checks on, a domain module that names any `MonkeyPilotWeb` module fails the build.

### Playwright is checked too

`mix.exs` also sets `apps: [:playwright]`, so Boundary checks calls to that library. Only `MonkeyPilot.Browser` lists `Playwright` in its `deps`, so a call from anywhere else fails the build.

## Adding a new context

1. Create the context's public API module, for example `lib/monkey_pilot/test_plans.ex`.
2. Declare it as a top-level boundary, and export only the data types that cross the boundary:

   ```elixir
   defmodule MonkeyPilot.TestPlans do
     use Boundary, top_level?: true, deps: [MonkeyPilot.Repo], exports: [TestPlan]
   end
   ```

   Add `MonkeyPilot.DataFolder` to its `deps` when it sends messages between processes or keeps files.

3. Add it to the `deps` of each boundary that calls it, for example in `lib/monkey_pilot_web.ex`:

   ```elixir
   use Boundary, deps: [MonkeyPilot.TargetApps, MonkeyPilot.TestPlans], exports: [Endpoint, Telemetry]
   ```

4. If the context needs a module from the root `MonkeyPilot` boundary, such as `MonkeyPilot.Mailer`, promote that module to a top-level leaf boundary instead of exporting it from `MonkeyPilot`.

5. Update the table above.

## See a violation

Call the mailer from a LiveView, for example in `lib/monkey_pilot_web/live/home_live.ex`:

```elixir
def mount(_params, _session, socket) do
  _ = MonkeyPilot.Mailer.deliver(Swoosh.Email.new())
  {:ok, socket}
end
```

Then run `mix compile --warnings-as-errors`. The build fails with a warning that names the forbidden reference:

```text
warning: forbidden reference to MonkeyPilot.Mailer
  (references from MonkeyPilotWeb to MonkeyPilot are not allowed)
```

Revert the demo edit afterward.

## Useful commands

```console
# Print every boundary with its exports and deps.
mix boundary.spec

# Show external (library) dependencies grouped by boundary.
mix boundary.find_external_deps

# Generate Graphviz .dot files of the boundaries.
mix boundary.visualize
```

## Troubleshooting

**`unknown module X is listed as an export`**: an incremental compile can report an exported module as unknown when only the boundary file recompiled. This is a [known Boundary issue](https://github.com/sasa1977/boundary/issues/72). A clean compile resolves it:

```console
mix clean && mix compile
```
