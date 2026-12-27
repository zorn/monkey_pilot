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
        description: "Two target apps, on the screen of a test plan",
        attributes: %{
          target_apps: [
            %{
              id: 1,
              name: "Flick",
              test_plans: [
                %{
                  id: 1,
                  title: "Draft, edit, and publish a ballot",
                  status: {:problem, "1 of 3 not met, 2 bugs"}
                },
                %{id: 2, title: "Vote on a ballot", status: {:met, "All met"}}
              ]
            },
            %{id: 2, name: "Remember the Bananas", test_plans: []}
          ],
          target_app_path: fn _target_app -> "/" end,
          test_plan_path: fn _test_plan -> "/" end,
          new_test_plan_path: fn _target_app -> "/" end,
          current: {:test_plan, 1},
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
