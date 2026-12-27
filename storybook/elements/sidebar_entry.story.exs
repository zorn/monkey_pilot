defmodule Storybook.Elements.SidebarEntry do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.SidebarEntry.sidebar_entry/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}

  def variations do
    [
      %Variation{
        id: :plain,
        description: "Opens a screen",
        attributes: %{navigate: "/"},
        slots: ["Settings"]
      },
      %Variation{
        id: :current,
        description: "Its screen is shown, and another column has the focus",
        attributes: %{navigate: "/", current: true},
        slots: ["Settings"]
      },
      %Variation{
        id: :test_plan,
        description: "Below its target app",
        attributes: %{navigate: "/", variant: :test_plan},
        slots: ["New test plan"]
      },
      %Variation{
        id: :unavailable,
        description: "Its screen does not exist yet",
        slots: ["Settings"]
      }
    ]
  end
end
