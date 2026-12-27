defmodule MonkeyPilot.TargetApps.Shell do
  @moduledoc """
  Runs a target app's commands the way its developer's terminal would.

  Each command runs through a login shell, so the shell's own setup finds tools
  such as `mix`. It gets a small environment of its own. MonkeyPilot's would
  confuse another app, because it can hold a `PORT` or a `MIX_ENV`.
  """

  alias MonkeyPilot.Command
  alias MonkeyPilot.ProcessConfig

  # Settings of the user's session, which no app owns.
  @kept ~w(HOME USER LOGNAME LANG TMPDIR SSH_AUTH_SOCK)

  # What a login shell starts from, before its own setup adds more.
  @path "/usr/bin:/bin:/usr/sbin:/sbin"

  # A login shell normally answers within a second, but its setup can hang.
  @login_shell_limit_ms 10_000

  @doc "Finds a shell by its name, such as `fish`, or by its full path."
  @spec find(String.t()) :: {:ok, Path.t()} | :error
  def find(shell) do
    case System.find_executable(shell) || ask_login_shell(shell) do
      nil -> :error
      path -> {:ok, path}
    end
  end

  # A desktop app does not get the user's own `PATH`, but their login shell does.
  #
  # The user's own session names the login shell.
  defp ask_login_shell(shell) do
    login_shell = ProcessConfig.get(:login_shell, System.get_env("SHELL"))

    if login_shell && shell =~ ~r/\A[\w.+-]+\z/ do
      [program | arguments] = arguments(login_shell, "command -v #{shell}", :no_input)
      limit_ms = ProcessConfig.get(:login_shell_limit_ms, @login_shell_limit_ms)

      case Command.run(program, arguments, time_limit_ms: limit_ms) do
        {:ok, output} -> last_path(output)
        :timed_out -> nil
      end
    end
  end

  # The shell's own setup can print something first.
  defp last_path(output) do
    path = output |> String.split("\n", trim: true) |> List.last("")
    if Path.type(path) == :absolute, do: System.find_executable(path)
  end

  @doc """
  Starts `command` in `folder`, and returns its port. The port sends its output and
  its exit status to the caller.

  Erlang puts each program that it starts in a process group of its own, whose id
  is the program's process id.

  A command with `:no_input` gets an end of file when it asks a question, so it
  can't wait forever for an answer. A server may take that as a sign to quit, so
  give it `:open_input`.
  """
  @spec open(Path.t(), String.t(), Path.t(), :no_input | :open_input) :: port()
  def open(shell, command, folder, input) do
    [program | arguments] = arguments(shell, command, input)

    Port.open({:spawn_executable, program}, [
      :binary,
      :exit_status,
      :hide,
      :stderr_to_stdout,
      args: arguments,
      cd: folder
    ])
  end

  defp arguments(shell, command, :open_input) do
    ["/usr/bin/env", "-i"] ++ environment(shell) ++ [shell, "-l", "-c", command]
  end

  defp arguments(shell, command, :no_input) do
    ["/bin/sh", "-c", ~S(exec "$@" </dev/null), "sh" | arguments(shell, command, :open_input)]
  end

  defp environment(shell) do
    kept = for name <- @kept, value = System.get_env(name), do: "#{name}=#{value}"
    # Without a language, many tools can't read or print UTF-8.
    language = if System.get_env("LANG"), do: [], else: ["LANG=en_US.UTF-8"]
    kept ++ language ++ ["PATH=#{@path}", "SHELL=#{shell}", "TERM=dumb"]
  end
end
