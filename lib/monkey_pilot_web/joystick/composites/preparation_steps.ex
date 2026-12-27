defmodule MonkeyPilotWeb.Joystick.Composites.PreparationSteps do
  @moduledoc """
  The steps that get a target app ready, each with its status.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias MonkeyPilotWeb.Joystick
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :name, :string, required: true, doc: "The name of the target app"

  attr :steps, :list,
    required: true,
    doc: """
    The steps with their statuses, as `MonkeyPilot.TargetApps.Preparation` and
    `MonkeyPilot.TestRuns.Step` name them
    """

  attr :progress_display, :string, default: nil, doc: "How far the step that is now has come"

  @spec preparation_steps(Socket.assigns()) :: Rendered.t()
  def preparation_steps(assigns) do
    ~H"""
    <ul class="border-3 border-line bg-card">
      <li
        :for={{step, status} <- @steps}
        class="flex gap-4 px-3.5 py-2.25 not-first:border-t-3 not-first:border-line"
      >
        <span class="flex-1">{label(step, @name)}</span>
        <span class="w-[110px]">
          <Joystick.status kind={kind(status)}>
            {words(status, @progress_display)}
          </Joystick.status>
        </span>
      </li>
    </ul>
    """
  end

  defp label(:install_browser, _name),
    do: gettext("Download the test browser. About 370 MB, first run only.")

  defp label(:open_browser, name), do: gettext("Open %{name} in the test browser", name: name)
  defp label(:stop, name), do: gettext("Stop %{name}", name: name)
  defp label(:reset, _name), do: gettext("Reset its local data")
  defp label(:start, name), do: gettext("Start %{name}", name: name)

  defp kind(:done), do: :met
  defp kind(:failed), do: :problem
  defp kind(:not_reached), do: :stopped
  defp kind(:waiting), do: :never
  defp kind(status) when status in [:now, :stopped], do: status

  defp words(:now, progress) when progress != nil,
    do: gettext("Now, %{progress}", progress: progress)

  defp words(status, _progress), do: words(status)

  defp words(:waiting), do: gettext("Waiting")
  defp words(:now), do: gettext("Now")
  defp words(:done), do: gettext("Done")
  defp words(:failed), do: gettext("Failed")
  defp words(:stopped), do: gettext("Stopped")
  defp words(:not_reached), do: gettext("Not reached")
end
