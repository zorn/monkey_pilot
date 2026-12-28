defmodule MonkeyPilot.TestRuns.Step do
  @moduledoc """
  One thing that MonkeyPilot does to get ready for a test run, and how it is going.

  The statuses are those of `t:MonkeyPilot.TargetApps.Preparation.status/0`. While
  `:install_browser` is the current step, `item` and `percent` say how far its download is.
  """

  use Ecto.Schema

  alias MonkeyPilot.TargetApps.Preparation

  @names [:install_browser, :stop, :reset, :start, :open_browser]
  @statuses [:waiting, :now, :done, :failed, :stopped, :not_reached]

  @type name() :: :install_browser | Preparation.step() | :open_browser

  @type t() :: %__MODULE__{
          name: name(),
          status: Preparation.status(),
          item: String.t() | nil,
          percent: 0..100 | nil
        }

  @primary_key false

  embedded_schema do
    field :name, Ecto.Enum, values: @names
    field :status, Ecto.Enum, values: @statuses
    field :item, :string
    field :percent, :integer
  end

  @doc "The steps of a new test run. Only the first one ever has to install the browser."
  @spec all(browser_installed? :: boolean()) :: [t()]
  def all(browser_installed?) do
    names = if browser_installed?, do: @names -- [:install_browser], else: @names
    Enum.map(names, &%__MODULE__{name: &1, status: :waiting})
  end

  @doc "Gives the steps in `statuses` their new status."
  @spec update([t()], [{name(), Preparation.status()}]) :: [t()]
  def update(steps, statuses) do
    Enum.map(steps, &%{&1 | status: Keyword.get(statuses, &1.name, &1.status)})
  end

  @doc "Ends every step that is not over, because the test run is."
  @spec finish([t()], :finished | :failed | :stopped) :: [t()]
  def finish(steps, state) do
    Enum.map(steps, fn
      %{status: :now} = step -> %{step | status: state}
      %{status: :waiting} = step -> %{step | status: :not_reached}
      step -> step
    end)
  end
end
