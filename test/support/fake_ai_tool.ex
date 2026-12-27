defmodule MonkeyPilot.FakeAiTool do
  @moduledoc """
  Stands in for the AI tool, and gives the answers that the test chose.

      FakeAiTool.use_with(readiness: :not_signed_in)

  `config/test.exs` makes it the AI tool of every test, but without answers it raises an
  error. Each test has its own answers, and the screens it visits find them. Call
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

  @typep settings_answer() :: {:ok, map()} | {:error, AiTool.session_error()}

  @type answers() :: [
          readiness: AiTool.readiness() | (-> AiTool.readiness()),
          settings: settings_answer() | (Path.t() -> settings_answer()),
          walk: [event()]
        ]

  # Follows the outline that a new test plan starts with.
  @finished_walk [
    {"record_result", %{expected_result: 1, status: "met", observed: "It was there."}},
    {"finish_run", %{}}
  ]

  # What it suggests when it finds nothing in the repo.
  @no_settings %{
    url: nil,
    shell: nil,
    start_command: nil,
    reset_command: nil,
    starting_state: nil,
    separate_data: false
  }

  @doc """
  Makes this fake the calling test's AI tool. An answer can be a function, for a
  test that decides when the answer comes.

  `:walk` is a script. Its tools are the real ones, so what they do is saved and shown.
  Without a script, the persona meets the one expected result of a new test plan.

  `:settings` needs only the settings that it suggests. Without it, the fake finds
  nothing in the repo.
  """
  @spec use_with(answers()) :: :ok
  def use_with(answers) do
    ProcessConfig.put(:fake_ai_tool, answers)
  end

  # A screen outlives its test for a moment, and can ask just then. Nobody waits for that
  # answer, so its process ends without a word in the log.
  defp answers do
    cond do
      answers = ProcessConfig.get(:fake_ai_tool) -> answers
      test_ended?() -> exit(:shutdown)
      true -> raise "This test needs an AI tool. Call MonkeyPilot.FakeAiTool.use_with/1 first."
    end
  end

  defp test_ended? do
    above = Process.get(:"$callers", []) ++ Process.get(:"$ancestors", [])
    Enum.any?(above, &(is_pid(&1) and not Process.alive?(&1)))
  end

  @impl AiTool
  def check_readiness do
    case Keyword.fetch!(answers(), :readiness) do
      answer when is_function(answer, 0) -> answer.()
      answer -> answer
    end
  end

  @impl AiTool
  def walk(walk) do
    script = Keyword.get(answers(), :walk, @finished_walk)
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

  @impl AiTool
  def suggest_settings(folder) do
    answer =
      case Keyword.get(answers(), :settings, {:ok, %{}}) do
        answer when is_function(answer, 1) -> answer.(folder)
        answer -> answer
      end

    with {:ok, settings} <- answer, do: {:ok, Map.merge(@no_settings, settings)}
  end
end
