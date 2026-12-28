# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# The context's front door names each module behind it.
defmodule MonkeyPilot.TargetApps do
  @moduledoc """
  The apps that MonkeyPilot tests.

  A process that calls `subscribe/0` gets the message `{MonkeyPilot.TargetApps,
  :changed}` whenever the list of target apps, or one of them, changes.

  ## Starting target apps

  `prepare/1` brings a target app to its starting state, and leaves it running. A
  process of this module's `child_spec/1` does the work, and needs a data folder. It
  stops the target app when it ends, so quitting MonkeyPilot stops it too.

  ## Suggesting settings

  `suggest_settings/1` has the AI tool read the repo of a new target app, and puts what
  it suggests in the draft. `MonkeyPilot.TargetApps.SettingsSuggester` does the work, and
  needs a data folder too.
  """

  use Boundary,
    top_level?: true,
    deps: [
      MonkeyPilot.AiTool,
      MonkeyPilot.Command,
      MonkeyPilot.DataFolder,
      MonkeyPilot.ProcessConfig,
      MonkeyPilot.Repo
    ],
    exports: [Preparation, Release, SettingsSuggester, SettingsSuggestion, TargetApp]

  import Ecto.Query

  alias Ecto.Changeset
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.Draft
  alias MonkeyPilot.TargetApps.Folder
  alias MonkeyPilot.TargetApps.Git
  alias MonkeyPilot.TargetApps.Lifecycle
  alias MonkeyPilot.TargetApps.LocalURL
  alias MonkeyPilot.TargetApps.Preparation
  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TargetApps.SettingsSuggester
  alias MonkeyPilot.TargetApps.SettingsSuggestion
  alias MonkeyPilot.TargetApps.TargetApp

  @topic "target_apps"

  @doc """
  The process that starts and stops target apps, for a supervisor. The argument is a
  list with its data folder, or an empty list for the one that the app opened.
  """
  @spec child_spec([DataFolder.t()]) :: Supervisor.child_spec()
  defdelegate child_spec(arguments), to: Lifecycle

  @doc "Subscribes the caller to changes to the target apps in its data folder."
  @spec subscribe() :: :ok
  def subscribe, do: DataFolder.subscribe(@topic)

  @doc "Lists every target app by name, ignoring capitalization."
  @spec list_target_apps() :: [TargetApp.t()]
  def list_target_apps do
    Repo.all(from app in TargetApp, order_by: [fragment("lower(?)", app.name), app.id])
  end

  @doc "Returns the target app with this id, and raises when there is none."
  @spec get_target_app!(integer() | String.t()) :: TargetApp.t()
  def get_target_app!(id), do: Repo.get!(TargetApp, id)

  @doc "Returns the target app with this id, or `nil` when there is none."
  @spec get_target_app(integer()) :: TargetApp.t() | nil
  def get_target_app(id), do: Repo.get(TargetApp, id)

  @doc "Returns a changeset for a form. It does not look at the folder."
  @spec change_target_app(TargetApp.t(), map()) :: Changeset.t()
  def change_target_app(%TargetApp{} = target_app, attrs \\ %{}) do
    TargetApp.changeset(target_app, attrs)
  end

  @doc """
  Creates a target app and clears the draft.

  The folder must pass `inspect_folder/1`. When it does not, `folder_problem/1`
  returns the problem in the changeset.
  """
  @spec create_target_app(map()) :: {:ok, TargetApp.t()} | {:error, Changeset.t()}
  def create_target_app(attrs), do: create_target_app(attrs, fn -> :ok end)

  @doc """
  Like `create_target_app/1`, for the form that shows the draft. `attrs` has what the form
  shows, with its `"folder"`.

  It returns `{:error, :draft_changed}` when the draft has another folder, or is gone. Then
  another window changed it, and this one did not show that yet. The reset command would run
  in the wrong folder.
  """
  @spec create_from_draft(Draft.attrs()) ::
          {:ok, TargetApp.t()} | {:error, Changeset.t() | :draft_changed}
  def create_from_draft(%{"folder" => folder} = attrs) do
    create_target_app(attrs, fn ->
      if Draft.get().attrs["folder"] == folder, do: :ok, else: {:error, :draft_changed}
    end)
  end

  defp create_target_app(attrs, check_draft) do
    changeset = %TargetApp{} |> TargetApp.changeset(attrs) |> check_folder()

    result =
      Repo.transact(fn ->
        with :ok <- check_draft.(),
             {:ok, target_app} <- Repo.insert(changeset) do
          _ = Repo.delete_all(Draft)
          {:ok, target_app}
        end
      end)

    _ =
      with {:ok, _target_app} <- result do
        :ok = SettingsSuggester.discard()
        :ok = DataFolder.broadcast(@topic, {__MODULE__, :changed})
      end

    result
  end

  @doc """
  Changes a target app that exists. Settings that `attrs` leaves out stay as they are,
  even when they changed after `target_app` was loaded.

  A new folder is checked as in `create_target_app/1`.
  """
  @spec update_target_app(TargetApp.t(), map()) :: {:ok, TargetApp.t()} | {:error, Changeset.t()}
  def update_target_app(%TargetApp{id: id} = target_app, attrs) do
    result =
      (Repo.get(TargetApp, id) || target_app)
      |> TargetApp.changeset(attrs)
      |> check_folder()
      # Another window can remove the target app at any time.
      |> Repo.update(stale_error_field: :id)

    _ =
      with {:ok, _target_app} <- result, do: DataFolder.broadcast(@topic, {__MODULE__, :changed})

    result
  end

  @doc """
  Removes a target app with its test plans and test runs, and stops it when MonkeyPilot
  started it. Its folder and its repo stay as they are.

  This leaves the captures of its test runs. A screen uses `remove_target_app/1` of
  `MonkeyPilot.TestRuns` instead, which deletes those too.
  """
  @spec remove_target_app(TargetApp.t()) :: :ok
  def remove_target_app(%TargetApp{} = target_app) do
    # Another window can have removed it already.
    _ = Repo.delete!(target_app, allow_stale: true)
    :ok = Lifecycle.stop(target_app.id)
    DataFolder.broadcast(@topic, {__MODULE__, :changed})
  end

  defp check_folder(changeset) do
    with {:ok, path} <- Changeset.fetch_change(changeset, :folder),
         {:error, problem} <- inspect_folder(path) do
      Changeset.add_error(changeset, :folder, "can't be used", problem: problem)
    else
      {:ok, %{folder: folder}} -> Changeset.put_change(changeset, :folder, folder)
      :error -> changeset
    end
  end

  @doc "Returns why the folder in a changeset was refused, or `nil` when it was not."
  @spec folder_problem(Changeset.t()) :: Folder.problem() | nil
  def folder_problem(%Changeset{errors: errors}) do
    with {_message, options} <- errors[:folder], do: options[:problem]
  end

  @doc """
  Checks that a target app can be in the folder at `path`, which must be in a Git
  repo. `path` is a full path, or starts with `~`.

  Returns the folder's full path, with the name and the expected branch to suggest
  for the target app. The branch is `""` when the repo does not show one.
  """
  @spec inspect_folder(String.t()) :: {:ok, Folder.t()} | {:error, Folder.problem()}
  defdelegate inspect_folder(path), to: Folder, as: :inspect

  @doc "Reads which code is in the folder of a target app now. It never changes the repo."
  @spec read_release(TargetApp.t()) ::
          {:ok, Release.t()} | {:error, :folder_missing | Git.problem()}
  def read_release(%TargetApp{folder: folder}), do: Release.read(folder)

  @doc "Whether `url` is a web address on this computer, the only kind a target app may have."
  @spec local_url?(String.t()) :: boolean()
  defdelegate local_url?(url), to: LocalURL, as: :local?

  @doc "Lists the settings that a target app still needs before MonkeyPilot can run it."
  @spec missing_to_run(TargetApp.t()) :: [:shell | :start_command | :reset_command]
  def missing_to_run(%TargetApp{} = target_app) do
    Enum.filter([:shell, :start_command, :reset_command], &is_nil(Map.fetch!(target_app, &1)))
  end

  @doc """
  Returns the half-filled form for a new target app: its values in `:attrs`, and in
  `:suggestion` what came of `suggest_settings/1`. That is `:reading` while the AI tool
  reads the repo, and `nil` when it did not for this folder.
  """
  @spec get_draft() :: %{
          attrs: Draft.attrs(),
          suggestion: :reading | SettingsSuggestion.t() | nil
        }
  def get_draft do
    # In this order. A suggestion that arrives in between is then in the draft.
    reading? = SettingsSuggester.reading?()
    draft = Draft.get()
    %{attrs: draft.attrs, suggestion: draft.suggestion || if(reading?, do: :reading)}
  end

  @doc """
  Keeps changes to the form for a new target app, mistakes included, and returns all of
  its values. Fields that `changes` leaves out stay as they are. The folder has
  `choose_draft_folder/1`.
  """
  @spec change_draft(Draft.attrs()) :: Draft.attrs()
  def change_draft(changes), do: Draft.update(&Draft.change(&1, changes)).attrs

  @doc """
  Puts a folder that `inspect_folder/1` accepted in the draft. The name and the expected
  branch that it suggests replace those of the earlier folder, but not what the user typed.

  Another folder takes back what the AI tool suggested for the earlier one, and stops it
  when it still reads that one.
  """
  @spec choose_draft_folder(Folder.t()) :: :ok
  def choose_draft_folder(chosen) do
    earlier = Draft.get().attrs["folder"]
    # This asks Git, which is too slow for a transaction.
    suggested = suggested_by(earlier)

    draft =
      Draft.update(fn draft ->
        if draft.attrs["folder"] == earlier,
          do: Draft.choose_folder(draft, chosen, suggested),
          else: draft
      end)

    cond do
      # Another window picked a folder in between.
      draft.attrs["folder"] != chosen.folder -> choose_draft_folder(chosen)
      chosen.folder != earlier -> SettingsSuggester.discard()
      true -> :ok
    end
  end

  # What the form has before there is a folder.
  defp suggested_by(nil), do: %{name: "", expected_branch: "main"}

  defp suggested_by(path) do
    case inspect_folder(path) do
      {:ok, folder} -> folder
      # The folder is gone, but its name is still known.
      {:error, _problem} -> %{name: Path.basename(path), expected_branch: "main"}
    end
  end

  @doc """
  Has the AI tool read the repo in the draft's folder and suggest the settings that are
  still empty. The AI tool must be ready, so check that first.

  It does nothing when it already did this for the folder, or when no setting is empty.
  Pass `again: true` to ask once more. A suggestion fills only empty fields, and nobody
  has to wait for it. `subscribe_to_draft/0` says when it is there.
  """
  @spec suggest_settings(again: boolean()) :: :ok
  def suggest_settings(options \\ [again: false]), do: SettingsSuggester.suggest(options)

  @doc "Stops the AI tool while it reads the repo for `suggest_settings/1`."
  @spec stop_suggesting_settings() :: :ok
  defdelegate stop_suggesting_settings, to: SettingsSuggester, as: :stop

  @doc """
  Sends the caller the message `{MonkeyPilot.TargetApps, :draft_changed}` whenever the
  draft gets another folder, the AI tool starts or stops working on it, or a target app is
  created. What the user types is not announced.
  """
  @spec subscribe_to_draft() :: :ok
  defdelegate subscribe_to_draft, to: SettingsSuggester, as: :subscribe

  @doc """
  Stops the target app that runs now, then resets and starts `target_app`, which has
  every setting that `missing_to_run/1` looks for. This erases its local data, so ask
  the user first.

  The caller gets the message `{MonkeyPilot.TargetApps, preparation}` each time a step
  begins, and once more when the preparation ends. The last one has a `:result`:

    * `:ready` - the target app answers at its URL. It keeps running until the next
      preparation, or until MonkeyPilot quits
    * `:stopped` - `stop_preparing/1` ended it, or the target app was removed
    * `{:failed, failure}` - see `t:MonkeyPilot.TargetApps.Preparation.failure/0`. The
      `:output` has what the command said

  Only one preparation happens at a time. It stops when the caller ends.
  """
  @spec prepare(TargetApp.t()) :: {:ok, Preparation.t()} | {:error, :busy}
  def prepare(%TargetApp{} = target_app), do: prepare(target_app, :keep_running)

  @doc """
  Like `prepare/1`, but stops the target app again once it answered, before it says
  `:ready`. The target app need not be saved.
  """
  @spec test_commands(TargetApp.t()) :: {:ok, Preparation.t()} | {:error, :busy}
  def test_commands(%TargetApp{} = target_app), do: prepare(target_app, :stop)

  @doc """
  Checks whether `prepare/1` could begin now, without changing anything. A target app
  that MonkeyPilot itself started does not count as something that answers at the URL.
  """
  @spec check(TargetApp.t()) ::
          :ok | {:error, :busy | :folder_missing | :shell_not_found | :already_answers}
  defdelegate check(target_app), to: Lifecycle

  @doc "Monitors the process that prepares target apps, because its last message can't come after a crash."
  @spec monitor() :: reference()
  defdelegate monitor, to: Lifecycle

  defp prepare(target_app, after_start) do
    [] = missing_to_run(target_app)
    Lifecycle.prepare(target_app, after_start)
  end

  @doc """
  Stops a preparation and whatever it started. The caller of `prepare/1` still gets the
  last message, unless the preparation ended already.
  """
  @spec stop_preparing(Preparation.t()) :: :ok
  defdelegate stop_preparing(preparation), to: Lifecycle, as: :cancel
end
