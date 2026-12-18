defmodule MonkeyPilot.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  # Top-level, so the supervision tree can start the web layer.
  use Boundary, top_level?: true, deps: [MonkeyPilotWeb]

  use Application

  @impl Application
  def start(_type, _args) do
    children = [
      MonkeyPilotWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:monkey_pilot, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: MonkeyPilot.PubSub},
      # Start a worker by calling: MonkeyPilot.Worker.start_link(arg)
      # {MonkeyPilot.Worker, arg},
      # Start to serve requests, typically the last entry
      MonkeyPilotWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: MonkeyPilot.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl Application
  def config_change(changed, _new, removed) do
    MonkeyPilotWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
