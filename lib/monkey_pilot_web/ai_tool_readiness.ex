defmodule MonkeyPilotWeb.AiToolReadiness do
  @moduledoc """
  What a screen needs to show whether the AI tool is ready.

  The check can take several seconds, so it runs beside the screen, which shows
  `:checking` until the answer is there.
  """

  use Gettext, backend: MonkeyPilotWeb.Gettext

  import Phoenix.LiveView, only: [assign_async: 4]

  alias MonkeyPilot.AiTool
  alias Phoenix.LiveView.AsyncResult
  alias Phoenix.LiveView.Socket

  # LiveView gives this struct no type of its own.
  @type check() :: %AsyncResult{}
  @type state() :: :checking | AiTool.readiness()

  @doc "Starts a check, and assigns it as `:readiness` for `state/1` to read."
  @spec check(Socket.t()) :: Socket.t()
  def check(socket) do
    assign_async(
      socket,
      :readiness,
      fn -> {:ok, %{readiness: AiTool.check_readiness()}} end,
      reset: true
    )
  end

  @spec state(check()) :: state()
  def state(%AsyncResult{ok?: true, result: readiness}), do: readiness
  def state(%AsyncResult{failed: nil}), do: :checking
  def state(%AsyncResult{}), do: :could_not_check

  @doc "Whether the user has something to do before the AI tool works."
  @spec needs_setup?(state()) :: boolean()
  def needs_setup?(state), do: state not in [:checking, :ready]

  @doc "Says in one sentence how the AI tool is doing."
  @spec summary(state()) :: String.t()
  def summary(:checking), do: gettext("Checking whether it is installed and signed in.")
  def summary(:ready), do: gettext("Installed on this computer and signed in.")
  def summary(:not_installed), do: gettext("Not installed on this computer.")
  def summary(:not_signed_in), do: gettext("Installed on this computer, but not signed in.")

  def summary(:could_not_check),
    do: gettext("Could not check whether it is installed and signed in.")
end
