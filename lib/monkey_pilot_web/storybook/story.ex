defmodule MonkeyPilotWeb.Storybook.Story do
  @moduledoc """
  `PhoenixStorybook.Story`, with `Joystick` aliased for the story:

      use MonkeyPilotWeb.Storybook.Story, :component

      def function, do: &Joystick.Elements.Button.button/1

  The alias does not reach the text of a slot or a template. Write the full
  module name there.
  """

  defmacro __using__(type) do
    quote do
      use PhoenixStorybook.Story, unquote(type)

      alias MonkeyPilotWeb.Joystick
    end
  end
end
