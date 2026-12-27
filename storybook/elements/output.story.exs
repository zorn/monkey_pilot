defmodule Storybook.Elements.Output do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Output.output/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :failed,
        description: "A command that failed",
        attributes: %{
          command: "mix ecto.reset",
          text: "** (Mix) The database for Flick couldn't be dropped: connection refused"
        }
      }
    ]
  end
end
