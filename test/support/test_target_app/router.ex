defmodule MonkeyPilot.TestTargetApp.Router do
  @moduledoc false
  use Phoenix.Router, helpers: false
  import Phoenix.LiveView.Router

  alias MonkeyPilot.TestTargetApp.Page
  alias MonkeyPilot.TestTargetApp.Plain

  pipeline :browser do
    plug :fetch_session
    plug :put_root_layout, html: {MonkeyPilot.TestTargetApp.Layout, :root}
  end

  scope "/" do
    pipe_through :browser

    live_session :default do
      live "/", Page, :home
      live "/other", Page, :other
    end

    get "/plain", Plain, :plain
    get "/hanging", Plain, :hanging
    get "/redirect", Plain, :redirect_outside
    get "/framed", Plain, :framed
    get "/nested", Plain, :nested
    get "/storage", Plain, :storage
  end
end
