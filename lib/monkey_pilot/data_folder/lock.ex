defmodule MonkeyPilot.DataFolder.Lock do
  @moduledoc """
  Keeps a second copy of MonkeyPilot out of a data folder.

  The lock is an open transaction on an empty SQLite file, `lock`. The operating
  system holds it for this copy of MonkeyPilot and drops it when the copy ends,
  even in a crash, so there is never an old lock to clean up. A program that
  MonkeyPilot starts does not inherit it.

  Never open the `lock` file with `File`. On macOS and Linux, closing any handle
  to a file drops every lock that the same program holds on it.
  """

  use GenServer

  alias Exqlite.Sqlite3

  # Long enough for a copy that is just quitting to let go.
  @wait_ms 500

  @spec start_link(Path.t()) :: GenServer.on_start()
  def start_link(path), do: GenServer.start_link(__MODULE__, path)

  @impl GenServer
  def init(path) do
    # So that `terminate/2` runs and lets go of the lock right away.
    _ = Process.flag(:trap_exit, true)

    with :ok <- make_folder(path),
         {:ok, connection} <- lock(path) do
      {:ok, connection}
    else
      {:error, reason} -> {:stop, {:shutdown, reason}}
    end
  end

  @impl GenServer
  def terminate(_reason, connection), do: Sqlite3.close(connection)

  # The path is the user's own choice of folder, not input from a request.
  # sobelow_skip ["Traversal.FileModule"]
  defp make_folder(path) do
    with {:error, reason} <- File.mkdir_p(path) do
      {:error, "MonkeyPilot can't create its data folder #{path}: #{:file.format_error(reason)}."}
    end
  end

  defp lock(path) do
    path |> Path.join("lock") |> Sqlite3.open() |> begin() |> explain(path)
  end

  defp begin({:ok, connection}) do
    :ok = Sqlite3.set_busy_timeout(connection, @wait_ms)

    # Nothing is ever written, so there is no need for a journal file.
    with :ok <- Sqlite3.execute(connection, "PRAGMA journal_mode = MEMORY"),
         :ok <- Sqlite3.execute(connection, "BEGIN EXCLUSIVE") do
      {:ok, connection}
    else
      {:error, reason} ->
        _ = Sqlite3.close(connection)
        {:error, reason}
    end
  end

  defp begin(error), do: error

  defp explain({:ok, connection}, _path), do: {:ok, connection}

  defp explain({:error, "database is locked"}, path) do
    {:error,
     """
     Another copy of MonkeyPilot is using the data folder #{path}. Quit that copy first, or \
     point MONKEY_PILOT_DATA_DIR at another folder.\
     """}
  end

  defp explain({:error, reason}, path) do
    {:error, "MonkeyPilot can't lock its data folder #{path}: #{inspect(reason)}."}
  end
end
