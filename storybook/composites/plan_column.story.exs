defmodule Storybook.Composites.PlanColumn do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.PlanColumn.plan_column/1
  def render_source, do: :function
  def container, do: {:div, class: "grid w-full h-[360px] grid-cols-[250px]"}

  def variations do
    [
      %Variation{
        id: :never_run,
        description: "On the test plan, before its first run",
        attributes: %{test_plan_path: "/", run_path: "/"}
      },
      %Variation{
        id: :runs,
        description: "On a past run, while the plan can't be run",
        attributes: %{
          test_plan_path: "/",
          current: {:run, 1},
          runs: [
            %{
              id: 2,
              path: "/",
              title_display: "Today, 4:52 PM",
              status: {:problem, "Failed"},
              release_display: "v1.4 candidate, 3f9c2ab"
            },
            %{
              id: 1,
              path: "/",
              title_display: "Dec 22, 4:40 PM",
              status: {:stopped, "Stopped"},
              release_display: "No label, 81d04ce"
            }
          ]
        },
        slots: ["<:note>Set up your AI tool to run this plan.</:note>"]
      },
      %Variation{
        id: :new_run,
        description: "While a run is about to start",
        attributes: %{test_plan_path: "/", run_path: "/", current: :new_run}
      }
    ]
  end
end
