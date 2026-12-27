defmodule Storybook.Elements.Note do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Note.note/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :suggestion,
        description: "A suggestion",
        attributes: %{title: "Confirm that the ballot was published"},
        slots: ["Publishing gives no confirmation, so it was unclear that it worked."]
      },
      %Variation{
        id: :with_action,
        description: "A plan correction, with a button",
        attributes: %{title: "Ballots are not created from the home page"},
        slots: [
          ~s(They are created from "New ballot."),
          ~s(<:action><button class="joystick-button">Edit test plan</button></:action>)
        ]
      }
    ]
  end
end
