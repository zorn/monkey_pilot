defmodule MonkeyPilot.Browser.Action do
  @moduledoc """
  One thing that was done in the browser, with the evidence of what happened.

    * `:page` - the page afterward. It is `nil` only when the page can't be read
    * `:box` - where the target element was, in CSS pixels of the viewport. It is
      `nil` for an action with no target
    * `:pointer` - where a click landed, in the same pixels. It is `nil` for a click
      inside a frame
    * `:text` - what was typed, chosen, or pressed, or the address that was opened
    * `:before` and `:after` - the paths of the screenshots, as
      `MonkeyPilot.Captures` returned them. Reading the page and taking a screenshot
      change nothing, so they save none
    * `:image` - the picture that `MonkeyPilot.Browser.screenshot/1` took, as a JPEG
    * `:console_errors`, `:page_errors`, and `:failed_requests` - what went wrong
      since the action before this one, without the harmless messages
    * `:dialogs` - the messages of the dialogs that the browser accepted
    * `:settled?` - whether the page stopped changing in time
    * `:error` - why the action failed, or `nil`
  """

  alias MonkeyPilot.Browser.Page

  @enforce_keys [:type]
  defstruct [
    :type,
    :page,
    :box,
    :pointer,
    :text,
    :before,
    :after,
    :image,
    :error,
    console_errors: [],
    page_errors: [],
    failed_requests: [],
    dialogs: [],
    settled?: true
  ]

  @type type() ::
          :read
          | :screenshot
          | :navigate
          | :go_back
          | :click
          | :fill
          | :select_option
          | :press_key
          | :wait

  @typedoc """
  Why an action failed, with a message that the persona can act on.

    * `:unknown_ref` - the latest page snapshot has no such element
    * `:outside_target_app` - it would have left the target app
    * `:failed` - the browser could not do it, or the page did not load
    * `:timeout` - the page stopped responding
    * `:capture_failed` - it happened, but a screenshot of it is missing
    * `:closed` - the browser is closed, or it stopped
  """
  @type error() :: %{
          reason:
            :unknown_ref | :outside_target_app | :failed | :timeout | :capture_failed | :closed,
          message: String.t()
        }

  @type t() :: %__MODULE__{
          type: type(),
          page: Page.t() | nil,
          box: %{x: number(), y: number(), width: number(), height: number()} | nil,
          pointer: %{x: number(), y: number()} | nil,
          text: String.t() | nil,
          before: MonkeyPilot.Captures.path() | nil,
          after: MonkeyPilot.Captures.path() | nil,
          image: binary() | nil,
          error: error() | nil,
          console_errors: [String.t()],
          page_errors: [String.t()],
          failed_requests: [String.t()],
          dialogs: [String.t()],
          settled?: boolean()
        }

  @doc "Marks the action as failed."
  @spec fail(t(), atom(), String.t()) :: t()
  def fail(%__MODULE__{} = action, reason, message),
    do: %{action | error: %{reason: reason, message: message}}
end
