defmodule MonkeyPilot.TargetApps.StartedProcess do
  @moduledoc """
  The record of one operating system process that MonkeyPilot started for a target
  app and has not stopped yet.

  It is there for the next launch, in case this one crashes. The fields are those of
  `t:MonkeyPilot.TargetApps.Processes.identity/0`.
  """

  use Ecto.Schema

  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.Processes

  @primary_key false

  schema "started_processes" do
    field :pid, :integer, primary_key: true
    field :started_at, :string
  end

  @doc "Lists the recorded processes."
  @spec all() :: [Processes.identity()]
  def all, do: __MODULE__ |> Repo.all() |> Enum.map(&{&1.pid, &1.started_at})

  @doc "Replaces the record."
  @spec replace([Processes.identity()]) :: :ok
  def replace(processes) do
    rows =
      Map.new(processes, fn {pid, started_at} -> {pid, %{pid: pid, started_at: started_at}} end)

    {:ok, _result} =
      Repo.transact(fn ->
        _ = Repo.delete_all(__MODULE__)
        {:ok, Repo.insert_all(__MODULE__, Map.values(rows))}
      end)

    :ok
  end
end
