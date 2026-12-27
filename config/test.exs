import Config

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :monkey_pilot, MonkeyPilotWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "eHMdwV2RNIKK7J39dj4V394h/uhwFd+kZSltV15KJcAujAk4T9OnpeQ2XrCWi3re",
  server: false

# In test we don't send emails
config :monkey_pilot, MonkeyPilot.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# The endpoint PhoenixTest drives in feature tests.
config :phoenix_test, :endpoint, MonkeyPilotWeb.Endpoint

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

# Tests build no assets, and Storybook would warn about its missing stylesheet
# on every request.
config :monkey_pilot, MonkeyPilotWeb.Storybook, css_path: nil
