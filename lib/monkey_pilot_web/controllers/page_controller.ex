defmodule MonkeyPilotWeb.PageController do
  use MonkeyPilotWeb, :controller

  @spec home(Plug.Conn.t(), params :: map()) :: Plug.Conn.t()
  def home(conn, _params) do
    render(conn, :home)
  end
end
