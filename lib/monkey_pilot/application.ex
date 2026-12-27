# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# The supervision tree has to name everything that it starts.
defmodule MonkeyPilot.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  # Top-level, so the supervision tree can start the web layer.
  use Boundary,
    top_level?: true,
    deps: [
      MonkeyPilot.DataFolder,
      MonkeyPilot.ProcessConfig,
      MonkeyPilot.TargetApps,
      MonkeyPilot.TestRuns,
      MonkeyPilotWeb
    ]

  use Application

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestRuns

  @impl Application
  def start(_type, _args) do
    # Set when the Tauri desktop shell starts the app. See
    # `.claude/rules/rust-tauri.md`.
    pubsub = System.get_env("ELIXIRKIT_PUBSUB")

    children =
      [
        MonkeyPilotWeb.Telemetry,
        {DNSCluster, query: Application.get_env(:monkey_pilot, :dns_cluster_query) || :ignore},
        {Phoenix.PubSub, name: MonkeyPilot.PubSub},
        # Names the processes that belong to a data folder. See `DataFolder.via/2`.
        {Registry, keys: :unique, name: MonkeyPilot.Registry},

        # The bridge to the Tauri shell. Without `ELIXIRKIT_PUBSUB`, as under
        # `mix phx.server` or in tests, it starts with `connect: :ignore` and does
        # nothing, so the Phoenix side runs on its own. When the shell exits,
        # the app stops with it. See https://hexdocs.pm/elixirkit/tauri.html.
        {ElixirKit.PubSub, connect: pubsub || :ignore, on_exit: fn -> System.stop() end}
      ] ++
        data_folder() ++
        [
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

  # Tests turn this off, and open a data folder each.
  defp data_folder do
    if Application.get_env(:monkey_pilot, :open_data_folder, true) do
      # After the bridge, so that the shell can show why the folder was refused,
      # and before anything that reads it.
      [
        %{id: DataFolder, type: :supervisor, start: {__MODULE__, :open_data_folder, []}},
        # Stops what an earlier session left running.
        {TargetApps, []},
        {TargetApps.SettingsSuggester, []},
        # Marks a run that an earlier session left in progress as failed.
        {TestRuns, []}
      ]
    else
      []
    end
  end

  @doc false
  @spec open_data_folder((-> result)) :: result
        when result: Supervisor.on_start() | {:error, String.t()}
  def open_data_folder(open \\ &DataFolder.open/0) do
    with {:error, reason} when is_binary(reason) <- open.() do
      # Tests run a bridge of their own. Without a shell, there is none.
      bridge = ProcessConfig.get(:shell_bridge, ElixirKit.PubSub)
      _ = if Process.whereis(bridge), do: tell_shell(bridge, reason)
      {:error, reason}
    end
  end

  # Waits until the message is sent, because the app is about to stop.
  defp tell_shell(bridge, reason) do
    _ = ElixirKit.PubSub.broadcast(bridge, "messages", "refused:#{reason}")
    _ = :sys.get_state(bridge)
    :ok
  end

  # The port keeps the shell's window on this app, not on another copy.
  defp broadcast_ready do
    {:ok, {_ip, port}} = MonkeyPilotWeb.Endpoint.server_info(:http)
    ElixirKit.PubSub.broadcast("messages", "ready:#{port}")
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl Application
  def config_change(changed, _new, removed) do
    _ = MonkeyPilotWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
