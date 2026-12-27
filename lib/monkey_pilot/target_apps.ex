defmodule MonkeyPilot.TargetApps do
  @moduledoc """
  The apps that MonkeyPilot tests.

  A process that calls `subscribe/0` gets the message `{MonkeyPilot.TargetApps,
  :changed}` whenever the list of target apps, or one of them, changes.
  """

  use Boundary,
    top_level?: true,
    deps: [MonkeyPilot.DataFolder, MonkeyPilot.Repo],
    exports: [TargetApp]

  import Ecto.Query

  alias Ecto.Changeset
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.Draft
  alias MonkeyPilot.TargetApps.Folder
  alias MonkeyPilot.TargetApps.LocalURL
  alias MonkeyPilot.TargetApps.TargetApp

  @topic "target_apps"
  @draft_id 1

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
  def create_target_app(attrs) do
    changeset = %TargetApp{} |> TargetApp.changeset(attrs) |> check_folder()

    result =
      Repo.transact(fn ->
        with {:ok, target_app} <- Repo.insert(changeset) do
          _ = Repo.delete_all(Draft)
          {:ok, target_app}
        end
      end)

    with {:ok, _target_app} <- result, do: DataFolder.broadcast(@topic, {__MODULE__, :changed})
    result
  end

  @doc """
  Changes a target app that exists. Settings that `attrs` leaves out stay as they are,
  also when they changed after `target_app` was loaded.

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

    with {:ok, _target_app} <- result, do: DataFolder.broadcast(@topic, {__MODULE__, :changed})
    result
  end

  @doc """
  Removes a target app with everything that MonkeyPilot keeps about it. Its folder and
  its repo stay as they are.
  """
  @spec remove_target_app(TargetApp.t()) :: :ok
  def remove_target_app(%TargetApp{} = target_app) do
    # Another window can have removed it already.
    _ = Repo.delete!(target_app, allow_stale: true)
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

  @doc "Whether `url` is a web address on this computer, the only kind a target app may have."
  @spec local_url?(String.t()) :: boolean()
  defdelegate local_url?(url), to: LocalURL, as: :local?

  @doc "Lists the settings that a target app still needs before MonkeyPilot can run it."
  @spec missing_to_run(TargetApp.t()) :: [:shell | :start_command | :reset_command]
  def missing_to_run(%TargetApp{} = target_app) do
    Enum.filter([:shell, :start_command, :reset_command], &is_nil(Map.fetch!(target_app, &1)))
  end

  @doc "Returns what the user filled in for a new target app so far, or `nil`."
  @spec get_draft() :: %{String.t() => String.t()} | nil
  def get_draft do
    with %Draft{attrs: attrs} <- Repo.get(Draft, @draft_id), do: attrs
  end

  @doc "Keeps the form for a new target app as it is, mistakes included."
  @spec save_draft(%{String.t() => String.t()}) :: :ok
  def save_draft(attrs) do
    _ =
      Repo.insert!(%Draft{id: @draft_id, attrs: attrs},
        on_conflict: {:replace, [:attrs, :updated_at]},
        conflict_target: :id
      )

    :ok
  end
end
