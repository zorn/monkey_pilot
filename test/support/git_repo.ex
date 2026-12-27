defmodule MonkeyPilot.GitRepo do
  @moduledoc """
  Makes real Git repos in a temporary folder, for tests that need a target app's
  folder.

  A test's `:tmp_dir` is inside MonkeyPilot's own checkout, so every folder in it
  counts as being in a Git repo. Use `outside_any_repo!/0` for one that is not.
  """

  use Boundary, top_level?: true, deps: []

  # Leaves out the settings of whoever runs the tests, such as signed commits.
  @env [
    {"GIT_CONFIG_GLOBAL", "/dev/null"},
    {"GIT_CONFIG_NOSYSTEM", "1"},
    {"GIT_AUTHOR_NAME", "Test"},
    {"GIT_AUTHOR_EMAIL", "test@example.com"},
    {"GIT_COMMITTER_NAME", "Test"},
    {"GIT_COMMITTER_EMAIL", "test@example.com"},
    {"GIT_DIR", nil},
    {"GIT_WORK_TREE", nil},
    {"GIT_INDEX_FILE", nil}
  ]

  @doc """
  Creates the folder `path` as a repo with one commit, and returns `path`.

    * `:branch` - the name of its branch, `"main"` by default
  """
  @spec create!(Path.t(), keyword()) :: Path.t()
  def create!(path, options \\ []) do
    File.mkdir_p!(path)
    git!(path, ["init", "--quiet", "--initial-branch", Keyword.get(options, :branch, "main")])
    git!(path, ["commit", "--quiet", "--allow-empty", "--message", "Start"])
    path
  end

  @doc "Clones the repo `origin` to `path`, and returns `path`."
  @spec clone!(Path.t(), Path.t()) :: Path.t()
  def clone!(origin, path) do
    git!(origin, ["clone", "--quiet", origin, path])
    path
  end

  @doc "Runs Git in `folder`, and raises when it fails."
  @spec git!(Path.t(), [String.t()]) :: String.t()
  def git!(folder, arguments) do
    {output, 0} = System.cmd("git", arguments, cd: folder, env: @env, stderr_to_stdout: true)
    output
  end

  @doc "Creates an empty folder outside any repo, which is deleted after the test."
  @spec outside_any_repo!() :: Path.t()
  def outside_any_repo! do
    name = "monkey_pilot_test_#{System.pid()}_#{System.unique_integer([:positive])}"
    path = Path.join(System.tmp_dir!(), name)
    File.mkdir_p!(path)
    ExUnit.Callbacks.on_exit(fn -> File.rm_rf!(path) end)
    path
  end
end
