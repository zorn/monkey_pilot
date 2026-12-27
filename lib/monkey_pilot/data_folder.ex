# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# Most of the modules it names are from OTP, and the rest are its own children.
defmodule MonkeyPilot.DataFolder do
  @moduledoc """
  The one folder that holds everything MonkeyPilot keeps.

  Everything that is global in the running app belongs to a data folder: the
  database, the capture files, and the messages between processes. The app opens
  one data folder when it starts, and each test opens its own. See
  [ADR 0005](0005-one-data-folder.md) and
  [ADR 0006](0006-real-data-needs-a-release.md).

  | In the folder | Holds |
  |---|---|
  | `monkey_pilot.db` | The database, which `MonkeyPilot.Repo` reads and writes |
  | `captures/` | The screenshots of each test run, which `MonkeyPilot.Captures` keeps |
  | `backups/` | A copy of the database from before each migration |
  | `lock` | Nothing. It keeps a second copy of MonkeyPilot out |

  ## Which folder is mine?

  `current/0` returns the caller's own data folder, and `MonkeyPilot.Repo`,
  `subscribe/1`, and `broadcast/2` use it too. A LiveView or a `Task` finds it
  without any help. A long-lived process, such as a test run, is given the data
  folder when it starts:

      def start_link(run), do: GenServer.start_link(__MODULE__, {DataFolder.current(), run})

      def init({folder, run}) do
        DataFolder.adopt(folder)
        {:ok, run}
      end
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.ProcessConfig, MonkeyPilot.Repo]

  use Supervisor

  alias MonkeyPilot.DataFolder.Location
  alias MonkeyPilot.DataFolder.Lock
  alias MonkeyPilot.DataFolder.Migrator
  alias MonkeyPilot.ProcessConfig
  alias MonkeyPilot.Repo

  @enforce_keys [:path, :repo, :migrations]
  defstruct @enforce_keys

  @typedoc "A data folder. `repo` names the process that runs its database."
  @type t() :: %__MODULE__{path: Path.t(), repo: atom(), migrations: Path.t()}

  # Set by the release process when it builds. See ADR 0006.
  @official_release Application.compile_env(:monkey_pilot, :official_release, false)

  @doc """
  Opens the data folder of this copy of MonkeyPilot, and makes it the one that
  every process uses unless it has its own. Only the running app calls this, never
  a test.
  """
  @spec open() :: Supervisor.on_start() | {:error, String.t()}
  def open do
    with {:ok, path} <- locate(),
         folder = new(path),
         {:ok, supervisor} <- start_link(folder) do
      :ok = Application.put_env(:monkey_pilot, :data_folder, folder)
      {:ok, supervisor}
    end
  end

  @doc """
  Decides which data folder this copy of MonkeyPilot uses, or says why it can't
  use the one that `MONKEY_PILOT_DATA_DIR` names.
  """
  @spec locate() :: {:ok, Path.t()} | {:error, String.t()}
  def locate do
    locate(%{
      platform_folder: Location.platform_folder(),
      override: System.get_env("MONKEY_PILOT_DATA_DIR"),
      checkout: Application.get_env(:monkey_pilot, :checkout),
      official_release: @official_release
    })
  end

  @doc """
  Like `locate/0`, for the given build and platform folder.

    * `:platform_folder` - the platform's folder for the data of apps
    * `:override` - the folder that the user asks for
    * `:checkout` - the project folder of a copy run from source
    * `:official_release` - whether the release process made this build
  """
  @spec locate(Location.options()) :: {:ok, Path.t()} | {:error, String.t()}
  defdelegate locate(options), to: Location

  @doc """
  Describes the data folder at `path`, for `start_link/1` to open.

    * `:repo` - a name for its database process. Only a second data folder in the
      same app needs one
    * `:migrations` - the folder with the migrations, instead of the app's own
  """
  @spec new(Path.t(), keyword()) :: t()
  def new(path, options \\ []) do
    migrations =
      Keyword.get_lazy(options, :migrations, fn -> Ecto.Migrator.migrations_path(Repo) end)

    %__MODULE__{path: path, repo: Keyword.get(options, :repo, Repo), migrations: migrations}
  end

  @doc """
  Opens a data folder: locks it, backs up and migrates its database, and starts
  the database. The error is a sentence for the user.
  """
  @spec start_link(t()) :: Supervisor.on_start() | {:error, String.t()}
  def start_link(%__MODULE__{} = folder) do
    case Supervisor.start_link(__MODULE__, folder) do
      {:error, {:shutdown, {:failed_to_start_child, _child, {:shutdown, reason}}}} ->
        {:error, reason}

      result ->
        result
    end
  end

  @impl Supervisor
  def init(folder) do
    children = [
      {Lock, folder.path},
      {Migrator, folder},
      {Repo, repo_options(folder, name: folder.repo)}
    ]

    # Without the lock, nothing may use the database.
    Supervisor.init(children, strategy: :rest_for_one)
  end

  @doc false
  @spec repo_options(t(), keyword()) :: keyword()
  def repo_options(folder, options) do
    Keyword.put(options, :database, Path.join(folder.path, "monkey_pilot.db"))
  end

  @doc "Returns the caller's data folder, and raises when it has none."
  @spec current() :: t()
  def current, do: ProcessConfig.fetch!(:data_folder)

  @doc "Makes `folder` the data folder of the calling process."
  @spec adopt(t()) :: :ok
  def adopt(%__MODULE__{} = folder), do: ProcessConfig.put(:data_folder, folder)

  @doc "Subscribes the caller to the messages about `topic` in its data folder."
  @spec subscribe(String.t()) :: :ok
  def subscribe(topic) do
    :ok = Phoenix.PubSub.subscribe(MonkeyPilot.PubSub, own_topic(topic))
  end

  @doc "Sends `message` to every process subscribed to `topic` in the caller's data folder."
  @spec broadcast(String.t(), term()) :: :ok
  def broadcast(topic, message) do
    :ok = Phoenix.PubSub.broadcast(MonkeyPilot.PubSub, own_topic(topic), message)
  end

  @doc """
  The name of the one process that does `job` in `folder`, for `GenServer.start_link/3`
  and `GenServer.call/3`. `job` is its module.
  """
  @spec via(t(), module()) :: GenServer.name()
  def via(%__MODULE__{path: path}, job), do: {:via, Registry, {MonkeyPilot.Registry, {path, job}}}

  defp own_topic(topic), do: "data_folder:#{current().path}:#{topic}"
end
