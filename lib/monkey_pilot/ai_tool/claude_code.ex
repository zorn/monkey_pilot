defmodule MonkeyPilot.AiTool.ClaudeCode do
  @moduledoc false
  # Runs the user's own Claude Code, and never signs in or out. Only the code in this
  # folder talks to Claude Code.
  #
  # A desktop app does not inherit the `PATH` of the user's shell, so this asks the
  # login shell for it, and then looks in the usual install folders.
  #
  # Tests put stand-ins in place with `MonkeyPilot.ProcessConfig.put/2`, under the
  # key `:claude_code`, as a keyword list with any of `:shell`, `:install_folders`,
  # `:time_limit_ms`, and `:session_time_limit_ms`.

  @behaviour MonkeyPilot.AiTool

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.AiTool.SettingsSession
  alias MonkeyPilot.AiTool.WalkSession
  alias MonkeyPilot.Command
  alias MonkeyPilot.ProcessConfig

  # A folder that does not exist on this system is skipped.
  @install_folders [
    # Claude Code's own installer
    "~/.local/bin",
    "~/.claude/local",
    # Homebrew and npm
    "/opt/homebrew/bin",
    "/home/linuxbrew/.linuxbrew/bin",
    "/usr/local/bin",
    "~/.npm-global/bin",
    # Bun and Volta
    "~/.bun/bin",
    "~/.volta/bin"
  ]

  # For each of the two programs, the login shell and Claude Code. Both normally
  # answer within a second.
  @time_limit_ms 10_000

  # Where Claude Code keeps its sign-in, and which one it uses. Its other variables
  # come from a Claude Code session that MonkeyPilot itself was started from.
  @kept ~r/\ACLAUDE_(CONFIG_DIR|CODE_(OAUTH_TOKEN|USE_\w+|SKIP_\w+_AUTH))\z/

  # For a session that suggests something.
  @session_time_limit_ms :timer.minutes(5)

  @impl AiTool
  def check_readiness do
    case find() do
      {:ok, executable, folders} -> sign_in_status(executable, folders)
      :error -> :could_not_check
      :not_found -> :not_installed
    end
  end

  @impl AiTool
  def suggest_settings(folder) do
    options = [cd: folder, time_limit_ms: setting(:session_time_limit_ms, @session_time_limit_ms)]

    with {:ok, executable, folders} <- find(),
         arguments = SettingsSession.arguments(login_shell()),
         {:ok, output} <-
           Command.run(executable, arguments, [{:env, environment(folders)} | options]) do
      SettingsSession.read(output)
    else
      :timed_out -> {:error, :time_limit}
      _not_found -> {:error, :failed}
    end
  end

  @impl AiTool
  def walk(walk) do
    case find() do
      {:ok, executable, folders} -> WalkSession.run(walk, executable, environment(folders))
      _not_found -> {:error, {:failed, nil}}
    end
  end

  # The answer also holds account details. Only the one value leaves this
  # function, and nothing here may raise, because a crash report could log them.
  defp sign_in_status(executable, folders) do
    with {:ok, output} <- run(executable, ["auth", "status", "--json"], folders),
         {:ok, %{"loggedIn" => signed_in?}} when is_boolean(signed_in?) <- Jason.decode(output) do
      if signed_in?, do: :ready, else: :not_signed_in
    else
      _no_usable_answer -> :could_not_check
    end
  end

  # Returns the folders of a `PATH` too, because Claude Code may need one. An npm
  # install starts `node`, for example.
  defp find do
    install_folders = Enum.map(setting(:install_folders, @install_folders), &Path.expand/1)

    case login_shell_folders() do
      {:ok, folders} ->
        find_in(folders ++ install_folders, folders ++ install_folders, :not_found)

      # Claude Code may be in a folder that only the login shell knows.
      :error ->
        find_in(install_folders, install_folders ++ own_folders(), :error)
    end
  end

  defp find_in(folders, path, otherwise) do
    folders = Enum.filter(folders, &(Path.type(&1) == :absolute))

    case :os.find_executable(~c"claude", folders |> Enum.join(":") |> String.to_charlist()) do
      false -> otherwise
      executable -> {:ok, List.to_string(executable), path}
    end
  end

  # The shell runs as an interactive one too, because many people set their `PATH`
  # in a file that only an interactive shell reads. Its profile may print
  # something, so the two marks show where the answer is. The command has to work
  # in fish as well as in zsh and bash.
  defp login_shell_folders do
    command = "echo MONKEY_PILOT_PATH; printenv PATH; echo MONKEY_PILOT_END"

    with {:ok, output} <- run(login_shell(), ["-l", "-i", "-c", command], own_folders()),
         [_, path] <- Regex.run(~r/MONKEY_PILOT_PATH\r?\n(.+?)\r?\nMONKEY_PILOT_END/, output) do
      {:ok, String.split(path, ":", trim: true)}
    else
      _no_usable_answer -> :error
    end
  end

  defp login_shell, do: setting(:shell, System.get_env("SHELL", "/bin/sh"))

  defp own_folders, do: "PATH" |> System.get_env("") |> String.split(":", trim: true)

  defp run(executable, args, folders) do
    limit = setting(:time_limit_ms, @time_limit_ms)
    Command.run(executable, args, env: environment(folders), time_limit_ms: limit)
  end

  defp environment(folders) do
    parent_session =
      for {name, _value} <- System.get_env(),
          String.starts_with?(name, "CLAUDE"),
          not (name =~ @kept),
          do: {name, nil}

    [{"PATH", Enum.join(folders, ":")} | parent_session]
  end

  defp setting(key, default),
    do: :claude_code |> ProcessConfig.get([]) |> Keyword.get(key, default)
end
