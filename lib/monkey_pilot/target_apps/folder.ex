defmodule MonkeyPilot.TargetApps.Folder do
  @moduledoc """
  Checks that a folder can hold a target app, and reads what it suggests for one.

  It only asks Git questions, and never changes the repo.
  """

  @type t() :: %{folder: Path.t(), name: String.t(), expected_branch: String.t()}

  @type problem() ::
          :not_a_full_path | :missing | :not_in_a_git_repo | :git_not_found | {:git, String.t()}

  # Git obeys these before the folder it runs in. A hook sets them, for example.
  @env [
    {"GIT_DIR", nil},
    {"GIT_WORK_TREE", nil},
    {"GIT_INDEX_FILE", nil},
    {"GIT_COMMON_DIR", nil},
    # `inspect/1` reads Git's messages.
    {"LC_ALL", "C"}
  ]

  @spec inspect(String.t()) :: {:ok, t()} | {:error, problem()}
  def inspect(path) do
    with {:ok, folder} <- full_path(path),
         :ok <- check_exists(folder),
         :ok <- check_in_repo(folder) do
      {:ok,
       %{folder: folder, name: Path.basename(folder), expected_branch: default_branch(folder)}}
    end
  end

  # Without this, a relative path would start at MonkeyPilot's own folder.
  defp full_path(path) do
    if Path.type(path) == :absolute or path == "~" or String.starts_with?(path, "~/"),
      do: {:ok, Path.expand(path)},
      else: {:error, :not_a_full_path}
  end

  defp check_exists(folder), do: if(File.dir?(folder), do: :ok, else: {:error, :missing})

  defp check_in_repo(folder) do
    case git(folder, ["rev-parse", "--is-inside-work-tree"]) do
      {:ok, "true"} ->
        :ok

      # Inside a `.git` folder, or a repo without files.
      {:ok, _no} ->
        {:error, :not_in_a_git_repo}

      {:error, {:git, output}} = error ->
        if output =~ "not a git repository", do: {:error, :not_in_a_git_repo}, else: error

      error ->
        error
    end
  end

  # Only a clone records its default branch. Without one, this is a guess that the
  # user can correct.
  defp default_branch(folder) do
    with :error <- remote_default(folder),
         :error <- existing_branch(folder, ["main", "master"]),
         {:error, _detached} <- git(folder, ["symbolic-ref", "--quiet", "--short", "HEAD"]) do
      ""
    else
      {:ok, branch} -> branch
    end
  end

  defp remote_default(folder) do
    case git(folder, ["symbolic-ref", "--quiet", "refs/remotes/origin/HEAD"]) do
      {:ok, "refs/remotes/origin/" <> branch} -> {:ok, branch}
      _none -> :error
    end
  end

  defp existing_branch(folder, names) do
    Enum.find_value(names, :error, fn name ->
      case git(folder, ["show-ref", "--verify", "--quiet", "refs/heads/#{name}"]) do
        {:ok, _nothing} -> {:ok, name}
        _missing -> nil
      end
    end)
  end

  defp git(folder, arguments) do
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
