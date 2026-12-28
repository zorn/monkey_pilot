defmodule MonkeyPilot.Captures do
  @moduledoc """
  The files that a test run captures, such as screenshots.

  This is the only code that reads, writes, or deletes them. A capture
  belongs to an owner, which its test run names, and lives in the caller's
  data folder under `captures/<owner>/<name>`. That relative path is what the
  database stores, and `/` in front of it makes the URL that serves the capture.
  See [ADR 0005](0005-one-data-folder.md).

  A path can come from a request, so an owner and a name may hold only a few safe
  characters, and a link is never followed.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.DataFolder]

  alias MonkeyPilot.DataFolder

  @folder "captures"

  # With no `/` and no `.` before the extension, neither can name a parent folder.
  @owner ~r/\A[A-Za-z0-9_-]+\z/
  @name ~r/\A[A-Za-z0-9_-]+\.png\z/

  @typedoc "Whose captures these are: the `capture_owner` of a test run."
  @type owner() :: String.t()

  @typedoc "A path relative to the data folder, such as `captures/<owner>/001-before.png`."
  @type path() :: String.t()

  @doc """
  Saves `contents` as the capture `name` of `owner`. It never overwrites another
  capture. The error is a sentence for the user.
  """
  @spec save(owner(), String.t(), binary()) :: {:ok, path()} | {:error, String.t()}
  # sobelow_skip ["Traversal.FileModule"]
  def save(owner, name, contents) do
    path = Enum.join([@folder, owner, name], "/")

    with {:ok, file} <- file(path),
         :ok <- check_no_link(Path.dirname(file)),
         :ok <- File.mkdir_p(Path.dirname(file)),
         :ok <- File.write(file, contents, [:exclusive]) do
      {:ok, path}
    else
      :error -> {:error, "#{inspect(path)} is not a name for a capture."}
      {:error, :eexist} -> {:error, "The capture #{path} already exists."}
      {:error, :link} -> {:error, "Can't save #{path}, because a folder in that path is a link."}
      {:error, reason} -> {:error, "Can't save #{path}: #{:file.format_error(reason)}."}
    end
  end

  @doc "Returns the contents of the capture at `path`, or `:error` when it is anything else."
  @spec read(path()) :: {:ok, binary()} | :error
  # sobelow_skip ["Traversal.FileModule"]
  def read(path) do
    with {:ok, file} <- locate(path),
         {:ok, contents} <- File.read(file) do
      {:ok, contents}
    else
      _error -> :error
    end
  end

  defp locate(path) do
    with {:ok, file} <- file(path),
         :ok <- check_no_link(Path.dirname(file)),
         true <- type(Path.dirname(file)) == :directory and type(file) == :regular do
      {:ok, file}
    else
      _error -> :error
    end
  end

  @doc "Deletes every capture of `owner`. It is fine when there are none."
  @spec delete(owner()) :: :ok | {:error, String.t()}
  # sobelow_skip ["Traversal.FileModule"]
  def delete(owner) do
    # A link in place of the owner's own folder is deleted, and not what it leads to.
    with {:ok, folder} <- owner_folder(owner),
         :ok <- check_no_link(Path.dirname(folder)),
         {:ok, _files} <- File.rm_rf(folder) do
      :ok
    else
      {:error, :link} -> {:error, "Can't delete #{owner}, because the captures folder is a link."}
      :error -> {:error, "#{inspect(owner)} is not an owner of captures."}
      {:error, reason, file} -> {:error, "Can't delete #{file}: #{:file.format_error(reason)}."}
    end
  end

  defp file(path) do
    with [@folder, owner, name] <- String.split(path, "/"),
         {:ok, folder} <- owner_folder(owner),
         true <- name =~ @name do
      {:ok, Path.join(folder, name)}
    else
      _error -> :error
    end
  end

  defp owner_folder(owner) do
    if owner =~ @owner,
      do: {:ok, Path.join([DataFolder.current().path, @folder, owner])},
      else: :error
  end

  # The data folder itself may be a link, because the user chose it.
  defp check_no_link(folder) do
    cond do
      folder == DataFolder.current().path -> :ok
      type(folder) == :symlink -> {:error, :link}
      true -> check_no_link(Path.dirname(folder))
    end
  end

  # `lstat` describes a link itself, not what it leads to.
  defp type(file) do
    case File.lstat(file) do
      {:ok, %File.Stat{type: type}} -> type
      {:error, _reason} -> nil
    end
  end
end
