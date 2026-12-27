defmodule MonkeyPilot.AiTool do
  @moduledoc """
  The AI tool that does MonkeyPilot's thinking, and the only way to reach it.

  This module is both the public API and the behaviour that an AI tool
  implements. The app uses the one in `lib/monkey_pilot/ai_tool/claude_code.ex`,
  the only code that talks to Claude Code, as
  [ADR 0002](https://github.com/zorn/monkey_pilot/blob/main/docs/adr/0002-claude-code-agent-loop.md)
  asks. Work that needs a session with the AI tool, such as walking a test plan,
  gets a callback of its own here.

  A test puts a fake in its place with `MonkeyPilot.ProcessConfig.put/2`, under
  the key `:ai_tool`. A test that names none raises an error, so that no test
  reaches the real Claude Code by accident.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.ProcessConfig]

  alias MonkeyPilot.ProcessConfig

  @typedoc """
  Whether the AI tool can work right now.

    * `:ready` - It is installed, and the user is signed in.
    * `:not_installed` - It is not on this computer, as far as we can find.
    * `:not_signed_in` - It is installed, and it says that nobody is signed in.
    * `:could_not_check` - It gave no usable answer, or none in time.
  """
  @type readiness() :: :ready | :not_installed | :not_signed_in | :could_not_check

  @doc """
  Finds out whether the AI tool is ready. It may take several seconds, so a screen
  calls it outside its own process.
  """
  @callback check_readiness() :: readiness()

  @doc """
  Asks the AI tool whether it is ready.

  A sign-in can expire, so ask again before each use instead of keeping the
  answer.
  """
  @spec check_readiness() :: readiness()
  def check_readiness, do: ai_tool().check_readiness()

  defp ai_tool, do: ProcessConfig.fetch!(:ai_tool)
end
