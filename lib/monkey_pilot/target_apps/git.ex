defmodule MonkeyPilot.TargetApps.Git do
  @moduledoc """
  Asks Git about a target app's folder. It never changes the repo.
  """

  @type problem() :: :git_not_found | {:git, String.t()}

  # Git obeys these before the folder it runs in. A hook sets them, for example.
  @env [
    {"GIT_DIR", nil},
    {"GIT_WORK_TREE", nil},
    {"GIT_INDEX_FILE", nil},
    {"GIT_COMMON_DIR", nil},
    # Without this, even a question can write to the index.
    {"GIT_OPTIONAL_LOCKS", "0"},
    # `MonkeyPilot.TargetApps.Folder` reads Git's messages.
    {"LC_ALL", "C"}
  ]

  @doc "Runs Git in `folder`, which must exist, and returns what it said."
  @spec ask(Path.t(), [String.t()]) :: {:ok, String.t()} | {:error, problem()}
  def ask(folder, arguments) do
    case System.cmd("git", arguments, cd: folder, env: @env, stderr_to_stdout: true) do
      {output, 0} -> {:ok, String.trim(output)}
      {output, _status} -> {:error, {:git, String.trim(output)}}
    end
  rescue
    error in ErlangError ->
      if error.original == :enoent,
        do: {:error, :git_not_found},
        else: reraise(error, __STACKTRACE__)
  end
end
