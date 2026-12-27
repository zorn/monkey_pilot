defmodule MonkeyPilot.TestRuns.Record do
  @moduledoc """
  Saves what happens during a walk, as it happens.

  Another window can delete the test run at any moment. Each function then returns
  `:deleted`, and saves nothing.
  """

  import Ecto.Query

  alias MonkeyPilot.Browser
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.Action
  alias MonkeyPilot.TestRuns.ExpectedResult
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.PlanOutline
  alias MonkeyPilot.TestRuns.TestRun

  @doc "Saves the expected results of the test plan, none of them recorded yet."
  @spec expected_results(integer(), [PlanOutline.expected_result()]) :: :ok | :deleted
  def expected_results(run_id, expected_results) do
    with {:ok, _saved} <-
           save(run_id, fn ->
             for fields <- expected_results,
                 do: ExpectedResult |> struct!(fields) |> insert!(run_id)
           end),
         do: :ok
  end

  @doc "Saves which step of the test plan the persona is at."
  @spec step(integer(), pos_integer()) :: :ok | :deleted
  def step(run_id, step) do
    with {:ok, _count} <-
           save(run_id, fn ->
             Repo.update_all(from(run in TestRun, where: run.id == ^run_id),
               set: [current_step: step]
             )
           end),
         do: :ok
  end

  @doc "Saves how an expected result turned out. `:unknown` means that the plan has no such number."
  @spec result(integer(), %{
          expected_result: integer(),
          status: ExpectedResult.status(),
          observed: String.t()
        }) :: :ok | :unknown | :deleted
  def result(run_id, %{expected_result: number, status: status, observed: observed}) do
    save(run_id, fn ->
      case Repo.get_by(ExpectedResult, test_run_id: run_id, number: number) do
        nil ->
          :unknown

        expected_result ->
          expected_result
          |> Ecto.Changeset.change(status: status, observed: observed)
          |> Repo.update!()
      end
    end)
    |> case do
      {:ok, :unknown} -> :unknown
      {:ok, %ExpectedResult{}} -> :ok
      :deleted -> :deleted
    end
  end

  @doc "Lists the numbers of the expected results without a record."
  @spec missing_results(integer()) :: [pos_integer()]
  def missing_results(run_id) do
    Repo.all(
      from result in ExpectedResult,
        where: result.test_run_id == ^run_id and is_nil(result.status),
        order_by: result.number,
        select: result.number
    )
  end

  @doc "Saves a finding. `action_id` is the action whose screenshots show it, or `nil`."
  @spec finding(integer(), map(), integer() | nil) :: :ok | :deleted
  def finding(run_id, fields, action_id) do
    with {:ok, _finding} <-
           save(run_id, fn ->
             insert!(%{struct!(Finding, fields) | action_id: action_id}, run_id)
           end),
         do: :ok
  end

  @doc "Saves what was done in the browser."
  @spec action(integer(), Browser.Action.t(), step :: pos_integer() | nil) ::
          {:ok, Action.t()} | :deleted
  def action(run_id, %Browser.Action{} = action, step) do
    fields =
      Map.take(action, [
        :type,
        :box,
        :pointer,
        :text,
        :before,
        :after,
        :console_errors,
        :page_errors,
        :failed_requests
      ])

    action = %{
      struct!(Action, fields)
      | step: step,
        url: action.page && action.page.url,
        error: action.error && action.error.message
    }

    save(run_id, fn -> insert!(action, run_id) end)
  end

  defp insert!(record, run_id), do: Repo.insert!(%{record | test_run_id: run_id})

  # The transaction keeps the run from being deleted in between.
  defp save(run_id, function) do
    saved =
      Repo.transact(
        fn ->
          if Repo.exists?(from run in TestRun, where: run.id == ^run_id),
            do: {:ok, function.()},
            else: {:error, :deleted}
        end,
        mode: :immediate
      )

    case saved do
      {:ok, result} ->
        :ok = TestRuns.broadcast()
        {:ok, result}

      {:error, :deleted} ->
        :deleted
    end
  end
end
