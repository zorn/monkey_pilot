defmodule Storybook.Elements.Card do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Card.card/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :default,
        attributes: %{title: "Write your own"},
        slots: [
          "Start from an outline and fill it in.",
          "<:action><MonkeyPilotWeb.Joystick.button>Write plan</MonkeyPilotWeb.Joystick.button></:action>"
        ]
      }
    ]
  end
end
