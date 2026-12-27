defmodule Storybook.Elements.Dialog do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Elements.Dialog.dialog/1
  def render_source, do: :function
  def imports, do: [{MonkeyPilotWeb.Joystick, button: 1}]
  # The transform keeps the dialog inside its story, instead of over the page.
  def container, do: {:div, class: "block w-full h-[340px] translate-x-0"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :erases_data,
        description: "Before something is erased",
        attributes: %{
          title: "This erases the local data of Flick",
          on_cancel: {:eval, "%Phoenix.LiveView.JS{}"}
        },
        slots: [
          "<p>MonkeyPilot stops Flick, runs <code>mix ecto.reset</code>, and starts it again.</p>",
          "<:action><.button>Cancel</.button></:action>",
          "<:action><.button variant={:main}>Reset and test</.button></:action>"
        ]
      }
    ]
  end
end
