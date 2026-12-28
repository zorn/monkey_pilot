defmodule Storybook.Composites.WalkProgress do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.WalkProgress.walk_progress/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    steps = [
      %{number: 1, title: "A draft ballot can be edited"},
      %{number: 2, title: "A published ballot is ready for voters"}
    ]

    results = [
      %{number: 1, step: 1, text: "The ballot is in the list.", status: :met},
      %{number: 2, step: 1, text: "It has the new title.", status: :not_met},
      %{number: 3, step: 2, text: "It says \"Published\".", status: nil}
    ]

    [
      %Variation{
        id: :running,
        description: "During a walk",
        attributes: %{steps: steps, current: 2, results: results}
      },
      %Variation{
        id: :all_recorded,
        description: "When the step has nothing left to record",
        attributes: %{steps: steps, current: 1, results: results}
      }
    ]
  end
end
