defmodule MonkeyPilotWeb.PageController do
  use MonkeyPilotWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
