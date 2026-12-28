defmodule Storybook.Composites.PreparationSteps do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.PreparationSteps.preparation_steps/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :running,
        description: "While it runs",
        attributes: %{name: "Flick", steps: [stop: :done, reset: :now, start: :waiting]}
      },
      %Variation{
        id: :test_run,
        description: "For the first test run, which downloads the browser",
        attributes: %{
          name: "Flick",
          progress_display: "Chromium 40%",
          steps: [
            install_browser: :now,
            stop: :waiting,
            reset: :waiting,
            start: :waiting,
            open_browser: :waiting
          ]
        }
      },
      %Variation{
        id: :failed,
        description: "After a command failed",
        attributes: %{name: "Flick", steps: [stop: :done, reset: :failed, start: :not_reached]}
      }
    ]
  end
end
