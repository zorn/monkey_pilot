defmodule Storybook.Elements.Counts do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Counts.counts/1
  def render_source, do: :function

  def variations do
    [
      %Variation{
        id: :report,
        description: "What a test run found",
        slots: [
          ~s(<:item count={2} kind={:problem}>bugs</:item>),
          ~s(<:item count={2} kind={:met}>met</:item>),
          ~s(<:item count={1} kind={:problem}>not met</:item>),
          ~s(<:item count={0}>not reached</:item>)
        ]
      }
    ]
  end
end
