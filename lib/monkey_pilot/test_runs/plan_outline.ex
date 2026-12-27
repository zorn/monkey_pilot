defmodule MonkeyPilot.TestRuns.PlanOutline do
  @moduledoc """
  Reads the steps and the expected results out of a test plan's Markdown.

  A step is a heading that starts with a number, such as `## 1. Save a draft`. A plan
  without any uses its numbered list instead. An expected result is a line that starts
  with "Expect:" or "Expected:", bold or not, in the step above it. Both are counted
  from 1, whatever numbers the user wrote.

  The user writes the plan by hand, so a plan may have neither.
  """

  @heading ~r/^\#{2,6}[ \t]+\d+[.)][ \t]+(.+?)[ \t#]*$/
  @list_item ~r/^\d+[.)][ \t]+(.+?)[ \t]*$/
  @expected ~r/^\s*(?:(?:[-*+]|\d+[.)])[ \t]+)?(?:\*\*|__)?Expect(?:ed)?(?: result)?(?::(?:\*\*|__)?|(?:\*\*|__):)[ \t]*(\S.*?)\s*$/i

  # Anything else goes on with the line above it, as in Markdown.
  @new_block ~r/^\s*(?:$|[-*+][ \t]|\d+[.)][ \t]|#|>|```)/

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
    lines = String.split(text, ~r/\r?\n/)
    step = if Enum.any?(lines, &(&1 =~ @heading)), do: @heading, else: @list_item

    outline =
      Enum.reduce(lines, %{steps: [], expected_results: [], open?: false}, &read(&1, &2, step))

    %{
      steps: Enum.reverse(outline.steps),
      expected_results: Enum.reverse(outline.expected_results)
    }
  end

  defp read(line, %{steps: steps, expected_results: expected_results} = outline, step) do
    cond do
      match = Regex.run(@expected, line) ->
        expected_result = %{
          number: length(expected_results) + 1,
          step: if(steps != [], do: length(steps)),
          text: Enum.at(match, 1)
        }

        %{outline | expected_results: [expected_result | expected_results], open?: true}

      match = Regex.run(step, line) ->
        title = Enum.at(match, 1)
        %{outline | steps: [%{number: length(steps) + 1, title: title} | steps], open?: false}

      outline.open? and not (line =~ @new_block) ->
        [%{text: text} = last | earlier] = expected_results
        text = text <> " " <> String.trim(line)
        %{outline | expected_results: [%{last | text: text} | earlier]}

      true ->
        %{outline | open?: false}
    end
  end
end
