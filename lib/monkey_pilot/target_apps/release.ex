defmodule MonkeyPilot.TargetApps.Release do
  @moduledoc """
  Which code is in a target app's folder at one moment.

  `branch` is `nil` when the repo is not on one. `uncommitted_files` counts the files
  with changes that are not in `commit`, and `fingerprint` differs when those changes do.
  It leaves out the contents of files that Git does not track.
  """

  use Ecto.Schema

  alias MonkeyPilot.TargetApps.Git

  @type t() :: %__MODULE__{
          branch: String.t() | nil,
          commit: String.t(),
          uncommitted_files: non_neg_integer(),
          fingerprint: String.t()
        }

  @primary_key false

  embedded_schema do
    field :branch, :string
    field :commit, :string
    field :uncommitted_files, :integer
    field :fingerprint, :string
  end

  @spec read(Path.t()) :: {:ok, t()} | {:error, :folder_missing | Git.problem()}
  def read(folder) do
    with :ok <- check_exists(folder),
         {:ok, commit} <- Git.ask(folder, ["rev-parse", "HEAD"]),
         {:ok, status} <- Git.ask(folder, ["status", "--porcelain", "--untracked-files=all"]),
         {:ok, diff} <- Git.ask(folder, ["diff", "HEAD", "--no-ext-diff", "--binary"]) do
      {:ok,
       %__MODULE__{
         branch: branch(folder),
         commit: commit,
         uncommitted_files: status |> String.split("\n", trim: true) |> length(),
         fingerprint: Base.encode16(:crypto.hash(:sha256, [status, 0, diff]), case: :lower)
       }}
    end
  end

  defp check_exists(folder), do: if(File.dir?(folder), do: :ok, else: {:error, :folder_missing})

  defp branch(folder) do
    case Git.ask(folder, ["symbolic-ref", "--quiet", "--short", "HEAD"]) do
      {:ok, branch} -> branch
      {:error, _detached} -> nil
    end
  end
end
