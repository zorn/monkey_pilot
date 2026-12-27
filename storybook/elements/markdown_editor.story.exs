defmodule Storybook.Elements.MarkdownEditor do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.MarkdownEditor.markdown_editor/1
  def render_source, do: :function
  def container, do: {:div, class: "flex flex-col w-full h-[260px]"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :saved,
        description: "Without colors and counts, because Storybook does not load the app's hooks",
        attributes: %{
          id: "editor",
          name: "text",
          label: "Test plan, in Markdown",
          value: "# Vote on a ballot\n\n## 1. A voter ranks the answers",
          saved: "# Vote on a ballot\n\n## 1. A voter ranks the answers"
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
          name: "text",
          label: "Test plan, in Markdown",
          value: "# Vote on a ballot twice",
          saved: "# Vote on a ballot"
        },
        slots: [
          "<MonkeyPilotWeb.Joystick.button variant={:main}>Save</MonkeyPilotWeb.Joystick.button>"
        ]
      }
    ]
  end
end
