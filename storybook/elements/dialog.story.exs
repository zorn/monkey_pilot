defmodule Storybook.Elements.Dialog do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Dialog.dialog/1
  def render_source, do: :function
  # `contain-layout` keeps each dialog inside its own story.
  def container, do: {:div, class: "block w-full h-[260px] contain-layout"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :question,
        description: "Its yellow button is the safe or usual answer",
        attributes: %{
          id: "question",
          title: "Save your edit to this test plan?",
          on_cancel: %Phoenix.LiveView.JS{}
        },
        slots: [
          "<p>If you discard it, the plan goes back to the last saved version.</p>",
          """
          <:actions>
            <MonkeyPilotWeb.Joystick.button>Discard</MonkeyPilotWeb.Joystick.button>
            <MonkeyPilotWeb.Joystick.button variant={:main}>Save</MonkeyPilotWeb.Joystick.button>
          </:actions>
          """
        ]
      },
      %Variation{
        id: :alert,
        description: "One answer erases something",
        attributes: %{
          id: "alert",
          title: "Delete this test plan?",
          on_cancel: %Phoenix.LiveView.JS{},
          alert: true
        },
        slots: [
          "<p>You can't undo it.</p>",
          """
          <:actions>
            <MonkeyPilotWeb.Joystick.button>Cancel</MonkeyPilotWeb.Joystick.button>
            <MonkeyPilotWeb.Joystick.button variant={:stop}>Delete test plan</MonkeyPilotWeb.Joystick.button>
          </:actions>
          """
        ]
      }
    ]
  end
end
