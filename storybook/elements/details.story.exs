defmodule Storybook.Elements.Details do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Details.details/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :run_details,
        description: "The facts of a test run",
        slots: [
          ~s(<:item label="Release">v1.4 candidate, 3f9c2ab</:item>),
          ~s(<:item label="Repo">Did not change during the run</:item>)
        ]
      }
    ]
  end
end
