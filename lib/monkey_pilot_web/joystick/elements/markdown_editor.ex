defmodule MonkeyPilotWeb.Joystick.Elements.MarkdownEditor do
  @moduledoc """
  A form with one large field for Markdown, and a bar below it with the buttons.

  The field colors headings, `**Expect:**`, and code. It marks each line that
  differs from the saved text, and Enter carries a list on. The bar counts the
  steps and the expected results, and says whether there are unsaved changes. The
  browser asks before it closes or reloads the page with unsaved changes.

  It fills the rest of a content column that does not scroll. See
  `MonkeyPilotWeb.Joystick.Layouts.Window`.

  The colors, the marks, and the counts come from a hook, so Storybook shows the
  text without them.
  """

  use Phoenix.Component
  use Gettext, backend: MonkeyPilotWeb.Gettext

  alias Phoenix.LiveView.ColocatedHook
  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :label, :string, required: true, doc: "Names the field for a screen reader"
  attr :value, :string, required: true
  attr :saved, :string, required: true, doc: "The last saved text"
  attr :rest, :global, doc: "The form's events, `phx-change` and `phx-submit`"

  slot :inner_block, required: true, doc: "The buttons"

  @spec markdown_editor(Socket.assigns()) :: Rendered.t()
  def markdown_editor(assigns) do
    ~H"""
    <form
      id={@id}
      phx-hook=".MarkdownEditor"
      autocomplete="off"
      class="flex min-h-0 flex-1 flex-col"
      {@rest}
    >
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
            <textarea
              id={"#{@id}-field"}
              name={@name}
              aria-label={@label}
              spellcheck="false"
              data-saved={@saved}
            >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
          </div>
        </div>
      </div>
      <div class="flex flex-none items-center gap-2.5 px-7 py-3 text-text-quiet">
        <span role="status" class={@value != @saved && "font-bold text-title"}>
          {if @value == @saved, do: gettext("No unsaved changes"), else: gettext("Unsaved changes")}
        </span>
        <span id={"#{@id}-count"} class="flex-1 text-center" phx-update="ignore"></span>
        {render_slot(@inner_block)}
      </div>
    </form>
    <script :type={ColocatedHook} name=".MarkdownEditor">
      const escape = (text) => text.replace(/&/g, "&amp;").replace(/</g, "&lt;")
      const some = (count, word) => `${count} ${word}${count === 1 ? "" : "s"}`

      // Returns the text as HTML with one element for each line, and the counts.
      const color = (text, saved, here) => {
        const old = new Set(saved.split("\n"))
        let numbered = false, steps = 0, expected = 0
        const html = text.split("\n").map((line, index) => {
          const names = ["joystick-markdown-line"]
          let out = escape(line)
          if (/^#{1,6} /.test(line)) {
            names.push("joystick-markdown-heading")
            // Steps count only in a numbered section, and in the headings below it.
            numbered = /^## \d+\./.test(line) || (numbered && !/^##? /.test(line))
            out = out.replace(/^(#+)/, "<i>$1</i>")
          } else if (/^\s+- \*\*Expect:\*\*/.test(line)) {
            if (numbered) expected++
            out = out.replace("**Expect:**", "<i>**</i><b>Expect:</b><i>**</i>").replace(/^(\s+)-/, "$1<i>-</i>")
          } else if (/^- /.test(line)) {
            if (numbered) steps++
            out = out.replace(/^-/, "<i>-</i>")
          }
          out = out.replace(/`([^`]+)`/g, "<i>`</i><code>$1</code><i>`</i>")
          if (line.trim() && !old.has(line)) names.push("joystick-markdown-changed")
          if (index === here) names.push("joystick-markdown-here")
          return `<div class="${names.join(" ")}">${out || " "}</div>`
        }).join("")
        return {html, count: `${some(steps, "step")}, ${some(expected, "expected result")}`}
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
          const {html, count} = color(value, dataset.saved, here)
          this.el.querySelector(".joystick-markdown").innerHTML = html
          this.el.querySelector(`#${this.el.id}-count`).textContent = count
        },
      }
    </script>
    """
  end
end
