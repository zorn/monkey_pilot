defmodule MonkeyPilot.TargetApps.Preparation do
  @moduledoc """
  How far MonkeyPilot is with bringing a target app to its starting state.

  `result` is `nil` until the preparation ends. `command` is the last command that
  ran, and `output` is what it said when it failed.
  """

  alias MonkeyPilot.TargetApps.TargetApp

  @type step() :: :stop | :reset | :start

  @typedoc "A step is `:not_reached` when the preparation ended before it."
  @type status() :: :waiting | :now | :done | :failed | :stopped | :not_reached

  @typedoc """
  Why the target app is not ready.

    * `:folder_missing` - its folder is gone
    * `:shell_not_found` - its shell is not on this computer
    * `:already_answers` - another program uses its URL
    * `{:command_failed, step, exit_status}` - the reset command failed, or the
      start command ended before the app answered
    * `{:no_answer, limit_ms}` - the app did not answer in time
  """
  @type failure() ::
          :folder_missing
          | :shell_not_found
          | :already_answers
          | {:command_failed, :reset | :start, non_neg_integer()}
          | {:no_answer, pos_integer()}

  @type result() :: :ready | :stopped | {:failed, failure()}

  @type t() :: %__MODULE__{
          id: reference(),
          target_app: TargetApp.t(),
          steps: [{step(), status()}],
          command: String.t() | nil,
          output: String.t(),
          result: result() | nil
        }

  @enforce_keys [:id, :target_app]
  defstruct @enforce_keys ++
              [
                steps: [stop: :waiting, reset: :waiting, start: :waiting],
                command: nil,
                output: "",
                result: nil
              ]

  @doc false
  @spec new(TargetApp.t()) :: t()
  def new(target_app), do: %__MODULE__{id: make_ref(), target_app: target_app}

  @doc false
  @spec begin(t(), step()) :: t()
  def begin(preparation, step) do
    steps = preparation.steps |> replace(:now, :done) |> Keyword.replace!(step, :now)
    %{preparation | steps: steps}
  end

  @doc false
  @spec finish(t(), result()) :: t()
  def finish(preparation, result) do
    current =
      case result do
        :ready -> :done
        :stopped -> :stopped
        {:failed, _failure} -> :failed
      end

    steps = preparation.steps |> replace(:now, current) |> replace(:waiting, :not_reached)
    %{preparation | steps: steps, result: result}
  end

  defp replace(steps, from, to) do
    Enum.map(steps, fn {step, status} -> {step, if(status == from, do: to, else: status)} end)
  end
end
