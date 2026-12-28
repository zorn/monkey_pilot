defmodule Storybook.Composites.FolderRow do
  use MonkeyPilotWeb.Storybook.Story, :component

  def function, do: &Joystick.Composites.FolderRow.folder_row/1
  def render_source, do: :function
  def imports, do: [{MonkeyPilotWeb.Joystick, button: 1}]
  def container, do: {:div, class: "block w-full"}
  def layout, do: :one_column

  def variations do
    [
      %Variation{
        id: :empty,
        description: "Before a folder is picked",
        slots: ["<.button>Choose folder</.button>"]
      },
      %Variation{
        id: :picked,
        description: "With a folder",
        attributes: %{path_display: "~/code/flick"},
        slots: ["<.button>Choose another folder</.button>"]
      },
      %Variation{
        id: :refused,
        description: "With a mistake",
        attributes: %{errors: ["This folder is not in a Git repo."]},
        slots: ["<.button>Choose folder</.button>"]
      }
    ]
  end
end
