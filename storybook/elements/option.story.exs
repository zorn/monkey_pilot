defmodule Storybook.Elements.Option do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Option.option/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %VariationGroup{
        id: :group,
        description: "A group, with one option that is not available",
        variations: [
          %Variation{
            id: :chosen,
            attributes: %{
              id: "group-claude",
              name: "group",
              value: "claude_code",
              label: "Claude Code",
              description: "Installed on this computer and signed in.",
              checked: true
            }
          },
          %Variation{
            id: :unavailable,
            attributes: %{
              id: "group-openai",
              name: "group",
              value: "openai",
              label: "OpenAI",
              description: "Not available yet.",
              disabled: true
            }
          }
        ]
      },
      %Variation{
        id: :more,
        description: "With more below the description",
        attributes: %{
          id: "more-claude",
          name: "more",
          value: "claude_code",
          label: "Claude Code",
          description: "Installed on this computer, but not signed in.",
          checked: true
        },
        slots: ["<:more><p>Sign in from a terminal, and then check again.</p></:more>"]
      }
    ]
  end
end
