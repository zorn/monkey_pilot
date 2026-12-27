defmodule MonkeyPilot.TestPlans do
  @moduledoc """
  The test plans that MonkeyPilot follows in a target app.

  A process that calls `subscribe/0` gets the message `{MonkeyPilot.TestPlans,
  :changed}` whenever a test plan is created, edited, or deleted. The database
  deletes a target app's test plans with it. That sends only the message of
  `MonkeyPilot.TargetApps`.
  """

  use Boundary,
    top_level?: true,
    deps: [MonkeyPilot.DataFolder, MonkeyPilot.Repo, MonkeyPilot.TargetApps],
    exports: [TestPlan]

  import Ecto.Query

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilot.TestPlans.TestPlan

  @topic "test_plans"

  @untitled "Untitled test plan"

  @outline """
  # #{@untitled}

  Say who does what in the app, and why it matters.

  ## Before you start

  - No existing data or account is needed.

  ## 1. Say what this section shows

  - Say what to do.
    - **Expect:** say what must be true on the page now.
  """

  @doc "Subscribes the caller to changes to the test plans in its data folder."
  @spec subscribe() :: :ok
  def subscribe, do: DataFolder.subscribe(@topic)

  @doc "Lists the test plans of every target app, oldest first."
  @spec list_test_plans() :: [TestPlan.t()]
  def list_test_plans, do: Repo.all(from plan in TestPlan, order_by: plan.id)

  @doc "Returns the test plan with this id, and raises when there is none."
  @spec get_test_plan!(integer() | String.t()) :: TestPlan.t()
  def get_test_plan!(id), do: Repo.get!(TestPlan, id)

  @doc "Returns the test plan with this id, or `nil` when there is none."
  @spec get_test_plan(integer()) :: TestPlan.t() | nil
  def get_test_plan(id), do: Repo.get(TestPlan, id)

  @doc "Creates a test plan from an outline that the user fills in."
  @spec create_from_outline(TargetApp.t()) :: TestPlan.t()
  def create_from_outline(%TargetApp{id: target_app_id}) do
    test_plan = Repo.insert!(%TestPlan{target_app_id: target_app_id, text: @outline})
    :ok = broadcast()
    test_plan
  end

  @doc """
  Saves a new text for a test plan. Any text will do, even an empty one. It returns
  `:error` when the test plan is gone, because another window can delete it any time.
  """
  @spec update_text(TestPlan.t(), String.t()) :: {:ok, TestPlan.t()} | :error
  def update_text(%TestPlan{} = test_plan, text) do
    changeset = Ecto.Changeset.change(test_plan, text: text)

    case Repo.update(changeset, stale_error_field: :id) do
      {:ok, test_plan} ->
        :ok = broadcast()
        {:ok, test_plan}

      {:error, _changeset} ->
        :error
    end
  end

  @doc """
  Deletes a test plan. It is fine when it is gone already.

  A screen uses `delete_test_plan/1` of `MonkeyPilot.TestRuns` instead, which also
  deletes what its test runs captured.
  """
  @spec delete_test_plan(TestPlan.t()) :: :ok
  def delete_test_plan(%TestPlan{} = test_plan) do
    _ = Repo.delete!(test_plan, allow_stale: true)
    broadcast()
  end

  @doc "Returns the title of a test plan, which is the first `#` heading in its text."
  @spec title(TestPlan.t()) :: String.t()
  def title(%TestPlan{text: text}) do
    case Regex.run(~r/^#[ \t]+(\S.*?)\s*$/m, text) do
      [_line, title] -> title
      nil -> @untitled
    end
  end

  defp broadcast, do: DataFolder.broadcast(@topic, {__MODULE__, :changed})
end
