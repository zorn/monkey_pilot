defmodule Storybook.Composites.TestPlanEditor do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.TestPlanEditor.test_plan_editor/1
  def render_source, do: :function
  def container, do: {:div, class: "flex flex-col w-full h-[260px]"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :saved,
        description: "Without colors, because Storybook does not load the app's hooks",
        attributes: %{
          id: "editor",
          form: form("# Vote on a ballot\n\n## 1. A voter ranks the answers"),
          label: "Test plan, in Markdown",
          saved: "# Vote on a ballot\n\n## 1. A voter ranks the answers",
          version: "1",
          outline_display: "1 step, 0 expected results"
        },
        slots: [
          "<MonkeyPilotWeb.Joystick.button disabled>Save</MonkeyPilotWeb.Joystick.button>"
        ]
      },
      %Variation{
        id: :unsaved,
        description: "With an unsaved change",
        attributes: %{
          id: "unsaved-editor",
          form: form("# Vote on a ballot twice"),
          label: "Test plan, in Markdown",
          saved: "# Vote on a ballot",
          version: "1",
          outline_display: "0 steps, 0 expected results"
        },
        slots: [
          "<MonkeyPilotWeb.Joystick.button variant={:main}>Save</MonkeyPilotWeb.Joystick.button>"
        ]
      }
    ]
  end

  defp form(text), do: Phoenix.Component.to_form(%{"text" => text})
end
