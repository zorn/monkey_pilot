# Test Coverage

Test coverage in MonkeyPilot is a local tool that you run when you want it. It shows which parts of the code the test suite never exercises. It is not part of `mix precommit` or CI, and it has no threshold. The approach follows [LocalCents](https://github.com/zorn/local_cents/blob/main/docs/testing-coverage.md).

## Run a report

[`excoveralls`](https://hexdocs.pm/excoveralls) provides coverage as a `:test`-only dependency. The HTML report is usually the one you want:

```console
mix coveralls.html
```

It writes `cover/excoveralls.html`. The report shows every source file with each line marked green (covered) or red (not covered). The `cover/` directory is gitignored.

Two variants stay in the terminal:

```console
mix coveralls          # a per-file percentage table
mix coveralls.detail   # the same, plus line-by-line source
```

All three run the full test suite under `MIX_ENV=test`. The `preferred_envs` in `cli/0` of `mix.exs` select that environment for you.

## Why coverage is not a gate

Coverage is useful for one thing: finding whole areas of behavior that have no tests. As a pass or fail gate, it does harm. A percentage gate rewards tests written to move the number, and the cheapest way to move it is to test implementation details. Tests against a context's public API survive refactors. Tests of internal details do not.
