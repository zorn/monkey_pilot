defmodule Storybook.Elements.Message do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Message.message/1
  def render_source, do: :function
  def imports, do: [{MonkeyPilotWeb.Joystick, button: 1}]
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :info,
        description: "With an action",
        attributes: %{title: "Set up your AI tool first, and it can fill this in."},
        slots: [
          "It reads the repo and suggests the URL and commands.",
          "<:action><.button>Set up AI tool</.button></:action>"
        ]
      },
      %Variation{
        id: :warn,
        description: "A warning",
        attributes: %{kind: :warn, title: "MonkeyPilot can't run this target app yet"},
        slots: ["Still missing: start command, reset command."]
      },
      %Variation{
        id: :error,
        description: "Something went wrong",
        attributes: %{kind: :error, title: "The reset command didn't work"},
        slots: ["It ended with exit status 1."]
      }
    ]
  end
end
