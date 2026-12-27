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

  @typep settings_answer() :: {:ok, map()} | {:error, AiTool.session_error()}

  @type answers() :: [
          readiness: AiTool.readiness() | (-> AiTool.readiness()),
          settings: settings_answer() | (Path.t() -> settings_answer())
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

  `:settings` needs only the settings that it suggests. Without it, the fake finds
  nothing in the repo.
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
  def suggest_settings(folder) do
    answer =
      case :fake_ai_tool |> ProcessConfig.fetch!() |> Keyword.get(:settings, {:ok, %{}}) do
        answer when is_function(answer, 1) -> answer.(folder)
        answer -> answer
      end

    with {:ok, settings} <- answer, do: {:ok, Map.merge(@no_settings, settings)}
  end
end
