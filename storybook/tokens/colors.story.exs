defmodule Storybook.Tokens.Colors do
  use MonkeyPilotWeb.Storybook.Story, :page

  @groups [
    {"Surfaces", ~w(content sidebar column card card-chosen screenshot step-now field field-edge
        field-shade line veil dialog-shadow)},
    {"Text", ~w(text text-strong text-quiet title met met-selected problem problem-selected)},
    {"Selected and focused", ~w(selected selected-edge focused focused-edge)},
    {"Editor", ~w(markdown-mark markdown-expect markdown-code text-selection line-now)},
    {"Buttons", ~w(button button-light button-dark button-text
        main-button main-button-light main-button-dark main-button-text
        stop-button stop-button-light stop-button-dark
        disabled-button disabled-button-light disabled-button-dark disabled-button-text)}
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
