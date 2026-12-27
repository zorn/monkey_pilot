defmodule MonkeyPilotWeb.Joystick.Composites.Bug do
  @moduledoc """
  A bug that a persona found: what was expected, what happened, and how to see it again.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :title, :string, required: true
  attr :mark_display, :string, default: nil, doc: "Whether the persona could reproduce it"
  attr :expected, :string, required: true
  attr :happened, :string, required: true
  attr :steps_to_reproduce, :list, required: true, doc: "Sentences, in order"

  attr :screenshots, :list,
    default: [],
    doc: "The paths of images, each with what it shows, as `{src, alt}`"

  @spec bug(Socket.assigns()) :: Rendered.t()
  def bug(assigns) do
    ~H"""
    <article class="flex flex-col gap-2.5 border-3 border-line bg-card pt-3.5 pr-4 pb-4 pl-4.5 wrap-anywhere">
      <div class="flex items-center gap-3.5">
        <h3 class="flex-1 text-problem!">{@title}</h3>
        <span :if={@mark_display} class="text-text-quiet">{@mark_display}</span>
      </div>
      <div class={["grid gap-6", @screenshots != [] && "grid-cols-[minmax(0,1fr)_270px]"]}>
        <div class="flex flex-col gap-1.75">
          <p><b>{gettext("Expected:")}</b> {@expected}</p>
          <p><b>{gettext("Happened:")}</b> {@happened}</p>
          <div :if={@steps_to_reproduce != []}>
            <p><b>{gettext("Steps to reproduce")}</b></p>
            <ol class="mt-1 list-decimal pl-5.5">
              <li :for={step <- @steps_to_reproduce}>{step}</li>
            </ol>
          </div>
        </div>
        <div :if={@screenshots != []} class="flex flex-col gap-2.5">
          <img
            :for={{src, alt} <- @screenshots}
            src={src}
            alt={alt}
            class="aspect-16/10 w-full border-4 border-line bg-screenshot object-cover object-left-top"
          />
        </div>
      </div>
    </article>
    """
  end
end
