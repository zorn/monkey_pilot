defmodule MonkeyPilotWeb.Joystick.Composites.ExpectedResults do
  @moduledoc """
  The expected results of a test plan, each with how it turned out in a test run.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :results, :list,
    required: true,
    doc: """
    Each has a `text`, a `status` as in `MonkeyPilot.TestRuns.ExpectedResult`, and what
    the persona saw as `observed`, or `nil`
    """

  @spec expected_results(Socket.assigns()) :: Rendered.t()
  def expected_results(assigns) do
    ~H"""
    <ul class="border-3 border-line bg-card wrap-anywhere">
      <li
        :for={result <- @results}
        class="grid min-h-10 grid-cols-[minmax(0,1fr)_118px] items-center gap-x-4 px-3.5 py-1.75 not-first:border-t-3 not-first:border-line"
      >
        <span>{result.text}</span>
        <b class="text-[13.5px]">
          <Joystick.status kind={kind(result.status)}>{words(result.status)}</Joystick.status>
        </b>
        <span :if={result.observed} class="col-span-2 text-text-quiet">{result.observed}</span>
      </li>
    </ul>
    """
  end

  @doc "The mark of a status, as `Joystick.status` takes it. `nil` is not reached."
  @spec kind(atom()) :: :met | :problem | :stopped
  def kind(:met), do: :met
  def kind(:not_met), do: :problem
  def kind(status) when status in [:not_reached, nil], do: :stopped

  @doc "The words of a status. `nil` is not reached."
  @spec words(atom()) :: String.t()
  def words(:met), do: gettext("Met")
  def words(:not_met), do: gettext("Not met")
  def words(status) when status in [:not_reached, nil], do: gettext("Not reached")
end
