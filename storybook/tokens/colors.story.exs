defmodule Storybook.Tokens.Colors do
  use MonkeyPilotWeb.Storybook.Story, :page

  @groups [
    {"Surfaces", ~w(content sidebar card card-chosen field field-edge field-shade line)},
    {"Text", ~w(text text-strong text-quiet title met problem)},
    {"Selected and focused", ~w(selected selected-edge focused focused-edge)},
    {"Buttons", ~w(button button-light button-dark button-text
        main-button main-button-light main-button-dark main-button-text
        stop-button stop-button-light stop-button-dark
        disabled-button disabled-button-light disabled-button-dark disabled-button-text)},
    {"Dialogs", ~w(veil dialog-shadow)}
  ]

  def doc, do: "Every color has a name for its job. The values are in joystick.css."

  def render(assigns) do
    assigns = assign(assigns, :groups, @groups)

    ~H"""
    <section :for={{title, names} <- @groups} class="mb-6">
      <h2 class="mb-3">{title}</h2>
      <ul class="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <li :for={name <- names} class="flex items-center gap-3">
          <span
            class="size-10 shrink-0 border-3 border-line"
            style={"background: var(--color-#{name})"}
          ></span>
          {name}
        </li>
      </ul>
    </section>
    """
  end
end
