defmodule Storybook.Composites.Sidebar do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.Sidebar.sidebar/1
  def render_source, do: :function
  def container, do: {:div, class: "grid w-full h-[360px] grid-cols-[250px]"}

  def variations do
    [
      %Variation{
        id: :empty,
        description: "No target apps",
        attributes: %{add_target_app_path: "/", settings_path: "/"}
      },
      %Variation{
        id: :target_apps,
        description: "Two target apps, before they have a screen",
        attributes: %{
          target_apps: [%{name: "Flick"}, %{name: "Remember the Bananas"}],
          add_target_app_path: "/",
          settings_path: "/"
        }
      },
      %Variation{
        id: :current,
        description: "On the Settings screen",
        attributes: %{add_target_app_path: "/", settings_path: "/", current: :settings}
      },
      %Variation{
        id: :unavailable,
        description: "Before those screens exist"
      }
    ]
  end
end
