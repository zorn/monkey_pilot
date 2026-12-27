defmodule MonkeyPilotWeb.Joystick.Elements.Field do
  @moduledoc """
  A one-line text field with its label on the left, and its help and errors below.

  Pass `field={@form[:name]}` to connect it to a form. The field then takes its
  id, name, value, and errors from the form, and shows the errors only after the
  user has used the field.
  """

  use Phoenix.Component

  import MonkeyPilotWeb.CoreComponents, only: [translate_error: 1]

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :label, :string, required: true
  attr :field, Phoenix.HTML.FormField, doc: "A form field, such as `@form[:name]`"
  attr :id, :string, default: nil, doc: "Required without `field`, to connect the label"
  attr :name, :string, default: nil
  attr :value, :any, default: nil

  attr :type, :string,
    default: "text",
    values: ~w(text email number password search tel url)

  attr :code, :boolean,
    default: false,
    doc: "Uses the code font, for a URL, a branch, or a command"

  attr :help, :string, default: nil, doc: "A short explanation below the field"
  attr :errors, :list, default: [], doc: "Error messages, already translated"

  attr :rest, :global,
    include: ~w(autocomplete disabled form inputmode max maxlength min minlength
                pattern placeholder readonly required step)

  @spec field(Socket.assigns()) :: Rendered.t()
  def field(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if used_input?(field), do: Enum.map(field.errors, &translate_error/1), else: []

    assigns
    |> assign(field: nil, errors: errors)
    |> assign(:id, given_or(assigns.id, field.id))
    |> assign(:name, given_or(assigns.name, field.name))
    |> assign(:value, given_or(assigns.value, field.value))
    |> field()
  end

  def field(assigns) do
    ~H"""
    <div class="grid grid-cols-[140px_minmax(0,1fr)] items-start gap-x-4.5">
      <label for={@id} class="pt-2.5 font-bold text-text-strong">{@label}</label>
      <div>
        <span class="joystick-field">
          <input
            type={@type}
            id={@id}
            name={@name}
            value={Phoenix.HTML.Form.normalize_value(@type, @value)}
            class={@code && "joystick-field-code"}
            aria-invalid={@errors != [] && "true"}
            aria-describedby={described_by(@id, @help, @errors)}
            {@rest}
          />
        </span>
        <span :if={@help} id={"#{@id}-help"} class="mt-1.75 block text-[12.5px] text-text-quiet">
          {@help}
        </span>
        <div :if={@errors != []} id={"#{@id}-errors"}>
          <p :for={error <- @errors} class="joystick-mistake">{error}</p>
        </div>
      </div>
    </div>
    """
  end

  # Only `nil` falls back to the form, so a caller can still pass "" or false.
  defp given_or(nil, from_form), do: from_form
  defp given_or(given, _from_form), do: given

  defp described_by(id, help, errors) do
    ids = [help && "#{id}-help", errors != [] && "#{id}-errors"]

    case Enum.filter(ids, & &1) do
      [] -> nil
      ids -> Enum.join(ids, " ")
    end
  end
end
