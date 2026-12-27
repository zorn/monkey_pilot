defmodule MonkeyPilotWeb.Joystick.Composites.FolderRow do
  @moduledoc """
  The folder of a target app, with the button that chooses another on the right.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :path_display, :string, default: nil, doc: "The path, or nothing before one is picked"
  attr :errors, :list, default: [], doc: "Error messages, already translated"

  slot :inner_block, required: true, doc: "The button"

  @spec folder_row(Socket.assigns()) :: Rendered.t()
  def folder_row(assigns) do
    ~H"""
    <div>
      <div class="flex items-center justify-between gap-4">
        <b class="min-w-0 font-code text-[14px] wrap-anywhere">
          {@path_display || gettext("No folder picked")}
        </b>
        {render_slot(@inner_block)}
      </div>
      <p :for={error <- @errors} role="alert" class="joystick-mistake">{error}</p>
    </div>
    """
  end
end
