defmodule MonkeyPilotWeb.Joystick.Composites.WalkProgress do
  @moduledoc """
  The steps of a test plan during a walk, with the expected results of each. It marks
  where the persona is now.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias MonkeyPilotWeb.Joystick.Composites.ExpectedResults
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :steps, :list, required: true, doc: "Each has a `number` and a `title`"
  attr :current, :integer, default: nil, doc: "The number of the step that the persona is at"

  attr :results, :list,
    required: true,
    doc: """
    The expected results, each with a `number`, a `text`, the number of its `step` or
    `nil`, and a `status`, which is `nil` until it is recorded
    """

  @spec walk_progress(Socket.assigns()) :: Rendered.t()
  def walk_progress(assigns) do
    now = Enum.find(assigns.results, &(&1.step == assigns.current and &1.status == nil))
    assigns = assign(assigns, :now, now && now.number)

    ~H"""
    <div class="flex flex-col gap-1 wrap-anywhere">
      <.result :for={result <- of_step(@results, nil)} result={result} now={@now} />
      <%= for step <- @steps do %>
        <h2 class="not-first:mt-2.5" aria-current={@current == step.number && "step"}>
          {step.number}. {step.title}
        </h2>
        <.result :for={result <- of_step(@results, step.number)} result={result} now={@now} />
        <div
          :if={@current == step.number and @now == nil}
          class="bg-step-now px-2.5 py-1.75 font-bold"
        >
          <Joystick.status kind={:now}>{gettext("Now")}</Joystick.status>
        </div>
      <% end %>
    </div>
    """
  end

  attr :result, :map, required: true
  attr :now, :integer, required: true

  defp result(assigns) do
    ~H"""
    <div class={[
      "flex items-center gap-3 px-2.5 py-1.75",
      @now == @result.number && "bg-step-now"
    ]}>
      <span class="flex-1">{@result.text}</span>
      <b :if={@now == @result.number}>
        <Joystick.status kind={:now}>{gettext("Now")}</Joystick.status>
      </b>
      <b :if={@result.status}>
        <Joystick.status kind={ExpectedResults.kind(@result.status)}>
          {ExpectedResults.words(@result.status)}
        </Joystick.status>
      </b>
    </div>
    """
  end

  defp of_step(results, step), do: Enum.filter(results, &(&1.step == step))
end
