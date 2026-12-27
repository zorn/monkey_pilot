defmodule MonkeyPilotWeb.TestRunText do
  @moduledoc """
  The words for a test run: when it was, which release it tested, and how it ended.
  """

  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TestRuns.Finding
  alias MonkeyPilot.TestRuns.TestRun
  alias MonkeyPilotWeb.TestPlanStatus

  @doc """
  Returns the facts of a test run that its status line and its opening sentence need. An
  expected result without a record was not reached.
  """
  @spec facts(TestRun.t()) :: TestPlanStatus.last_run()
  def facts(%TestRun{expected_results: expected_results, findings: findings} = run) do
    counts = Enum.frequencies_by(expected_results, &(&1.status || :not_reached))

    %{
      test_plan_text: run.test_plan_text,
      state: run.state,
      seconds: run.seconds || 0,
      met: Map.get(counts, :met, 0),
      not_met: Map.get(counts, :not_met, 0),
      not_reached: Map.get(counts, :not_reached, 0),
      bugs: Enum.count(findings, &(&1.type == :bug))
    }
  end

  @doc """
  Says how long a walk took, and what it used. The usage is an estimate, so it is always
  "about".
  """
  @spec took(TestRun.t()) :: String.t()
  def took(run) do
    clock = TestPlanStatus.clock(run.seconds || 0)
    time = if run.ended_at, do: clock, else: gettext("%{time} so far", time: clock)

    if run.usage_usd,
      do: gettext("%{time}, about %{usage} of usage", time: time, usage: dollars(run.usage_usd)),
      else: time
  end

  defp dollars(usd), do: "$" <> :erlang.float_to_binary(usd / 1, decimals: 2)

  @doc "Says where a walk stops by itself."
  @spec limits(%{time_ms: pos_integer(), usage_usd: number()}) :: String.t()
  def limits(%{time_ms: time_ms, usage_usd: usage}) do
    gettext("%{minutes} minutes or $%{usage}",
      minutes: div(time_ms, :timer.minutes(1)),
      usage: usage
    )
  end

  @doc """
  Returns the status line of a test run in the plan column, whatever its test plan says now.
  """
  @spec status(TestRun.t()) :: TestPlanStatus.line()
  # The title of its entry says already that it is running.
  def status(%TestRun{state: :running} = run) do
    {:now, gettext("%{time} so far", time: TestPlanStatus.clock(run.seconds || 0))}
  end

  def status(run), do: TestPlanStatus.line(run.test_plan_text, facts(run))

  @doc "Says when a test run started, on this computer's clock."
  @spec started(TestRun.t()) :: String.t()
  def started(%TestRun{inserted_at: started_at}) do
    time(local(started_at), NaiveDateTime.local_now())
  end

  @doc "Writes a local time as short as `now` allows."
  @spec time(NaiveDateTime.t(), NaiveDateTime.t()) :: String.t()
  def time(time, now) do
    cond do
      NaiveDateTime.to_date(time) == NaiveDateTime.to_date(now) ->
        gettext("Today, %{time}", time: Calendar.strftime(time, "%-I:%M %p"))

      time.year == now.year ->
        Calendar.strftime(time, "%b %-d, %-I:%M %p")

      true ->
        Calendar.strftime(time, "%b %-d, %Y, %-I:%M %p")
    end
  end

  defp local(utc) do
    utc
    |> DateTime.to_naive()
    |> NaiveDateTime.to_erl()
    |> :calendar.universal_time_to_local_time()
    |> NaiveDateTime.from_erl!()
  end

  @doc "Says which release a test run tested, for the list of runs."
  @spec release(TestRun.t()) :: String.t()
  def release(%TestRun{label: label, release_at_start: release}) do
    "#{label || gettext("No label")}, #{commit(release)}"
  end

  @doc "Says what a test run tested, for the top of its own screen."
  @spec subject(TestRun.t(), target_app_name :: String.t()) :: String.t()
  def subject(%TestRun{label: label, release_at_start: release}, name) do
    Enum.join(Enum.filter([name, label, place(release)], & &1), ", ")
  end

  defp place(%Release{branch: nil} = release), do: commit(release)

  defp place(%Release{branch: branch} = release) do
    gettext("%{branch} at %{commit}", branch: branch, commit: commit(release))
  end

  @doc "Shortens the commit of a release, as Git does."
  @spec commit(Release.t()) :: String.t()
  def commit(%Release{commit: commit}), do: String.slice(commit, 0, 7)

  @doc "Counts the files with uncommitted changes, or returns `nil` when there are none."
  @spec uncommitted(Release.t()) :: String.t() | nil
  def uncommitted(%Release{uncommitted_files: 0}), do: nil

  def uncommitted(%Release{uncommitted_files: count}) do
    ngettext(
      "%{count} file has uncommitted changes.",
      "%{count} files have uncommitted changes.",
      count
    )
  end

  @doc "Says whether the repo stayed the same while a test run went on."
  @spec repo_change(TestRun.t()) :: String.t()
  def repo_change(%TestRun{release_at_end: nil}), do: gettext("Unknown at the end of the run")

  def repo_change(%TestRun{release_at_start: release, release_at_end: release}),
    do: gettext("Did not change during the run")

  def repo_change(%TestRun{release_at_start: before, release_at_end: later}) do
    if before.branch == later.branch and before.commit == later.commit,
      do: gettext("Files changed during the run"),
      else: gettext("Changed during the run, to %{place}", place: place(later))
  end

  @doc "Says in a few words how a test run ended."
  @spec headline(TestRun.t()) :: String.t()
  def headline(%TestRun{state: :failed, cause: cause}) do
    gettext("Failed. %{reason}", reason: failure(cause))
  end

  def headline(%TestRun{cause: :user}), do: gettext("You stopped this run.")
  def headline(%TestRun{cause: :quit}), do: gettext("Stopped, because you quit MonkeyPilot.")

  def headline(%TestRun{cause: :time_limit, cause_detail: minutes}),
    do: gettext("Stopped at the %{minutes}-minute limit.", minutes: minutes)

  def headline(%TestRun{cause: :usage_limit, cause_detail: usage}),
    do: gettext("Stopped at the $%{usage} usage limit.", usage: usage)

  def headline(%TestRun{cause: :failed_actions, cause_detail: count}) do
    gettext("Stopped after %{count} failed browser actions in a row.", count: count)
  end

  def headline(%TestRun{state: :finished}), do: gettext("Finished.")

  @doc """
  The sentence that opens a report: how the run ended, unless it finished, and what it
  found. It gives counts and no verdict.
  """
  @spec opening(TestRun.t()) :: String.t()
  def opening(%TestRun{walk_started_at: nil} = run), do: headline(run)

  def opening(%TestRun{state: :finished} = run) do
    facts = facts(run)

    case {bugs(facts), shortfall(facts)} do
      {nil, nil} when facts.met == 0 ->
        gettext("No bugs. The test plan has no expected results.")

      {bugs, nil} when facts.met == 0 ->
        "#{bugs} " <> gettext("The test plan has no expected results.")

      {bugs, nil} ->
        # Good news first, and a bug first of all.
        met =
          ngettext(
            "The expected result was met.",
            "All %{count} expected results met.",
            facts.met
          )

        if bugs, do: "#{bugs} #{met}", else: "#{met} " <> gettext("No bugs.")

      {bugs, shortfall} ->
        "#{bugs || gettext("No bugs.")} #{shortfall}"
    end
  end

  # What it found is not all there is, so it does not say "No bugs."
  def opening(run) do
    facts = facts(run)
    [headline(run), bugs(facts), shortfall(facts)] |> Enum.filter(& &1) |> Enum.join(" ")
  end

  defp bugs(%{bugs: 0}), do: nil
  defp bugs(%{bugs: count}), do: ngettext("1 bug.", "%{count} bugs.", count)

  defp shortfall(%{not_met: 0, not_reached: 0}), do: nil

  defp shortfall(%{met: met, not_met: not_met, not_reached: not_reached}) do
    total = met + not_met + not_reached

    words =
      cond do
        not_reached == 0 -> gettext("not met")
        not_met == 0 -> gettext("not reached")
        true -> gettext("not met, and %{count} not reached", count: not_reached)
      end

    count = if not_met > 0, do: not_met, else: not_reached

    ngettext(
      "%{part} of %{count} expected result %{words}.",
      "%{part} of %{count} expected results %{words}.",
      total,
      part: count,
      words: words
    )
  end

  defp failure(:reset_failed), do: gettext("The reset command didn't work.")
  defp failure(:start_failed), do: gettext("The start command didn't work.")
  defp failure(:no_answer), do: gettext("The target app didn't answer.")
  defp failure(:already_answers), do: gettext("Something else was running at its address.")
  defp failure(:folder_missing), do: gettext("The folder was gone.")
  defp failure(:shell_not_found), do: gettext("MonkeyPilot couldn't find the shell.")
  defp failure(:busy), do: gettext("MonkeyPilot was testing commands.")
  defp failure(:no_browser), do: gettext("The test browser couldn't be downloaded.")
  defp failure(:browser_failed), do: gettext("The test browser couldn't open the app.")
  defp failure(:browser_lost), do: gettext("The test browser stopped.")
  defp failure(:ai_tool_failed), do: gettext("Your AI tool stopped working.")

  defp failure(:ai_tool_unfinished),
    do: gettext("Your AI tool stopped before the end of the test plan.")

  defp failure(:crashed), do: gettext("MonkeyPilot was cut off.")

  @doc "Names the type of a finding, as the start of a line."
  @spec finding_type(Finding.t()) :: String.t()
  def finding_type(%Finding{type: :bug}), do: gettext("Bug:")
  def finding_type(%Finding{type: :suggestion}), do: gettext("Suggestion:")
  def finding_type(%Finding{type: :plan_correction}), do: gettext("Plan correction:")

  @doc "Says whether the persona saw a bug more than once, or `nil` when that does not apply."
  @spec reproduction(Finding.t()) :: String.t() | nil
  def reproduction(%Finding{reproduction: :reproduced}), do: gettext("Reproduced")
  def reproduction(%Finding{reproduction: :seen_once}), do: gettext("Seen once")

  def reproduction(%Finding{reproduction: :tried_and_failed}),
    do: gettext("Seen once, not reproduced")

  def reproduction(%Finding{}), do: nil

  @doc "Says that nothing was tested, and why. It is for a run whose walk never began."
  @spec nothing_tested(TestRun.t(), target_app_name :: String.t()) :: String.t()
  def nothing_tested(%TestRun{cause: cause}, name)
      when cause in [:no_browser, :browser_failed] do
    gettext("Nothing was tested, because MonkeyPilot couldn't open %{name} in the test browser.",
      name: name
    )
  end

  def nothing_tested(%TestRun{state: :failed, cause: cause}, name) when cause != :crashed do
    gettext(
      "Nothing was tested, because MonkeyPilot couldn't get %{name} to its starting state.",
      name: name
    )
  end

  def nothing_tested(_run, name) do
    gettext("Nothing was tested, because the run ended before %{name} was ready.", name: name)
  end

  @doc "Returns what else there is to say about the cause, or `nil`."
  @spec detail(TestRun.t()) :: String.t() | nil
  def detail(%TestRun{cause: :reset_failed, cause_detail: status}),
    do: gettext("The command ended with exit status %{status}.", status: status)

  def detail(%TestRun{cause: :start_failed, cause_detail: status}) do
    gettext("The command ended with exit status %{status} before the app answered.",
      status: status
    )
  end

  def detail(%TestRun{cause: :no_answer, cause_detail: seconds}) do
    ngettext(
      "The start command ran for %{count} second.",
      "The start command ran for %{count} seconds.",
      String.to_integer(seconds)
    )
  end

  def detail(%TestRun{cause: :already_answers}),
    do: gettext("MonkeyPilot only stops what it started. Stop the other app, then try again.")

  # What the AI tool said is not MonkeyPilot's own sentence.
  def detail(%TestRun{cause: :ai_tool_failed, cause_detail: message}) when message != nil,
    do: gettext("It said: %{message}", message: message)

  def detail(%TestRun{state: :failed, cause_detail: detail}), do: detail

  # The headline says it.
  def detail(_run), do: nil
end
