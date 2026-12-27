defmodule MonkeyPilot.TargetApps.Draft do
  @moduledoc """
  The half-filled form for a new target app.

  There is at most one, with the id 1. `attrs` keeps what the user typed as it is, so
  it can hold values that a target app could not have. `suggestion` is what the AI tool
  suggested for the folder, or `nil` when it did not finish or was not asked.
  """

  use Ecto.Schema

  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.Folder
  alias MonkeyPilot.TargetApps.SettingsSuggestion

  @type attrs() :: %{String.t() => String.t()}

  @type t() :: %__MODULE__{
          id: integer() | nil,
          attrs: attrs(),
          suggestion: SettingsSuggestion.t() | nil
        }

  @id 1

  schema "target_app_drafts" do
    field :attrs, :map
    embeds_one :suggestion, SettingsSuggestion

    timestamps(type: :utc_datetime)
  end

  @doc "Returns the draft, which is almost empty before the user fills anything in."
  @spec get() :: t()
  def get, do: Repo.get(__MODULE__, @id) || %__MODULE__{attrs: %{"expected_branch" => "main"}}

  @doc """
  Replaces the draft with what `change` makes of it. Nothing else can change it in
  between, so a window and a suggestion can't undo each other's work.
  """
  @spec update((t() -> t())) :: t()
  def update(change) do
    {:ok, draft} =
      Repo.transact(fn ->
        %{attrs: attrs, suggestion: suggestion} = change.(get())

        {:ok,
         Repo.insert!(%__MODULE__{id: @id, attrs: attrs, suggestion: suggestion},
           on_conflict: {:replace, [:attrs, :suggestion, :updated_at]},
           conflict_target: :id
         )}
      end)

    draft
  end

  @doc "Changes the given fields. The folder has `choose_folder/3`."
  @spec change(t(), attrs()) :: t()
  def change(draft, changes), do: %{draft | attrs: Map.merge(draft.attrs, changes)}

  @doc """
  Changes the folder to `chosen`, and takes over the name and the expected branch that it
  suggests. `earlier` is what the draft's folder suggested, so anything else in those two
  fields is what the user typed, and stays.

  Another folder makes the AI tool's earlier suggestion useless.
  """
  @spec choose_folder(
          t(),
          Folder.t(),
          earlier :: %{name: String.t(), expected_branch: String.t()}
        ) ::
          t()
  def choose_folder(draft, chosen, earlier) do
    draft = if chosen.folder == draft.attrs["folder"], do: draft, else: forget_suggestion(draft)

    attrs =
      draft.attrs
      |> Map.put("folder", chosen.folder)
      |> replace("name", earlier.name, chosen.name)
      |> replace("expected_branch", earlier.expected_branch, chosen.expected_branch)

    %{draft | attrs: attrs}
  end

  defp replace(attrs, field, earlier, value) do
    if attrs[field] in [nil, "", earlier], do: Map.put(attrs, field, value), else: attrs
  end

  # Keeps what the user typed over a suggested value.
  defp forget_suggestion(%{suggestion: nil} = draft), do: draft

  defp forget_suggestion(%{suggestion: %{settings: settings}} = draft) do
    attrs = Map.reject(draft.attrs, fn {field, value} -> settings[field] == value end)
    %{draft | attrs: attrs, suggestion: nil}
  end

  @doc "Adds a suggestion, which fills only the fields that are empty."
  @spec suggest(t(), SettingsSuggestion.t()) :: t()
  def suggest(draft, suggestion) do
    values = Map.filter(suggestion.settings, fn {field, _value} -> empty?(draft, field) end)
    %{change(draft, values) | suggestion: %{suggestion | settings: values}}
  end

  @doc "Whether a suggestion could fill at least one field."
  @spec empty_setting?(t()) :: boolean()
  def empty_setting?(draft), do: Enum.any?(SettingsSuggestion.fields(), &empty?(draft, &1))

  defp empty?(draft, field), do: String.trim(draft.attrs[field] || "") == ""
end
