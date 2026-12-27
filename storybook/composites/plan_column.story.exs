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
        attributes: %{test_plan_path: "/"}
      }
    ]
  end
end
