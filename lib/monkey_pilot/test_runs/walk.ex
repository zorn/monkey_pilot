defmodule MonkeyPilot.TestRuns.Walk do
  @moduledoc """
  The process that carries out the tools of a persona during one walk.

  The AI tool calls `call_tool/3` for each tool that the persona uses. The calls run one
  at a time, and each is saved before the persona gets its answer. An action in the browser can
  take long, so this is not the process of the test run, which has to stay free.

  It tells the process that started it, in the message `{MonkeyPilot.TestRuns.Walk, reason}`,
  that the walk is over:

    * `:finished` - the persona finished the run
    * `:failed_actions` - too many actions in the browser failed in a row
    * `{:browser_lost, message}` - the browser is gone
  """

  use GenServer

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.Browser
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.TestRuns.PlanOutline
  alias MonkeyPilot.TestRuns.Record
  alias MonkeyPilot.TestRuns.Tools

  # Failed browser actions in a row.
  @move_on_after 3
  @end_after 10

  # Claude Code cuts off a longer answer of a tool, at about 25,000 tokens.
  @longest_page 40_000
  # For each kind of error, because an app can write any number of them.
  @longest_errors 4_000

  @over "The test run is over. Stop now."

  # Any other reason why an action failed can quote the app, such as the address of a link.
  @own_reasons [:unknown_ref, :timeout, :capture_failed, :closed]

  # `views` has the id of each action that took screenshots, the latest one first. The
  # persona knows them by their numbers, which count from 1.
  @enforce_keys [:run_id, :browser, :outline, :starter]
  defstruct [:run_id, :browser, :outline, :starter, :step, views: [], failures: 0, over?: false]

  @typedoc "`opening` is the action that opened the target app."
  @type options() :: %{
          folder: DataFolder.t(),
          run_id: integer(),
          browser: Browser.t(),
          outline: PlanOutline.t(),
          opening: Browser.Action.t()
        }

  @doc "Starts it, linked to the caller."
  @spec start_link(options()) :: GenServer.on_start()
  def start_link(options), do: GenServer.start_link(__MODULE__, {options, self()})

  @doc "Carries out one tool for the persona, and returns what it learns from it."
  @spec call_tool(pid(), String.t(), term()) :: AiTool.tool_result()
  def call_tool(walk, name, arguments) do
    GenServer.call(walk, {:tool, name, arguments}, :infinity)
  catch
    :exit, _reason -> {:error, @over}
  end

  @doc "How many failed actions in a row end a run."
  @spec end_after() :: pos_integer()
  def end_after, do: @end_after

  @impl GenServer
  def init({options, starter}) do
    :ok = DataFolder.adopt(options.folder)

    state =
      struct!(
        __MODULE__,
        options |> Map.take([:run_id, :browser, :outline]) |> Map.put(:starter, starter)
      )

    {:ok, record_action(state, options.opening)}
  end

  @impl GenServer
  def handle_call({:tool, _name, _arguments}, _from, %{over?: true} = state),
    do: {:reply, {:error, @over}, state}

  def handle_call({:tool, name, arguments}, _from, state) do
    {result, state} =
      case Tools.check(name, arguments) do
        {:ok, {tool, arguments}} -> run(tool, arguments, state)
        {:error, message} -> {{:error, message}, state}
      end

    {:reply, result, state}
  end

  defp run(:start_step, %{step: step}, state) do
    count = length(state.outline.steps)

    if step in 1..count//1 or (count == 0 and step > 0) do
      saved(Record.step(state.run_id, step), "Step #{step} started.", %{state | step: step})
    else
      {{:error, "The test plan has no step #{step}. Its steps have the numbers 1 to #{count}."},
       state}
    end
  end

  defp run(:record_result, result, state) do
    case Record.result(state.run_id, result) do
      :unknown -> {{:error, unknown_result(result.expected_result, state)}, state}
      saved -> saved(saved, "Recorded.", state)
    end
  end

  defp run(:report_finding, %{expected_result: number} = finding, state) do
    {view, finding} = Map.pop!(finding, :view)

    with :ok <- check_reproduction(finding),
         :ok <- check_result(number, state),
         {:ok, action_id} <- find_view(state.views, view) do
      finding = %{finding | step: finding.step || state.step}
      saved(Record.finding(state.run_id, finding, action_id), "Reported.", state)
    else
      {:error, message} -> {{:error, message}, state}
    end
  end

  defp run(:finish_run, _none, state) do
    case Record.missing_results(state.run_id) do
      [] ->
        {{:ok, [{:text, "The test run is finished."}]}, over(state, :finished)}

      missing ->
        numbers = Enum.join(missing, ", ")

        message =
          "These expected results have no record yet: #{numbers}. Record each one, as not_reached when you could not get to it, and then finish the run."

        {{:error, message}, state}
    end
  end

  defp run(tool, arguments, state) do
    {_ok_or_error, action} = act(tool, arguments, state.browser)
    state = state |> record_action(action) |> count_failure(action)
    {answer(action, state), state}
  end

  defp act(:read_page, _none, browser), do: Browser.read(browser)
  defp act(:screenshot, _none, browser), do: Browser.screenshot(browser)
  defp act(:navigate, %{url: url}, browser), do: Browser.navigate(browser, url)
  defp act(:go_back, _none, browser), do: Browser.go_back(browser)
  defp act(:click, %{ref: ref}, browser), do: Browser.click(browser, ref)
  defp act(:fill, %{ref: ref, text: text}, browser), do: Browser.fill(browser, ref, text)

  defp act(:select_option, %{ref: ref, option: option}, browser),
    do: Browser.select_option(browser, ref, option)

  defp act(:press_key, %{key: key}, browser), do: Browser.press_key(browser, key)
  defp act(:wait, %{seconds: seconds}, browser), do: Browser.wait(browser, seconds)

  # The report says for each bug whether it happened again.
  defp check_reproduction(%{type: :bug, reproduction: :not_applicable}) do
    {:error,
     "A bug needs one of these as its reproduction: reproduced, tried_and_failed, or seen_once."}
  end

  defp check_reproduction(_finding), do: :ok

  defp check_result(number, state) do
    if number == nil or Enum.any?(state.outline.expected_results, &(&1.number == number)),
      do: :ok,
      else: {:error, unknown_result(number, state)}
  end

  # Without any screenshots, no number would be right.
  defp find_view([], _view), do: {:ok, nil}

  defp find_view(views, view) do
    latest = length(views)

    if view in 1..latest,
      do: {:ok, Enum.at(views, latest - view)},
      else: {:error, "There is no view #{view}. The latest is view #{latest}."}
  end

  defp saved(:ok, text, state), do: {{:ok, [{:text, text}]}, state}
  # The process of the test run is about to stop this one.
  defp saved(:deleted, _text, state), do: {{:error, @over}, %{state | over?: true}}

  defp unknown_result(number, state) do
    count = length(state.outline.expected_results)

    "The test plan has no expected result #{number}. It has #{count}, counted from 1. When the plan itself is wrong, report a plan_correction."
  end

  defp record_action(state, action) do
    case Record.action(state.run_id, action, state.step) do
      # Reading the page takes no screenshots, so the ones before still show it.
      {:ok, %{after: nil}} -> state
      {:ok, %{id: id}} -> %{state | views: [id | state.views]}
      :deleted -> %{state | over?: true}
    end
  end

  defp count_failure(state, %{error: %{reason: :closed, message: message}}),
    do: over(state, {:browser_lost, message})

  # Reading the page hardly ever fails. If it counted as a success, a persona that reads
  # the page between two tries would never get to the limit.
  defp count_failure(state, %{error: nil, type: type}) when type in [:read, :screenshot],
    do: state

  defp count_failure(state, %{error: nil}), do: %{state | failures: 0}

  defp count_failure(state, _failed) do
    state = %{state | failures: state.failures + 1}
    if state.failures >= @end_after, do: over(state, :failed_actions), else: state
  end

  defp over(state, reason) do
    _ = send(state.starter, {__MODULE__, reason})
    %{state | over?: true}
  end

  defp answer(_action, %{over?: true}), do: {:error, @over}

  defp answer(%{error: nil} = action, state) do
    image = if action.image, do: [{:jpeg, action.image}], else: []
    # The picture is what the persona asked for. It has the refs already.
    text = if action.type == :screenshot, do: evidence(action), else: page(action)
    text = String.trim_leading(view(state) <> text)
    {:ok, image ++ if(text == "", do: [], else: [{:text, text}])}
  end

  defp answer(action, %{failures: failures} = state) do
    move_on =
      if failures >= @move_on_after do
        "\n\nThat was failed action number #{failures} in a row. Do not try this again. Record what you can't reach, and move on to the next expected result or step. After #{@end_after} in a row, the run ends."
      end

    {:error,
     "This did not work#{reason(action.error)}#{move_on}\n\n#{view(state)}#{page(action)}"}
  end

  defp reason(%{reason: reason, message: message}) when reason in @own_reasons, do: ": #{message}"

  defp reason(%{message: message}) do
    ". The reason can quote the app.\n#{content(shorten(message, @longest_errors))}"
  end

  # A finding names its view, because a persona can report it some actions later.
  defp view(%{views: []}), do: ""
  defp view(%{views: views}), do: "This is view #{length(views)}.\n"

  defp page(%{page: nil} = action), do: evidence(action)

  defp page(%{page: page, settled?: settled?} = action) do
    snapshot = shorten(page.snapshot, @longest_page)
    notes = if settled?, do: "", else: "The page was still changing.\n"

    notes <>
      content("Address: #{page.url}\nTitle: #{page.title}\n\n#{snapshot}") <> evidence(action)
  end

  defp evidence(action) do
    for {name, [_ | _] = texts} <- [
          {"Dialogs that the browser accepted", action.dialogs},
          {"Console errors", action.console_errors},
          {"Page errors", action.page_errors},
          {"Failed requests", action.failed_requests}
        ],
        into: "",
        do: "\n\n#{name}:\n#{content(shorten(Enum.join(texts, "\n"), @longest_errors))}"
  end

  defp shorten(text, longest) do
    if String.length(text) > longest,
      do: String.slice(text, 0, longest) <> "\n(There is more.)",
      else: text
  end

  # The app can't know the mark, so its text can't pretend to end here.
  defp content(text) do
    mark = 6 |> :crypto.strong_rand_bytes() |> Base.encode16(case: :lower)
    "[The app's own text begins, #{mark}]\n#{text}\n[The app's own text ends, #{mark}]"
  end
end
