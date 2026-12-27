defmodule Storybook.Elements.Status do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Status.status/1
  def render_source, do: :function

  def variations do
    for {kind, words} <- [
          waiting: "Waiting",
          now: "Now",
          met: "Done",
          problem: "Failed",
          stopped: "Not reached"
        ] do
      %Variation{id: kind, attributes: %{kind: kind}, slots: [words]}
    end
  end
end
