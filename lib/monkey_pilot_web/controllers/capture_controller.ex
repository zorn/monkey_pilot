defmodule MonkeyPilotWeb.CaptureController do
  @moduledoc """
  Serves the captures of a test run, at `/` and the path that
  `MonkeyPilot.Captures` gave them.
  """

  use MonkeyPilotWeb, :controller

  alias MonkeyPilot.Captures

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"owner" => owner, "name" => name}) do
    case Captures.read("captures/#{owner}/#{name}") do
      {:ok, image} ->
        conn |> put_resp_content_type("image/png", nil) |> send_resp(200, image)

      :error ->
        conn |> put_resp_content_type("text/plain") |> send_resp(404, "Not Found")
    end
  end
end
