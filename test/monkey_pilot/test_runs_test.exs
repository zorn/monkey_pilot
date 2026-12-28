defmodule MonkeyPilot.TestRunsTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.Captures
  alias MonkeyPilot.Repo
  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilot.TestPlans
  alias MonkeyPilot.TestRuns
  alias MonkeyPilot.TestRuns.ExpectedResult
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.LeftoverCaptures
  alias MonkeyPilot.TestRuns.Step
  alias MonkeyPilot.TestRuns.TestRun

  setup do
    target_app =
      Repo.insert!(%TargetApp{
        name: "Flick",
        folder: "/flick",
        url: "http://localhost:4000",
        expected_branch: "main"
      })

    ~M{test_plan: TestPlans.create_from_outline(target_app)}
  end

  describe "the counts of a test run" do
    test "are the same in the list, in the sidebar, and in the report", ~M{test_plan} do
      other = insert_run(test_plan, statuses: [:not_met], findings: [:bug])

      run =
        insert_run(test_plan,
          statuses: [:met, :met, :not_met, :not_reached, nil],
          findings: [:bug, :suggestion, :bug, :plan_correction]
        )

      counts = %{met: 2, not_met: 1, not_reached: 2, bugs: 2}
      other_counts = %{met: 0, not_met: 1, not_reached: 0, bugs: 1}

      assert [%{counts: ^counts}, %{counts: ^other_counts}] =
               TestRuns.list_test_runs(test_plan.id)

      assert %{counts: ^counts} = TestRuns.last_test_runs()[test_plan.id]
      assert %{counts: ^counts} = TestRuns.get_test_run(run.id)
      assert %{counts: ^other_counts} = TestRuns.get_test_run!("#{other.id}")
    end

    test "are zero without expected results and findings", ~M{test_plan} do
      insert_run(test_plan)

      assert [%{counts: %{met: 0, not_met: 0, not_reached: 0, bugs: 0}}] =
               TestRuns.list_test_runs(test_plan.id)
    end
  end

  test "a list leaves out what can be long", ~M{test_plan} do
    insert_run(test_plan, output: "a long log")

    assert [%{test_plan_text: nil, output: nil, findings: %Ecto.Association.NotLoaded{}}] =
             TestRuns.list_test_runs(test_plan.id)
  end

  test "a list says which test runs used another text of the test plan", ~M{test_plan} do
    insert_run(test_plan)
    {:ok, test_plan} = TestPlans.update_text(test_plan, "# Another text")
    insert_run(test_plan)

    assert [%{plan_changed: false}, %{plan_changed: true}] =
             TestRuns.list_test_runs(test_plan.id)
  end

  test "the test run in progress is found through an index", ~M{test_plan} do
    insert_run(test_plan)
    %{id: id} = insert_run(test_plan, state: :getting_ready, ended_at: nil)

    assert %{id: ^id, state: :getting_ready, test_plan_text: nil} = TestRuns.in_progress()

    %{rows: rows} =
      Repo.query!("EXPLAIN QUERY PLAN SELECT id FROM test_runs WHERE ended_at IS NULL")

    assert inspect(rows) =~ "test_runs_in_progress_index"
  end

  describe "the captures that a cut-off delete left behind" do
    setup ~M{test_plan, data_folder} do
      kept = insert_run(test_plan)
      deleted = insert_run(test_plan)
      Repo.delete!(deleted)
      for run <- [kept, deleted], do: save_capture(run.capture_owner)

      ~M{kept, deleted, captures: Path.join(data_folder.path, "captures")}
    end

    test "are deleted when the app starts, and those of a test run stay", context do
      ~M{kept, deleted, captures, data_folder} = context
      :ok = stop_supervised(TestRuns)
      start_supervised!({TestRuns, [data_folder]})

      folder = Path.join(captures, deleted.capture_owner)
      StandInApp.wait_until(fn -> not File.exists?(folder) end)
      assert {:ok, "x"} = Captures.read("captures/#{kept.capture_owner}/001.png")
    end

    test "are the only thing that is deleted", ~M{deleted, captures} do
      # A folder that this database doesn't know can belong to another copy of it.
      others = ["#{deleted.id}", "#{deleted.capture_owner}-copy", Ecto.UUID.generate(), "notes"]
      Enum.each(others, &save_capture/1)
      File.write!(Path.join(captures, "a file"), "")

      assert LeftoverCaptures.delete_all() == :ok

      refute File.exists?(Path.join(captures, deleted.capture_owner))
      for name <- others, do: assert({:ok, "x"} = Captures.read("captures/#{name}/001.png"))
      assert File.exists?(Path.join(captures, "a file"))
    end

    test "are deleted once, so a folder of that name can come back", ~M{deleted} do
      assert LeftoverCaptures.delete_all() == :ok
      save_capture(deleted.capture_owner)

      assert LeftoverCaptures.delete_all() == :ok
      assert {:ok, "x"} = Captures.read("captures/#{deleted.capture_owner}/001.png")
    end

    test "keep what a link in their place leads to", ~M{deleted, captures, tmp_dir} do
      elsewhere = Path.join(tmp_dir, "elsewhere")
      File.rename!(Path.join(captures, deleted.capture_owner), elsewhere)
      File.ln_s!(elsewhere, Path.join(captures, deleted.capture_owner))

      assert LeftoverCaptures.delete_all() == :ok
      assert File.exists?(Path.join(elsewhere, "001.png"))
    end

    test "stay when the list of them can't be read", ~M{deleted, captures} do
      Repo.query!("DROP TRIGGER keep_capture_owner")
      Repo.query!("ALTER TABLE deleted_captures RENAME TO elsewhere")

      assert_raise Exqlite.Error, &LeftoverCaptures.delete_all/0
      assert File.exists?(Path.join(captures, deleted.capture_owner))
    end
  end

  defp save_capture(owner), do: {:ok, _path} = Captures.save(owner, "001.png", "x")

  defp insert_run(test_plan, options \\ []) do
    {statuses, options} = Keyword.pop(options, :statuses, [])
    {findings, fields} = Keyword.pop(options, :findings, [])

    run =
      %TestRun{
        test_plan_id: test_plan.id,
        test_plan_text: test_plan.text,
        release_at_start: %Release{commit: "043cbdf", branch: "main", uncommitted_files: 0},
        steps: Step.all(true),
        state: :finished,
        ended_at: DateTime.utc_now(:second)
      }
      |> struct!(fields)
      |> Repo.insert!()

    for {status, number} <- Enum.with_index(statuses, 1) do
      Repo.insert!(%ExpectedResult{
        test_run_id: run.id,
        number: number,
        text: "It works",
        status: status
      })
    end

    for type <- findings do
      Repo.insert!(%Finding{
        test_run_id: run.id,
        type: type,
        title: "A title",
        expected: "This",
        happened: "That",
        reproduction: :seen_once
      })
    end

    run
  end
end
