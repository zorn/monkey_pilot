defmodule MonkeyPilotWeb.TestRunText do
  @moduledoc """
  The words for a test run: when it was, which release it tested, and how it ended.
  """

  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilot.TargetApps.Release
  alias MonkeyPilot.TestRuns.TestRun
  alias MonkeyPilotWeb.TestPlanStatus

  @doc "Returns the facts of a test run that its status line needs. No run can test anything yet."
  @spec facts(TestRun.t()) :: TestPlanStatus.last_run()
  def facts(%TestRun{test_plan_text: text, state: state}) do
    %{
      test_plan_text: text,
      state: state,
      seconds: 0,
      met: 0,
      not_met: 0,
      not_reached: 0,
      bugs: 0
    }
  end

  @doc "Returns the status line of a test run, whatever its test plan says now."
  @spec status(TestRun.t()) :: TestPlanStatus.line()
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

  def headline(%TestRun{cause: :no_walk_yet}),
    do: gettext("Stopped. MonkeyPilot can't follow a test plan yet.")

  defp failure(:reset_failed), do: gettext("The reset command didn't work.")
  defp failure(:start_failed), do: gettext("The start command didn't work.")
  defp failure(:no_answer), do: gettext("The target app didn't answer.")
  defp failure(:already_answers), do: gettext("Something else was running at its address.")
  defp failure(:folder_missing), do: gettext("The folder was gone.")
  defp failure(:shell_not_found), do: gettext("MonkeyPilot couldn't find the shell.")
  defp failure(:busy), do: gettext("MonkeyPilot was testing commands.")
  defp failure(:no_browser), do: gettext("The test browser couldn't be downloaded.")
  defp failure(:browser_failed), do: gettext("The test browser couldn't open the app.")
  defp failure(:crashed), do: gettext("MonkeyPilot was cut off.")

  @doc "Says that nothing was tested, and why."
  @spec nothing_tested(TestRun.t(), target_app_name :: String.t()) :: String.t()
  def nothing_tested(%TestRun{cause: :no_walk_yet}, name) do
    gettext("Nothing was tested. MonkeyPilot only got %{name} ready and opened it.", name: name)
  end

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

  def detail(%TestRun{cause_detail: detail}), do: detail
end
