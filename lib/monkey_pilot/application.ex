defmodule MonkeyPilot.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  # Top-level, so the supervision tree can start the web layer.
  use Boundary, top_level?: true, deps: [MonkeyPilotWeb]

  use Application

  @impl Application
  def start(_type, _args) do
    # Set when the Tauri desktop shell starts the app. See
    # `.claude/rules/rust-tauri.md`.
    pubsub = System.get_env("ELIXIRKIT_PUBSUB")

    children = [
      MonkeyPilotWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:monkey_pilot, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: MonkeyPilot.PubSub},

      # The bridge to the Tauri shell. Without `ELIXIRKIT_PUBSUB`, as under
      # `mix phx.server` or in tests, it starts with `connect: :ignore` and does
      # nothing, so the Phoenix side runs on its own. When the shell exits,
      # the app stops with it. See https://hexdocs.pm/elixirkit/tauri.html.
      {ElixirKit.PubSub, connect: pubsub || :ignore, on_exit: fn -> System.stop() end},

      # Start a worker by calling: MonkeyPilot.Worker.start_link(arg)
      # {MonkeyPilot.Worker, arg},
      # Start to serve requests, typically the last entry
      MonkeyPilotWeb.Endpoint,

      # Once the endpoint is up, tells the Tauri shell it can open its window.
      {Task, fn -> if pubsub, do: broadcast_ready() end}
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: MonkeyPilot.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Sends the port the server is listening on, so the shell opens its window on
  # this app and not on another copy.
  defp broadcast_ready do
    {:ok, {_ip, port}} = MonkeyPilotWeb.Endpoint.server_info(:http)
    ElixirKit.PubSub.broadcast("messages", "ready:#{port}")
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl Application
  def config_change(changed, _new, removed) do
    MonkeyPilotWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
