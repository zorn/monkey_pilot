defmodule MonkeyPilotWeb.HomeLive do
  @moduledoc """
  The first screen, which says what MonkeyPilot does.
  """
  use MonkeyPilotWeb, :live_view

  alias Phoenix.LiveView.Rendered
  alias Phoenix.LiveView.Socket

  @impl Phoenix.LiveView
  @spec render(Socket.assigns()) :: Rendered.t()
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} target_apps={@target_apps}>
      <div class="flex max-w-[720px] flex-col gap-3">
        <h1>{gettext("Find the bugs before your users do")}</h1>
        <p class="text-[15.5px]">
          {gettext("MonkeyPilot walks your app before each release and reports what broke.")}
        </p>
      </div>
    </Layouts.app>
    """
  end
end
