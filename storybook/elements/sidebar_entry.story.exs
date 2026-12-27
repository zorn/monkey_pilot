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
        id: :small,
        description: "Below another entry",
        attributes: %{navigate: "/", variant: :small},
        slots: ["New test plan"]
      },
      %Variation{
        id: :lines,
        description: "With several lines",
        attributes: %{navigate: "/", variant: :lines},
        slots: ["<b>Today, 9:05 AM</b><span>All met</span><span>main at 4f2a91c</span>"]
      },
      %Variation{
        id: :unavailable,
        description: "Its screen does not exist yet",
        slots: ["Settings"]
      }
    ]
  end
end
