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

  @type answers() :: [readiness: AiTool.readiness() | (-> AiTool.readiness())]

  @doc """
  Makes this fake the calling test's AI tool. An answer can be a function, for a
  test that decides when the answer comes.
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
end
