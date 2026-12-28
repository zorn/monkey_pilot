defmodule Storybook.Composites.Bug do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.Bug.bug/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    bug = %{
      title: "A published ballot still says \"Draft\"",
      mark_display: "Reproduced",
      expected: "The ballot says \"Published\".",
      happened: "It still says \"Draft\" after a reload.",
      steps_to_reproduce: ["Create a ballot.", "Press Publish.", "Reload the page."]
    }

    [
      %Variation{
        id: :with_screenshots,
        description: "With screenshots",
        attributes:
          Map.put(bug, :screenshots, [{"/images/joystick/parked.svg", "After the last action"}])
      },
      %Variation{id: :without_screenshots, description: "Without any", attributes: bug}
    ]
  end
end
