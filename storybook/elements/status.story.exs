defmodule Storybook.Elements.Status do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Status.status/1
  def render_source, do: :function

  def variations do
    [
      %Variation{
        id: :never,
        description: "Nothing to show yet",
        attributes: %{kind: :never},
        slots: ["Never run"]
      },
      %Variation{
        id: :now,
        description: "Going on now",
        attributes: %{kind: :now},
        slots: ["Running, 0:41"]
      },
      %Variation{
        id: :met,
        description: "All good",
        attributes: %{kind: :met},
        slots: ["All met"]
      },
      %Variation{
        id: :problem,
        description: "Something is wrong",
        attributes: %{kind: :problem},
        slots: ["1 of 3 not met, 2 bugs"]
      },
      %Variation{
        id: :stopped,
        description: "Cut short",
        attributes: %{kind: :stopped},
        slots: ["Stopped, 2 of 3 not reached"]
      }
    ]
  end
end
