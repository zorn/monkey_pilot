defmodule Storybook.Elements.Field do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Field.field/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :plain,
        description: "With help",
        attributes: %{
          id: "name",
          label: "Name",
          value: "flick",
          help: "Taken from the folder name. Change it to anything you like."
        }
      },
      %Variation{
        id: :code,
        description: "For a URL, a branch, or a command",
        attributes: %{id: "start", label: "Start command", value: "mix phx.server", code: true}
      },
      %Variation{
        id: :mistake,
        description: "With a mistake",
        attributes: %{
          id: "url",
          label: "URL",
          value: "https://example.com",
          code: true,
          help: "Only addresses on this computer.",
          errors: ["This address is not on this computer."]
        }
      }
    ]
  end
end
