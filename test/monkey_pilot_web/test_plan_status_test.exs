defmodule MonkeyPilotWeb.TestPlanStatusTest do
  use ExUnit.Case, async: true

  alias MonkeyPilotWeb.TestPlanStatus

  @finished %{
    test_plan_text: "# Vote on a ballot",
    state: :finished,
    seconds: 58,
    met: 3,
    not_met: 0,
    not_reached: 0,
    bugs: 0
  }

  defp line(changes), do: TestPlanStatus.line("# Vote on a ballot", Map.merge(@finished, changes))

  test "a test plan without a run was never run" do
    assert TestPlanStatus.line("# Vote on a ballot", nil) == {:never, "Never run"}
  end

  test "a test plan edited after its last run needs a rerun, however that run ended" do
    for state <- [:finished, :stopped, :failed] do
      last_run = %{@finished | state: state, bugs: 1}
      assert TestPlanStatus.line("# Vote twice", last_run) == {:never, "Needs a rerun"}
    end
  end

  test "undoing the edit brings the last result back" do
    assert line(%{}) == {:met, "All met"}
  end

  test "a run in progress shows, even when the test plan was edited" do
    getting_ready = %{@finished | state: :getting_ready}
    running = %{@finished | state: :running, seconds: 41}

    for text <- ["# Vote on a ballot", "# Vote twice"] do
      assert TestPlanStatus.line(text, getting_ready) == {:now, "Getting ready"}
      assert TestPlanStatus.line(text, running) == {:now, "Running, 0:41"}
    end
  end

  test "the time of a run is in minutes and seconds" do
    assert line(%{state: :running, seconds: 0}) == {:now, "Running, 0:00"}
    assert line(%{state: :running, seconds: 605}) == {:now, "Running, 10:05"}
  end

  test "a finished run gives its counts" do
    assert line(%{bugs: 1}) == {:problem, "All met, 1 bug"}
    assert line(%{met: 2, not_met: 1, bugs: 2}) == {:problem, "1 of 3 not met, 2 bugs"}
    assert line(%{met: 2, not_met: 1}) == {:problem, "1 of 3 not met"}
    assert line(%{met: 1, not_reached: 2}) == {:stopped, "2 of 3 not reached"}

    assert line(%{met: 1, not_met: 1, not_reached: 1}) ==
             {:problem, "1 of 3 not met, 1 of 3 not reached"}
  end

  test "a finished run without expected results does not claim that they were met" do
    assert line(%{met: 0}) == {:stopped, "No expected results"}
    assert line(%{met: 0, bugs: 1}) == {:problem, "No expected results, 1 bug"}
  end

  test "a stopped run says so first" do
    assert line(%{state: :stopped, met: 1, not_reached: 2}) ==
             {:stopped, "Stopped, 2 of 3 not reached"}

    assert line(%{state: :stopped, met: 2, not_reached: 1, bugs: 1}) ==
             {:stopped, "Stopped, 1 of 3 not reached, 1 bug"}

    assert line(%{state: :stopped}) == {:stopped, "Stopped"}
  end

  test "a failed run gives no counts" do
    assert line(%{state: :failed, met: 0, not_reached: 3}) == {:problem, "Failed"}
  end
end
