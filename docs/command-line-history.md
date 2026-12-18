# Command Line History

A place to record generator or other prompts used to create notable files.

## December 18, 2026

New Phoenix project, generated with Phoenix installer v1.8.19 on Elixir 1.20.4 and Erlang/OTP 29.

```
mix archive.install hex phx_new
mix phx.new monkey_pilot --no-ecto
```

We skip the default Ecto setup because MonkeyPilot starts as a desktop app with no Postgres database. Persistence comes later, as a custom Ecto setup, probably on SQLite.
