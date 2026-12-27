defmodule MonkeyPilot.TestRuns.Tools do
  @moduledoc """
  The tools that a persona has during a walk: their names, what they are for, and what
  they take. `MonkeyPilot.TestRuns.Walk` carries them out.

  They are the only things that the AI tool can do. See
  [ADR 0004](0004-runner-never-sees-the-code.md).
  """

  alias MonkeyPilot.AiTool

  @text %{type: "string"}
  @ref %{
    type: "string",
    description: "The ref of an element in the newest page text, such as e12"
  }
  @step %{type: "integer", description: "The number of the step in the test plan"}
  @expected_result "The number of the expected result, from the list that came with the test plan"

  @tools [
    {:read_page, "Read the current page as text. Elements you can use have a [ref=...].", %{},
     []},
    {:screenshot, "See the current page as an image. Use it to judge how the page looks.", %{},
     []},
    {:navigate, "Go to a path or a full address in the app.", %{url: @text}, [:url]},
    {:go_back, "Use the browser's back button.", %{}, []},
    {:click, "Click an element.", %{ref: @ref}, [:ref]},
    {:fill, "Replace the text in a field.", %{ref: @ref, text: @text}, [:ref, :text]},
    {:select_option, "Choose an option in a dropdown, by its visible text.",
     %{ref: @ref, option: @text}, [:ref, :option]},
    {:press_key, "Press a key, such as Enter or Tab.", %{key: @text}, [:key]},
    {:wait, "Wait up to 10 seconds, then read the page again.", %{seconds: %{type: "number"}},
     [:seconds]},
    {:start_step, "Say which step of the test plan you are starting.", %{step: @step}, [:step]},
    {:record_result,
     "Record how one expected result turned out. Recording it again replaces the first time.",
     %{
       expected_result: %{type: "integer", description: @expected_result},
       status: %{type: "string", enum: ["met", "not_met", "not_reached"]},
       observed: %{type: "string", description: "What the page showed"}
     }, [:expected_result, :status, :observed]},
    {:report_finding, "Report a bug, a suggestion, or a plan correction.",
     %{
       type: %{type: "string", enum: ["bug", "suggestion", "plan_correction"]},
       step: @step,
       expected_result: %{
         type: "integer",
         description: "#{@expected_result}. Only for a bug that broke an expected result"
       },
       view: %{
         type: "integer",
         description:
           "The number of the view that shows it. The report uses the screenshots of that view"
       },
       title: @text,
       expected: @text,
       happened: @text,
       steps_to_reproduce: %{type: "array", items: @text},
       reproduction: %{
         type: "string",
         enum: ["reproduced", "tried_and_failed", "seen_once", "not_applicable"],
         description: "seen_once means that you did not try again"
       }
     }, [:type, :view, :title, :expected, :happened, :steps_to_reproduce, :reproduction]},
    {:finish_run, "End the run, after every expected result is recorded.", %{}, []}
  ]

  @doc "Lists the tools as `MonkeyPilot.AiTool.walk/1` takes them."
  @spec all() :: [AiTool.tool()]
  def all do
    for {name, description, properties, required} <- @tools do
      %{
        name: Atom.to_string(name),
        description: description,
        input_schema: %{type: "object", properties: properties, required: required}
      }
    end
  end

  @doc """
  Checks a call from the AI tool, and returns the tool with its arguments by their names.
  An argument that may be missing is then `nil`. The error is a sentence for the persona.
  """
  @spec check(String.t(), term()) :: {:ok, {atom(), map()}} | {:error, String.t()}
  def check(name, arguments) when is_map(arguments) do
    case Enum.find(@tools, fn {tool, _, _, _} -> Atom.to_string(tool) == name end) do
      nil ->
        {:error, "There is no tool named #{name}."}

      {tool, _description, properties, required} ->
        checked = Map.new(properties, &check_argument(&1, arguments, required))
        wrong = for {argument, :error} <- checked, do: argument

        if wrong == [],
          do: {:ok, {tool, checked}},
          else: {:error, "Missing or wrong: #{Enum.map_join(wrong, ", ", &to_string/1)}."}
    end
  end

  def check(_name, _arguments), do: {:error, "The arguments must be an object."}

  defp check_argument({name, schema}, arguments, required) do
    value = arguments[Atom.to_string(name)]

    cond do
      value == nil and name not in required -> {name, nil}
      valid?(value, schema) -> {name, value(value, schema)}
      true -> {name, :error}
    end
  end

  defp valid?(value, %{enum: values}), do: value in values
  defp valid?(value, %{type: "string"}), do: is_binary(value)
  defp valid?(value, %{type: "integer"}), do: is_integer(value)
  defp valid?(value, %{type: "number"}), do: is_number(value)

  defp valid?(value, %{type: "array", items: items}),
    do: is_list(value) and Enum.all?(value, &valid?(&1, items))

  # The names in this file, so each atom exists already.
  defp value(value, %{enum: _values}), do: String.to_existing_atom(value)
  defp value(value, _schema), do: value
end
