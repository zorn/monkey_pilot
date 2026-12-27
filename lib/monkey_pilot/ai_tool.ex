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

  use Boundary, top_level?: true, deps: [MonkeyPilot.Command, MonkeyPilot.ProcessConfig]

  alias MonkeyPilot.ProcessConfig

  @typedoc """
  Whether the AI tool can work right now.

    * `:ready` - It is installed, and the user is signed in.
    * `:not_installed` - It is not on this computer, as far as we can find.
    * `:not_signed_in` - It is installed, and it says that nobody is signed in.
    * `:could_not_check` - It gave no usable answer, or none in time.
  """
  @type readiness() :: :ready | :not_installed | :not_signed_in | :could_not_check

  @typedoc "A tool that a session may use. `input_schema` is a JSON Schema."
  @type tool() :: %{name: String.t(), description: String.t(), input_schema: map()}

  @typedoc "What a tool returns. The error is a text for the AI."
  @type tool_result() ::
          {:ok, [{:text, String.t()} | {:jpeg, binary()}]} | {:error, String.t()}

  @typedoc """
  A walk through a target app.

    * `:instructions` and `:task` - what the AI is told
    * `:tools` - the only things that it can do
    * `:call_tool` - carries out a tool, by its name and its arguments with string keys.
      The arguments come from an AI, so check them
    * `:report` - gets the name of the model, and the usage so far each time it grows
    * `:usage_limit_usd` - what it may use, at list price
  """
  @type walk() :: %{
          instructions: String.t(),
          task: String.t(),
          tools: [tool()],
          call_tool: (String.t(), term() -> tool_result()),
          report: ({:model, String.t()} | {:usage_usd, float()} -> term()),
          usage_limit_usd: number()
        }

  @typedoc """
  How a walk ended. `:ok` means only that the AI had nothing more to do. A failure has
  what the AI tool said about it, or `nil`.
  """
  @type walk_end() :: :ok | {:error, :usage_limit | {:failed, String.t() | nil}}

  @typedoc """
  What the AI tool suggests for a target app. A setting is `nil` when the code did not
  show it. `:separate_data` says whether the reset leaves the data alone that the
  developer uses in development.
  """
  @type settings() :: %{
          url: String.t() | nil,
          shell: String.t() | nil,
          start_command: String.t() | nil,
          reset_command: String.t() | nil,
          starting_state: String.t() | nil,
          separate_data: boolean()
        }

  @typedoc "Why a session gave no answer. Each session has a limit on its time and its usage."
  @type session_error() :: :time_limit | :usage_limit | :failed

  @doc """
  Reads the code in a folder and suggests the settings of the target app in it. The AI
  tool can only read files there, and it stops when the calling process ends.
  """
  @callback suggest_settings(folder :: Path.t()) :: {:ok, settings()} | {:error, session_error()}

  @doc """
  Finds out whether the AI tool is ready. It may take several seconds, so a screen
  calls it outside its own process.
  """
  @callback check_readiness() :: readiness()

  @doc """
  Walks through a target app with the given tools and nothing else, and returns when the
  AI is done. It has no time limit, and it leaves nothing running when the calling process
  ends.
  """
  @callback walk(walk()) :: walk_end()

  @doc """
  Asks the AI tool whether it is ready.

  A sign-in can expire, so ask again before each use instead of keeping the
  answer.
  """
  @spec check_readiness() :: readiness()
  def check_readiness, do: ai_tool().check_readiness()

  @doc """
  Lets the AI tool walk through a target app, which can take many minutes. To stop it, end
  the process that calls this.
  """
  @spec walk(walk()) :: walk_end()
  def walk(walk), do: ai_tool().walk(walk)

  @doc """
  Asks the AI tool for the settings of the target app in `folder`, which can take up to
  5 minutes and $2 of usage. To stop it, end the process that calls this.

  The answer comes from an AI that read a repo, so check it like something typed in.
  """
  @spec suggest_settings(Path.t()) :: {:ok, settings()} | {:error, session_error()}
  def suggest_settings(folder), do: ai_tool().suggest_settings(folder)

  defp ai_tool, do: ProcessConfig.fetch!(:ai_tool)
end
