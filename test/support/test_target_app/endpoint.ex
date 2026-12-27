defmodule MonkeyPilot.TestTargetApp.Endpoint do
  @moduledoc false
  use Phoenix.Endpoint, otp_app: :monkey_pilot

  @session [store: :cookie, key: "_test_target_app", signing_salt: "test target"]

  socket "/live", Phoenix.LiveView.Socket

  plug Plug.Static, at: "/phoenix", from: {:phoenix, "priv/static"}
  plug Plug.Static, at: "/live_view", from: {:phoenix_live_view, "priv/static"}
  plug Plug.Session, @session
  plug MonkeyPilot.TestTargetApp.Router
end
