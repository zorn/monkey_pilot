import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/monkey_pilot start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.
if System.get_env("PHX_SERVER") do
  config :monkey_pilot, MonkeyPilotWeb.Endpoint, server: true
end

# A copy run from source keeps its data in its checkout. A release has none, and
# its start script always sets `RELEASE_NAME`. This is decided here and not when
# the app compiles, because a new worktree starts with a copy of `_build`.
if !System.get_env("RELEASE_NAME") do
  config :monkey_pilot, :checkout, Path.expand("..", __DIR__)
end

# A git worktree made with worktrunk gets its own port, so several copies of the
# app can run at once. The hooks in github.com/zorn/dotfiles write it to
# `.env.worktree`. The primary checkout has no such file.
worktree_port =
  with :dev <- config_env(),
       {:ok, worktree_env} <- File.read(Path.expand("../.env.worktree", __DIR__)),
       [_line, port] <- Regex.run(~r/^PORT=(\S+)/m, worktree_env) do
    port
  else
    _ -> nil
  end

# An empty `PORT` counts as unset.
shell_port = if System.get_env("PORT") != "", do: System.get_env("PORT")

config :monkey_pilot, MonkeyPilotWeb.Endpoint,
  http: [port: String.to_integer(shell_port || worktree_port || "4140")]

if config_env() == :dev do
  # Reload browser tabs when matching files change.
  config :monkey_pilot, MonkeyPilotWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        # Static assets, except user uploads
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
        # Gettext translations
        ~r"priv/gettext/.*\.po$"E,
        # Router, Controllers, LiveViews and LiveComponents
        ~r"lib/monkey_pilot_web/router\.ex$"E,
        ~r"lib/monkey_pilot_web/(controllers|live|components|joystick)/.*\.(ex|heex)$"E,
        # Stories
        ~r"storybook/.*\.exs$"E
      ]
    ]
end

if config_env() == :prod do
  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :monkey_pilot, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :monkey_pilot, MonkeyPilotWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # The release runs only inside the Tauri desktop shell, so it listens on
      # IPv4 loopback alone, where the shell's window connects. Binding every
      # interface would expose the app, and the placeholder `SECRET_KEY_BASE`
      # in `tauri/src/lib.rs`, to the network.
      # See the documentation on https://bandit.hexdocs.pm/Bandit.html#t:options/0
      # for details about using IPv6 vs IPv4 and loopback vs public addresses.
      ip: {127, 0, 0, 1}
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :monkey_pilot, MonkeyPilotWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://plug.hexdocs.pm/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :monkey_pilot, MonkeyPilotWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.

  # ## Configuring the mailer
  #
  # In production you need to configure the mailer to use a different adapter.
  # Here is an example configuration for Mailgun:
  #
  #     config :monkey_pilot, MonkeyPilot.Mailer,
  #       adapter: Swoosh.Adapters.Mailgun,
  #       api_key: System.get_env("MAILGUN_API_KEY"),
  #       domain: System.get_env("MAILGUN_DOMAIN")
  #
  # Most non-SMTP adapters require an API client. Swoosh supports Req, Hackney,
  # and Finch out-of-the-box. This configuration is typically done at
  # compile-time in your config/prod.exs:
  #
  #     config :swoosh, :api_client, Swoosh.ApiClient.Req
  #
  # See https://swoosh.hexdocs.pm/Swoosh.html#module-installation for details.
end
