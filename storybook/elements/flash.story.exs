defmodule Storybook.Elements.Flash do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Flash.flash/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}

  def variations do
    [
      %Variation{
        id: :info,
        description: "Something happened",
        attributes: %{id: "story-info", kind: :info},
        slots: ["Target app created."]
      },
      %Variation{
        id: :error,
        description: "Something went wrong",
        attributes: %{
          id: "story-error",
          kind: :error,
          title: "Lost the connection to MonkeyPilot"
        },
        slots: ["Trying to reconnect"]
      }
    ]
  end
end
