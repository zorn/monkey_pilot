defmodule MonkeyPilot.TestRuns.PlanOutline do
  @moduledoc """
  Reads the steps and the expected results out of a test plan's Markdown.

  A step is a heading that starts with a number, such as `## 1. Save a draft`. A plan
  without any uses its numbered list instead. An expected result is a line that starts
  with "Expect:" or "Expected:", bold or not, in the step above it. Both are counted
  from 1, whatever numbers the user wrote. A code block has neither.

  The user writes the plan by hand, so a plan may have neither.
  """

  @heading ~r/^\#{2,6}[ \t]+\d+[.)][ \t]+(.+?)[ \t#]*$/
  @list_item ~r/^\d+[.)][ \t]+(.+?)[ \t]*$/
  @expected ~r/^\s*(?:(?:[-*+]|\d+[.)])[ \t]+)?(?:\*\*|__)?Expect(?:ed)?(?: result)?(?::(?:\*\*|__)?+|(?:\*\*|__):)[ \t]*(\S.*?)\s*$/i

  # Anything else goes on with the line above it, as in Markdown.
  @new_block ~r/^\s*(?:$|[-*+][ \t]|\d+[.)][ \t]|#|>|```)/

  # The start of a code block, which can be in a list.
  @fence ~r/^\s*(?:(?:[-*+]|\d+[.)])[ \t]+)?(`{3,}(?=[^`]*$)|~{3,})/

  @type step() :: %{number: pos_integer(), title: String.t()}
  @type expected_result() :: %{
          number: pos_integer(),
          step: pos_integer() | nil,
          text: String.t()
        }
  @type t() :: %{steps: [step()], expected_results: [expected_result()]}

  @doc "Returns the steps and the expected results of the test plan `text`, in order."
  @spec parse(String.t()) :: t()
  def parse(text) do
    lines = text |> String.split(~r/\r?\n/) |> without_code()
    step = if Enum.any?(lines, &(&1 =~ @heading)), do: @heading, else: @list_item

    outline =
      Enum.reduce(lines, %{steps: [], expected_results: [], open?: false}, &read(&1, &2, step))

    %{
      steps: Enum.reverse(outline.steps),
      expected_results: Enum.reverse(outline.expected_results)
    }
  end

  # Leaves a blank line for each line of a code block.
  defp without_code(lines) do
    {lines, _fence} =
      Enum.map_reduce(lines, nil, fn line, fence ->
        cond do
          fence -> {"", if(closes?(line, fence), do: nil, else: fence)}
          match = Regex.run(@fence, line) -> {"", Enum.at(match, 1)}
          true -> {line, nil}
        end
      end)

    lines
  end

  # A fence of the same characters, at least as long, with nothing after it.
  defp closes?(line, fence) do
    line = String.trim(line)
    String.starts_with?(line, fence) and String.trim(line, String.first(fence)) == ""
  end

  defp read(line, outline, step) do
    cond do
      match = Regex.run(@expected, line) ->
        add_expected_result(outline, Enum.at(match, 1))

      match = Regex.run(step, line) ->
        added = %{number: length(outline.steps) + 1, title: Enum.at(match, 1)}
        %{outline | steps: [added | outline.steps], open?: false}

      outline.open? and not (line =~ @new_block) ->
        [last | earlier] = outline.expected_results
        last = %{last | text: last.text <> " " <> String.trim(line)}
        %{outline | expected_results: [last | earlier]}

      true ->
        %{outline | open?: false}
    end
  end

  defp add_expected_result(%{steps: steps, expected_results: earlier} = outline, text) do
    step = if steps != [], do: length(steps)
    added = %{number: length(earlier) + 1, step: step, text: text}
    %{outline | expected_results: [added | earlier], open?: true}
  end
end
