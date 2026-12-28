defmodule MonkeyPilot.MixProject do
  use Mix.Project

  def project do
    [
      app: :monkey_pilot,
      version: "0.1.0",
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      usage_rules: usage_rules(),
      # `:boundary` must come before `Mix.compilers()`, so its compile tracer
      # sees every cross-module call. See docs/module-boundaries.md.
      compilers: [:boundary, :phoenix_live_view] ++ Mix.compilers(),
      # Checks modules named as plain values too, such as a Gettext backend
      # passed to `use Gettext`, not only function calls and structs. Playwright is
      # checked so that only `MonkeyPilot.Browser` can call it.
      boundary: [default: [check: [aliases: true, apps: [:playwright]]]],
      listeners: [Phoenix.CodeReloader],

      # Routes `mix test --cover` and the `mix coveralls.*` tasks through
      # ExCoveralls. Coverage is a local tool, never a gate. See
      # docs/testing-coverage.md.
      test_coverage: [tool: ExCoveralls],

      # Keeps the PLTs in `_build/plts`, the path the Dialyzer workflow caches.
      # Building them from nothing takes several minutes. Not under `priv`,
      # because `mix release` copies all of `priv` into the desktop app.
      dialyzer: [
        plt_core_path: "_build/plts",
        plt_local_path: "_build/plts"
      ],

      # Docs
      name: "MonkeyPilot",
      source_url: "https://github.com/zorn/monkey_pilot",
      source_ref: "main",
      docs: [
        main: "readme",
        extras: extras(),
        groups_for_extras: groups_for_extras(),
        groups_for_modules: groups_for_modules(),
        # The module-boundaries guide names these hidden (`@moduledoc false`)
        # modules, so ExDoc must not try to autolink them.
        skip_code_autolink_to: ["MonkeyPilot.Application", "Storybook"]
      ]
    ]
  end

  # The decisions are globbed, so a new one publishes without an edit here.
  # `about.md` leads them; `__template.md` does not match the glob on purpose.
  defp extras do
    [
      "README.md",
      "docs/ubiquitous_language.md",
      "docs/module-boundaries.md",
      "docs/testing-coverage.md",
      "docs/browser-tests.md",
      "docs/real-walk.md",
      "docs/command-line-history.md",
      "docs/adr/about.md"
    ] ++ Enum.sort(Path.wildcard("docs/adr/0*.md"))
  end

  defp groups_for_extras do
    [
      Guides: ~r{^docs/[^/]+\.md$},
      Decisions: ~r{docs/adr/}
    ]
  end

  # A module lands in the first group it matches.
  defp groups_for_modules do
    [
      Core: [MonkeyPilot, ~r/^MonkeyPilot\./],
      Joystick: [~r/^MonkeyPilotWeb\.Joystick/],
      Web: [MonkeyPilotWeb, ~r/^MonkeyPilotWeb/]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {MonkeyPilot.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [
        precommit: :test,
        # Coverage reads the compiled `:test` modules, so these run under
        # `MIX_ENV=test`.
        coveralls: :test,
        "coveralls.html": :test,
        "coveralls.detail": :test
      ]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      # For documentation generation.
      {:ex_doc, "~> 0.40.5", only: :dev, runtime: false, warn_if_outdated: true},

      # For installing and configuring packages and for code refactoring with
      # `mix igniter.*` tasks.
      {:igniter, "~> 0.9.0", only: [:dev, :test]},

      # Gathers the `usage-rules.md` files that dependencies ship for AI agents
      # into AGENTS.md. Run `mix usage_rules.sync` after changing usage_rules/0.
      {:usage_rules, "~> 1.3", only: :dev},

      # Lets a coding agent inspect the running dev app over MCP. It runs any
      # code it is sent, so keep it dev-only. See the README.
      {:tidewave, "~> 0.9", only: :dev},

      # Shows each Joystick component on its own page at `/storybook`. The desktop
      # release does not ship it, so nothing in `lib` may need it in prod. See
      # `MonkeyPilotWeb.Storybook`.
      {:phoenix_storybook, "~> 1.5", only: [:dev, :test]},
      # Phoenix Storybook's Markdown library, held below 0.16. From there it
      # no longer brings its own parser, so a clean build of Phoenix Storybook
      # fails. Remove this line once a Phoenix Storybook release handles that.
      {:mdex, "~> 0.15.4", only: [:dev, :test]},

      # For test-driven development: `mix test.watch` reruns tests on save.
      {:mix_test_watch, "~> 1.4", only: [:dev, :test], runtime: false},

      # For the `~M` sigil map shorthand (`~M{conn}` for `%{conn: conn}`), which
      # cuts repetition in test setups.
      {:tiny_maps, "~> 3.0", only: :test, runtime: false},

      # For feature tests that read as user flows (`visit/2`, `click_button/2`,
      # `fill_in/3`, `assert_has/3`).
      {:phoenix_test, "~> 0.14.0", only: :test, runtime: false},

      # For local test coverage reports (`mix coveralls.html`). It stays out of
      # `precommit` and CI, because coverage is never a gate here.
      {:excoveralls, "~> 0.18.5", only: :test, runtime: false},

      # For code style and logic checks.
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},

      # Extra Credo checks for higher-quality Elixir, LiveView, and test code.
      # See https://github.com/Jump-App/credo_checks.
      {:jump_credo_checks, "~> 0.7.1", only: [:dev, :test], runtime: false},

      # Enforces module boundaries at compile time, so each context exposes a
      # public API and keeps its internals private.
      {:boundary, "~> 0.12.1", runtime: false},

      # For security scans of our own code.
      {:sobelow, "~> 0.20.0", only: [:dev, :test], runtime: false},

      # Checks the locked dependencies against known security advisories.
      # Sobelow scans our code, and mix_audit scans `mix.lock`.
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false},

      # Bridges the Elixir app and the Tauri desktop shell in `tauri/`: a
      # PubSub over TCP, plus the Rust crate the shell builds against. See
      # https://hexdocs.pm/elixirkit/tauri.html and ADR 0001.
      {:elixirkit, github: "livebook-dev/elixirkit"},

      # The SQLite database inside the data folder. See ADR 0005.
      {:ecto_sql, "~> 3.15"},
      {:ecto_sqlite3, "~> 0.27.0"},
      # Used by itself too, to lock the data folder and to back up its database.
      {:exqlite, "~> 0.44.0"},

      # Lets a test own what is global in the running app, such as the data
      # folder. See `MonkeyPilot.ProcessConfig`.
      {:process_tree, "~> 0.3.0"},

      # Drives the real browser. Only `MonkeyPilot.Browser.Chromium` calls it. The
      # Hex package named `playwright` is a different library.
      {:playwright, "~> 1.66.0", hex: :playwright_ex},

      # The Phoenix web framework and LiveView, plus dev and test companions.
      {:phoenix, "~> 1.8.19"},
      {:phoenix_html, "~> 4.1"},
      # Turns a changeset into a form, and a missing record into a 404.
      {:phoenix_ecto, "~> 4.7"},
      {:phoenix_live_view, "~> 1.2.0"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_dashboard, "~> 0.9.1"},
      {:lazy_html, ">= 0.1.0", only: :test},

      # For building and serving front-end assets.
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.5", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},

      # For composing and sending email.
      {:swoosh, "~> 1.16"},

      # The project's HTTP client.
      {:req, "~> 0.5"},

      # For collecting and reporting runtime metrics.
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},

      # For internationalization and localization.
      {:gettext, "~> 1.0"},

      # For JSON encoding and decoding.
      {:jason, "~> 1.2"},

      # For clustering nodes through DNS.
      {:dns_cluster, "~> 0.3.1"},

      # The HTTP server that runs the Phoenix endpoint.
      {:bandit, "~> 1.5"}
    ]
  end

  # Configures `mix usage_rules.sync`, which writes a managed section of
  # AGENTS.md. Link mode adds a pointer to each dependency's rules instead of
  # inlining the full text. `:all` picks up every dependency that ships rules.
  defp usage_rules do
    [
      file: "AGENTS.md",
      usage_rules: {:all, link: :markdown}
    ]
  end

  defp explain_migrations(_args) do
    Mix.raise("""
    MonkeyPilot migrates its own database when it starts, after it locks the data \
    folder and makes a backup. Restart the app to run a new migration.\
    """)
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": [
        "compile",
        "tailwind monkey_pilot",
        "tailwind storybook",
        "esbuild monkey_pilot"
      ],
      "assets.deploy": [
        "tailwind monkey_pilot --minify",
        "esbuild monkey_pilot --minify",
        "phx.digest"
      ],
      "ecto.migrate": &explain_migrations/1,
      # Mirrors every check CI runs, fastest first, except the pull request
      # title lint. The steps that call actionlint, Betterleaks, and cargo need
      # those tools installed (see the README).
      precommit: [
        # Runs in a subprocess, as the CI setup action does before it compiles.
        "cmd mix deps.get --check-locked",
        "compile --all-warnings --warnings-as-errors",
        "deps.unlock --check-unused",
        "format",
        "credo --strict",
        # Runs in a subprocess so `xref` checks the dev build, as CI does.
        "cmd sh -c 'MIX_ENV=dev mix xref graph --label compile-connected --fail-above 0'",
        "sobelow --config",
        "deps.audit --ignore-file .deps-audit-ignore",
        # Runs in a subprocess because `compile` drops Hex's tasks from this
        # code path ("task could not be found").
        "cmd mix hex.audit",
        # Lints the GitHub workflows, as the Actionlint workflow does.
        "cmd actionlint",
        # Scans for secrets as the Secret Scan job does: the committed
        # history, staged and unstaged changes, and new untracked files.
        "cmd bin/secret-scan",
        # Runs in a subprocess because ExDoc is a dev-only dependency.
        "cmd sh -c 'MIX_ENV=dev mix docs --warnings-as-errors'",
        # The Rust Quality workflow's checks for the Tauri shell. `cargo fmt`
        # fixes formatting, as `format` does above. The Tauri build script
        # needs `target/rel` to exist.
        "cmd sh -c 'cd tauri && mkdir -p target/rel && cargo fmt && cargo clippy --all-targets -- -D warnings && cargo test'",
        # Runs in a subprocess so Dialyzer checks the dev build, as CI does.
        "cmd sh -c 'MIX_ENV=dev mix dialyzer'",
        "test --warnings-as-errors"
      ]
    ]
  end
end
