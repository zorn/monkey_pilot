defmodule Storybook.Layouts.Window do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Layouts.Window.window/1
  def render_source, do: :function
  def container, do: {:div, class: "w-full h-[480px]"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :default,
        description: "Click into the field, and the sidebar's yellow brackets turn gray-blue",
        slots: [
          """
          <:sidebar>
            <MonkeyPilotWeb.Joystick.sidebar add_target_app_path="/" settings_path="/" current={:settings} />
          </:sidebar>
          """,
          """
          <div class="flex max-w-[720px] flex-col gap-3">
            <h1>Settings</h1>
            <MonkeyPilotWeb.Joystick.field id="minutes" label="Minutes" value="10" />
          </div>
          """
        ]
      },
      %Variation{
        id: :column,
        description: "With a middle column, which has the yellow brackets first",
        slots: [
          """
          <:sidebar>
            <MonkeyPilotWeb.Joystick.sidebar add_target_app_path="/" settings_path="/" current={:settings} />
          </:sidebar>
          """,
          """
          <:column><MonkeyPilotWeb.Joystick.plan_column test_plan_path="/" /></:column>
          """,
          """
          <div class="p-7"><h1>Test plan</h1></div>
          """
        ]
      }
    ]
  end
end
