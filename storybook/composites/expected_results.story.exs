defmodule Storybook.Composites.ExpectedResults do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.ExpectedResults.expected_results/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :each_status,
        description: "One of each",
        attributes: %{
          results: [
            %{text: "The ballot is in the list.", status: :met, observed: "It is the first one."},
            %{text: "It says \"Published\".", status: :not_met, observed: "It says \"Draft\"."},
            %{text: "A voter can open it.", status: nil, observed: nil}
          ]
        }
      }
    ]
  end
end
