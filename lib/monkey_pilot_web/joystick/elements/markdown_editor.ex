defmodule MonkeyPilotWeb.Joystick.Elements.MarkdownEditor do
  @moduledoc false

  use Phoenix.Component

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :value, :string, required: true
  attr :saved, :string, required: true

  @spec markdown_editor(Socket.assigns()) :: Rendered.t()
  def markdown_editor(assigns) do
    ~H"""
    <textarea id={@id} name={@name} aria-label={@label}>{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
    """
  end
end
