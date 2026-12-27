defmodule Storybook.Composites.TargetAppFields do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.TargetAppFields.target_app_fields/1
  def render_source, do: :function
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :new,
        description: "Before anything is filled in",
        attributes: %{
          form: form(%{"expected_branch" => "main"}, :new),
          name_help: "Taken from the folder name. Change it to anything you like."
        }
      },
      %Variation{
        id: :filled_in,
        description: "Filled in",
        attributes: %{
          form:
            form(
              %{
                "name" => "Flick",
                "url" => "http://localhost:4010",
                "expected_branch" => "main",
                "shell" => "fish",
                "start_command" => "PORT=4010 mix phx.server",
                "reset_command" => "mix ecto.reset",
                "starting_state" => "Sample ballots from the seed file. No accounts."
              },
              :filled_in
            )
        }
      }
    ]
  end

  defp form(params, name), do: Phoenix.Component.to_form(params, as: name)
end
