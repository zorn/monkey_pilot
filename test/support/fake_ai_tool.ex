defmodule MonkeyPilot.FakeAiTool do
  @moduledoc """
  Stands in for the AI tool, and gives the answers that the test chose.

      FakeAiTool.use_with(readiness: :not_signed_in)

  Each test has its own answers, and the screens it visits find them. Call
  `use_with/1` again to change the answers for a screen that is already open.
  """

  @behaviour MonkeyPilot.AiTool

  use Boundary, top_level?: true, deps: [MonkeyPilot.AiTool, MonkeyPilot.ProcessConfig]

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.ProcessConfig

  @typedoc """
  One thing that happens in a walk:

    * a tool's name with its arguments, which are written with atoms and arrive as the
      JSON of the real AI tool does
    * something that the AI tool reports
    * a function, which gets a function that calls a tool and returns its result as text
    * the end of the walk, before the end of the script
  """
  @type event() ::
          {String.t(), map()}
          | {:model, String.t()}
          | {:usage_usd, float()}
          | ((String.t(), map() -> {:ok | :error, String.t()}) -> term())
          | {:end, AiTool.walk_end()}

  @type answers() :: [
          readiness: AiTool.readiness() | (-> AiTool.readiness()),
          walk: [event()]
        ]

  # Follows the outline that a new test plan starts with.
  @finished_walk [
    {"record_result", %{expected_result: 1, status: "met", observed: "It was there."}},
    {"finish_run", %{}}
  ]

  @doc """
  Makes this fake the calling test's AI tool. An answer can be a function, for a
  test that decides when the answer comes.

  `:walk` is a script. Its tools are the real ones, so what they do is saved and shown.
  Without a script, the persona meets the one expected result of a new test plan.
  """
  @spec use_with(answers()) :: :ok
  def use_with(answers) do
    :ok = ProcessConfig.put(:fake_ai_tool, answers)
    ProcessConfig.put(:ai_tool, __MODULE__)
  end

  @impl AiTool
  def check_readiness do
    case :fake_ai_tool |> ProcessConfig.fetch!() |> Keyword.fetch!(:readiness) do
      answer when is_function(answer, 0) -> answer.()
      answer -> answer
    end
  end

  @impl AiTool
  def walk(walk) do
    script = :fake_ai_tool |> ProcessConfig.fetch!() |> Keyword.get(:walk, @finished_walk)
    Enum.find_value(script, :ok, &play(&1, walk))
  end

  defp play({:end, walk_end}, _walk), do: walk_end

  defp play({kind, _value} = report, walk) when is_atom(kind) do
    _ = walk.report.(report)
    nil
  end

  defp play({tool, arguments}, walk) do
    _ = call(walk, tool, arguments)
    nil
  end

  defp play(function, walk) when is_function(function, 1) do
    _ = function.(&call(walk, &1, &2))
    nil
  end

  defp call(walk, tool, arguments) do
    {ok_or_error, content} =
      walk.call_tool.(tool, arguments |> Jason.encode!() |> Jason.decode!())

    {ok_or_error, if(is_binary(content), do: content, else: text(content))}
  end

  defp text(content), do: Enum.map_join(content, "\n", fn {kind, value} -> text(kind, value) end)
  defp text(:text, text), do: text
  defp text(:jpeg, _image), do: "(a picture)"
end
