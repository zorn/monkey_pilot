defmodule MonkeyPilot.Captures do
  @moduledoc """
  The files that a test run captures, such as screenshots.

  This is the only code that reads, writes, moves, or deletes them. A capture
  belongs to an owner, which is the id of its test run, and lives in the caller's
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

  @typedoc "Whose captures these are: the id of a test run."
  @type owner() :: String.t()

  @typedoc "A path relative to the data folder, such as `captures/12/001-before.png`."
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
         :ok <- File.mkdir_p(Path.dirname(file)),
         :ok <- File.write(file, contents, [:exclusive]) do
      {:ok, path}
    else
      :error -> {:error, "#{inspect(path)} is not a name for a capture."}
      {:error, :eexist} -> {:error, "The capture #{path} already exists."}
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
         true <- type(Path.dirname(file)) == :directory and type(file) == :regular do
      {:ok, file}
    else
      _error -> :error
    end
  end

  @doc "Lists the owners that have a folder of captures. It leaves out links."
  @spec owners() :: [owner()]
  def owners do
    captures = Path.join(DataFolder.current().path, @folder)

    with :directory <- type(captures),
         {:ok, names} <- File.ls(captures) do
      Enum.filter(names, &(&1 =~ @owner and type(Path.join(captures, &1)) == :directory))
    else
      _none -> []
    end
  end

  @doc """
  Makes room for the captures of a new `owner`. Any that it has already are kept in a
  folder of another name, next to it.
  """
  @spec set_aside(owner()) :: :ok | {:error, String.t()}
  # sobelow_skip ["Traversal.FileModule"]
  def set_aside(owner) do
    aside = "#{owner}-#{System.os_time(:microsecond)}"

    with {:ok, folder} <- owner_folder(owner),
         {:ok, aside} <- owner_folder(aside),
         :ok <- File.rename(folder, aside) do
      :ok
    else
      :error -> {:error, "#{inspect(owner)} is not an owner of captures."}
      {:error, :enoent} -> :ok
      {:error, reason} -> {:error, "Can't move #{owner}: #{:file.format_error(reason)}."}
    end
  end

  @doc "Deletes every capture of `owner`. It is fine when there are none."
  @spec delete(owner()) :: :ok | {:error, String.t()}
  # sobelow_skip ["Traversal.FileModule"]
  def delete(owner) do
    with {:ok, folder} <- owner_folder(owner),
         {:ok, _files} <- File.rm_rf(folder) do
      :ok
    else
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

  # `lstat` describes a link itself, not what it leads to.
  defp type(file) do
    case File.lstat(file) do
      {:ok, %File.Stat{type: type}} -> type
      {:error, _reason} -> nil
    end
  end
end
