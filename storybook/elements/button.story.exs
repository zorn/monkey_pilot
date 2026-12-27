defmodule Storybook.Elements.Button do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Button.button/1
  def render_source, do: :function

  def variations do
    [
      %Variation{
        id: :main,
        description: "The screen's main action",
        attributes: %{variant: :main},
        slots: ["Create target app"]
      },
      %Variation{
        id: :plain,
        description: "Any other action, including one that only opens a question",
        slots: ["Test commands"]
      },
      %Variation{
        id: :stop,
        description: "Stops a run, or confirms that something gets erased",
        attributes: %{variant: :stop},
        slots: ["Remove 3 runs"]
      },
      %Variation{
        id: :disabled,
        description: "Disabled",
        attributes: %{variant: :main, disabled: true},
        slots: ["Add target app"]
      },
      %Variation{
        id: :link,
        description: "A link that looks like a button, for opening another screen",
        attributes: %{navigate: "/"},
        slots: ["Set up AI tool"]
      }
    ]
  end
end
