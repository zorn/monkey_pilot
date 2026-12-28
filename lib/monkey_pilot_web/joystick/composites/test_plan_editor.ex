defmodule MonkeyPilotWeb.Joystick.Composites.TestPlanEditor do
  @moduledoc """
  A form with one large field for a test plan in Markdown, and a bar below it with the
  buttons.

  The field colors headings, `**Expect:**`, and code. It marks each line that
  differs from the saved text, and Enter carries a list on. The bar says what the plan
  has, and whether there are unsaved changes. The browser asks before it closes or
  reloads the page with unsaved changes.

  It fills the rest of a content column that does not scroll. See
  `MonkeyPilotWeb.Joystick.Layouts.Window`.

  The colors and the marks come from a hook, so Storybook shows the text without them.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias Phoenix.LiveView.ColocatedHook
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :form, Phoenix.HTML.Form, required: true, doc: "Has the plan as `text`"
  attr :label, :string, required: true, doc: "Names the field for a screen reader"
  attr :saved, :string, required: true, doc: "The last saved text"

  attr :version, :string,
    required: true,
    doc: """
    Names the saved text that the edit started from. The form's events send it back as
    `version`, also after a lost connection
    """

  attr :reconnecting, :boolean,
    default: false,
    doc: """
    Whether the form is back after a lost connection, and its text has not arrived yet. A
    field with the focus then keeps what it shows
    """

  attr :outline_display, :string, required: true, doc: "What the plan has, such as `2 steps`"
  attr :rest, :global, doc: "The form's events, `phx-change` and `phx-submit`"

  slot :inner_block, required: true, doc: "The buttons"

  @spec test_plan_editor(Socket.assigns()) :: Rendered.t()
  def test_plan_editor(assigns) do
    assigns = assign(assigns, :unsaved, assigns.form[:text].value != assigns.saved)

    ~H"""
    <.form
      for={@form}
      id={@id}
      phx-hook=".TestPlanEditor"
      autocomplete="off"
      class="flex min-h-0 flex-1 flex-col"
      {@rest}
    >
      <input type="hidden" name="version" value={@version} />
      <div class="joystick-editor">
        <div class="joystick-editor-scroll">
          <div class="joystick-editor-sheet">
            <div
              id={"#{@id}-colored"}
              class="joystick-markdown"
              aria-hidden="true"
              phx-update="ignore"
            >
            </div>
            <%!-- LiveView leaves a field with the focus alone. Without an unsaved edit, it
            must still show a text that another window saved. After a lost connection,
            nobody knows yet whether it has one. --%>
            <textarea
              id={"#{@id}-field"}
              name={@form[:text].name}
              phx-patch-focused={!@unsaved and !@reconnecting}
              aria-label={@label}
              spellcheck="false"
              data-saved={@saved}
            >{Phoenix.HTML.Form.normalize_value("textarea", @form[:text].value)}</textarea>
          </div>
        </div>
      </div>
      <div class="flex flex-none items-center gap-2.5 px-7 py-3 text-text-quiet">
        <span role="status" class={@unsaved && "font-bold text-title"}>
          {if @unsaved, do: gettext("Unsaved changes"), else: gettext("No unsaved changes")}
        </span>
        <span id={"#{@id}-outline"} class="flex-1 text-center">{@outline_display}</span>
        {render_slot(@inner_block)}
      </div>
    </.form>
    <script :type={ColocatedHook} name=".TestPlanEditor">
      const escape = (text) => text.replace(/&/g, "&amp;").replace(/</g, "&lt;")

      // Returns the text as HTML, with one element for each line.
      const color = (text, saved, here) => {
        const old = new Set(saved.split("\n"))
        return text.split("\n").map((line, index) => {
          const names = ["joystick-markdown-line"]
          let out = escape(line)
          if (/^#{1,6} /.test(line)) {
            names.push("joystick-markdown-heading")
            out = out.replace(/^(#+)/, "<i>$1</i>")
          } else if (/^\s*- \*\*Expect:\*\*/.test(line)) {
            out = out.replace("**Expect:**", "<i>**</i><b>Expect:</b><i>**</i>").replace(/^(\s*)-/, "$1<i>-</i>")
          } else if (/^- /.test(line)) {
            out = out.replace(/^-/, "<i>-</i>")
          }
          out = out.replace(/`([^`]+)`/g, "<i>`</i><code>$1</code><i>`</i>")
          if (line.trim() && !old.has(line)) names.push("joystick-markdown-changed")
          if (index === here) names.push("joystick-markdown-here")
          return `<div class="${names.join(" ")}">${out || " "}</div>`
        }).join("")
      }

      // Enter carries a list on. Enter on an empty bullet ends it. `execCommand` is
      // the only way to change the text that keeps undo working.
      const continueList = (event) => {
        const field = event.currentTarget, at = field.selectionStart
        if (event.key !== "Enter" || event.shiftKey || event.isComposing || at !== field.selectionEnd) return
        const start = field.value.lastIndexOf("\n", at - 1) + 1
        const bullet = /^(\s*- )(.*)$/.exec(field.value.slice(start, at))
        if (!bullet) return
        event.preventDefault()
        if (bullet[2]) {
          document.execCommand("insertText", false, "\n" + bullet[1])
        } else {
          field.setSelectionRange(start, at)
          document.execCommand("delete")
        }
      }

      export default {
        mounted() {
          this.field = this.el.querySelector("textarea")
          for (const type of ["input", "keyup", "click", "focus", "blur"]) {
            this.field.addEventListener(type, () => this.paint())
          }
          this.field.addEventListener("keydown", continueList)
          this.beforeUnload = (event) => {
            if (this.field.value !== this.field.dataset.saved) event.preventDefault()
          }
          window.addEventListener("beforeunload", this.beforeUnload)
          this.paint()
        },
        updated() { this.paint() },
        destroyed() { window.removeEventListener("beforeunload", this.beforeUnload) },
        paint() {
          const {value, dataset, selectionStart} = this.field
          const focused = document.activeElement === this.field
          const here = focused ? value.slice(0, selectionStart).split("\n").length - 1 : -1
          this.el.querySelector(".joystick-markdown").innerHTML = color(value, dataset.saved, here)
        },
      }
    </script>
    """
  end
end
