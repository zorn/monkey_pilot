# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# A router names every screen and controller.
defmodule MonkeyPilotWeb.Router do
  use MonkeyPilotWeb, :router

  import MonkeyPilotWeb.Storybook.Routes

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MonkeyPilotWeb.Layouts, :root}
    plug :protect_from_forgery

    # Our Content Security Policy, adapted from Flick's. Notes:
    #
    # - `img-src` allows `data:` URLs because Tailwind uses SVG data URLs for
    #   icons.
    # - `font-src` allows `data:` URLs because LiveDashboard's CSS embeds its
    #   font as one.
    # - `style-src` allows `'unsafe-inline'` for the inline styles that
    #   LiveDashboard and Phoenix Storybook set.
    #
    # `put_csp_nonce` below adds a per-request nonce to `script-src`, so
    # LiveDashboard's inline `<script>` runs without opening `script-src` to
    # `'unsafe-inline'`. The full policy stays a literal here,
    # because Sobelow's `Config.CSP` check reads it statically.
    #
    # https://developer.mozilla.org/en-US/docs/Web/HTTP/CSP
    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; img-src 'self' data:; font-src 'self' data:; style-src 'self' 'unsafe-inline'; script-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'"
    }

    plug :put_csp_nonce
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :captures do
    plug :put_secure_browser_headers, %{"content-security-policy" => "default-src 'none'"}
  end

  # Generates a per-request nonce, assigns it to the conn so LiveDashboard can
  # stamp it onto its inline `<script>`, and splices it into the `script-src`
  # directive of the CSP header set by `put_secure_browser_headers`.
  defp put_csp_nonce(conn, _opts) do
    nonce = 18 |> :crypto.strong_rand_bytes() |> Base.encode64()

    conn
    |> assign(:csp_nonce, nonce)
    |> update_resp_header("content-security-policy", "", fn csp ->
      String.replace(csp, "script-src ", "script-src 'nonce-#{nonce}' ")
    end)
  end

  scope "/", MonkeyPilotWeb do
    pipe_through :browser

    # Every screen goes in here, because the frame needs its data.
    live_session :default, on_mount: MonkeyPilotWeb.Frame do
      live "/", HomeLive
      live "/settings", SettingsLive
      live "/settings/ai-tool", AiToolLive
      live "/target-apps/new", AddTargetAppLive
      live "/target-apps/:id", TargetAppLive
      live "/target-apps/:target_app_id/test-plans/new", NewTestPlanLive
      live "/test-plans/:id", TestPlanLive
      live "/test-plans/:id/runs/new", StartTestRunLive
      live "/test-runs/:id", TestRunLive
    end
  end

  scope "/captures", MonkeyPilotWeb do
    pipe_through :captures

    get "/:owner/:name", CaptureController, :show
  end

  storybook_routes()

  # Other scopes may use custom stacks.
  # scope "/api", MonkeyPilotWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:monkey_pilot, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard",
        metrics: MonkeyPilotWeb.Telemetry,
        csp_nonce_assign_key: %{script: :csp_nonce}

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
