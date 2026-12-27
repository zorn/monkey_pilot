defmodule MonkeyPilotWeb.Joystick.Elements.Flash do
  @moduledoc """
  A short message about something that just happened, with a button to close it.

  It renders nothing when it has no message. The caller places it on the screen.
  See `MonkeyPilotWeb.Layouts.flash_group/1`.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, default: nil, doc: "The default is `flash-` and the kind"
  attr :kind, :atom, required: true, values: [:info, :error]
  attr :flash, :map, default: %{}, doc: "The flash messages, which `kind` picks from"
  attr :title, :string, default: nil
  attr :rest, :global

  slot :inner_block, doc: "The message, in place of one from `flash`"

  @spec flash(Socket.assigns()) :: Rendered.t()
  def flash(assigns) do
    assigns = assign(assigns, :id, assigns.id || "flash-#{assigns.kind}")

    ~H"""
    <div
      :if={message = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      role="alert"
      class={["joystick-message", @kind == :error && "joystick-message-error"]}
      {@rest}
    >
      <div>
        <h2 :if={@title} class="mb-1 text-[20px] leading-[1.15]">{@title}</h2>
        <p>{message}</p>
      </div>
      <button
        type="button"
        class="joystick-close"
        aria-label={gettext("Close")}
        phx-click={
          "lv:clear-flash"
          |> JS.push(value: %{key: @kind})
          |> JS.set_attribute({"hidden", ""}, to: "##{@id}")
        }
      >
        &times;
      </button>
    </div>
    """
  end
end
