defmodule MonkeyPilotWeb.TestRunTextTest do
  use ExUnit.Case, async: true

  alias MonkeyPilot.TestRuns.ExpectedResult
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.TestRun
  alias MonkeyPilotWeb.TestRunText

  test "a time is as short as today's date allows" do
    now = ~N[2026-12-24 17:30:00]

    for {time, words} <- [
          {~N[2026-12-24 00:05:00], "Today, 12:05 AM"},
          {~N[2026-12-23 23:59:00], "Dec 23, 11:59 PM"},
          {~N[2026-02-03 16:40:00], "Feb 3, 4:40 PM"},
          {~N[2025-12-24 09:00:00], "Dec 24, 2025, 9:00 AM"}
        ] do
      assert TestRunText.time(time, now) == words
    end
  end

  test "a run that goes on says how long so far, because its entry says that it runs" do
    run = %TestRun{state: :running, seconds: 41, expected_results: [], findings: []}
    assert TestRunText.status(run) == {:now, "0:41 so far"}
    assert TestRunText.status(%{run | state: :getting_ready}) == {:now, "Getting ready"}
  end

  describe "the opening sentence of a report" do
    # `found` counts the statuses of the expected results, and the bugs.
    defp opening(fields, found) do
      {bugs, statuses} = Keyword.pop(found, :bugs, 0)

      expected_results =
        for {status, count} <- statuses,
            _result <- 1..count,
            do: %ExpectedResult{status: status}

      findings = [%Finding{type: :suggestion} | List.duplicate(%Finding{type: :bug}, bugs)]

      %TestRun{
        walk_started_at: ~U[2026-12-24 17:30:00Z],
        expected_results: expected_results,
        findings: findings
      }
      |> struct!(fields)
      |> TestRunText.opening()
    end

    test "gives what a finished run found, with no verdict" do
      for {found, sentence} <- [
            {[met: 3], "All 3 expected results met. No bugs."},
            {[met: 1], "The expected result was met. No bugs."},
            {[met: 3, bugs: 1], "1 bug. All 3 expected results met."},
            {[met: 2, not_met: 1, bugs: 2], "2 bugs. 1 of 3 expected results not met."},
            {[not_met: 1], "No bugs. 1 of 1 expected result not met."},
            {[met: 1, not_reached: 2], "No bugs. 2 of 3 expected results not reached."},
            {[met: 1, not_met: 1, not_reached: 1, bugs: 1],
             "1 bug. 1 of 3 expected results not met, and 1 not reached."},
            {[], "No bugs. The test plan has no expected results."},
            {[bugs: 2], "2 bugs. The test plan has no expected results."}
          ] do
        assert opening([state: :finished], found) == sentence
      end
    end

    test "says first why a run ended early, and does not claim that there are no bugs" do
      for {fields, found, sentence} <- [
            {[state: :stopped, cause: :time_limit, cause_detail: "10"], [met: 1, nil: 2],
             "Stopped at the 10-minute limit. 2 of 3 expected results not reached."},
            {[state: :stopped, cause: :usage_limit, cause_detail: "5"], [met: 1, not_met: 1],
             "Stopped at the $5 usage limit. 1 of 2 expected results not met."},
            {[state: :stopped, cause: :user], [met: 2, not_reached: 1, bugs: 1],
             "You stopped this run. 1 bug. 1 of 3 expected results not reached."},
            {[state: :failed, cause: :ai_tool_failed], [met: 3],
             "Failed. Your AI tool stopped working."}
          ] do
        assert opening(fields, found) == sentence
      end
    end

    test "of a run that never got to test anything has no counts" do
      fields = [state: :stopped, cause: :user, walk_started_at: nil]
      assert opening(fields, []) == "You stopped this run."
    end
  end
end
