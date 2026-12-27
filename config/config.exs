# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :monkey_pilot,
  ecto_repos: [MonkeyPilot.Repo],
  generators: [timestamp_type: :utc_datetime]

# The data folder says where the database is, so there is no path here.
config :monkey_pilot, MonkeyPilot.Repo,
  # A transaction that only starts to write halfway fails at once when another
  # process is writing. One that asks to write from the start waits its turn.
  default_transaction_mode: :immediate,
  busy_timeout: 5_000

# The AI tool. See `MonkeyPilot.AiTool`.
config :monkey_pilot, ai_tool: MonkeyPilot.AiTool.ClaudeCode

# Configure the endpoint
config :monkey_pilot, MonkeyPilotWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: MonkeyPilotWeb.ErrorHTML, json: MonkeyPilotWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MonkeyPilot.PubSub,
  live_view: [signing_salt: "+oHS2nYA"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :monkey_pilot, MonkeyPilot.Mailer, adapter: Swoosh.Adapters.Local

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  monkey_pilot: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.3.3",
  monkey_pilot: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ],
  storybook: [
    args: ~w(
      --input=assets/css/storybook.css
      --output=priv/static/assets/css/storybook.css
    ),
    cd: Path.expand("..", __DIR__)
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
