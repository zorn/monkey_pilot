defmodule MonkeyPilotWeb.TestPlanStatus do
  @moduledoc """
  The rule for the status line of a test plan in the sidebar, and of each of its runs in
  the plan column.

  It takes the facts of a run as plain values, so it needs no database.
  """

  use Gettext, backend: MonkeyPilotWeb.Gettext

  @typedoc """
  The last run of a test plan, or the run whose status line this is.

  `test_plan_text` is the run's own copy of the text. `seconds` is how long it has
  taken so far. The others count expected results and bugs.
  """
  @type last_run() :: %{
          required(:test_plan_text) => String.t(),
          required(:state) => :getting_ready | :running | :finished | :stopped | :failed,
          required(:seconds) => non_neg_integer(),
          required(:met) => non_neg_integer(),
          required(:not_met) => non_neg_integer(),
          required(:not_reached) => non_neg_integer(),
          required(:bugs) => non_neg_integer(),
          optional(atom()) => term()
        }

  @typedoc "The kind of mark, as `Joystick.status` takes it, and the words."
  @type line() :: {:never | :now | :met | :problem | :stopped, String.t()}

  @doc """
  Returns the status line of the test plan with the given text.

  A run in progress always shows. Otherwise a test plan needs a rerun when its text
  differs from the text that its last run used.
  """
  @spec line(String.t(), last_run() | nil) :: line()
  def line(_text, nil), do: {:never, gettext("Never run")}
  def line(_text, %{state: :getting_ready}), do: {:now, gettext("Getting ready")}

  def line(_text, %{state: :running, seconds: seconds}) do
    {:now, gettext("Running, %{time}", time: clock(seconds))}
  end

  def line(text, %{test_plan_text: used}) when used != text do
    {:never, gettext("Needs a rerun")}
  end

  def line(_text, %{state: :failed}), do: {:problem, gettext("Failed")}

  def line(_text, %{state: :stopped} = run) do
    {:stopped, Enum.join([gettext("Stopped") | shortfalls(run) ++ bugs(run)], ", ")}
  end

  def line(_text, %{state: :finished} = run) do
    words =
      case shortfalls(run) do
        [] when run.met > 0 -> [gettext("All met")]
        [] -> [gettext("No expected results")]
        shortfalls -> shortfalls
      end

    {finished_kind(run), Enum.join(words ++ bugs(run), ", ")}
  end

  defp finished_kind(%{not_met: not_met, bugs: bugs}) when not_met > 0 or bugs > 0, do: :problem
  defp finished_kind(%{met: met, not_reached: 0}) when met > 0, do: :met
  defp finished_kind(_run), do: :stopped

  defp shortfalls(%{met: met, not_met: not_met, not_reached: not_reached}) do
    total = met + not_met + not_reached

    not_met = not_met > 0 && gettext("%{count} of %{total} not met", count: not_met, total: total)

    not_reached =
      not_reached > 0 &&
        gettext("%{count} of %{total} not reached", count: not_reached, total: total)

    Enum.filter([not_met, not_reached], & &1)
  end

  defp bugs(%{bugs: 0}), do: []
  defp bugs(%{bugs: count}), do: [ngettext("1 bug", "%{count} bugs", count)]

  @doc "Writes seconds as minutes and seconds, such as `0:41`."
  @spec clock(non_neg_integer()) :: String.t()
  def clock(seconds) do
    rest = seconds |> rem(60) |> Integer.to_string() |> String.pad_leading(2, "0")
    "#{div(seconds, 60)}:#{rest}"
  end
end
