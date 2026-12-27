defmodule MonkeyPilotWeb.Storybook.Routes do
  @moduledoc """
  Adds Storybook's routes to the router, or none in a release, which does not
  ship Phoenix Storybook.
  """

  @doc """
  Serves Storybook at `/storybook`, through the app's own `:browser` pipeline and
  its strict Content-Security-Policy.

  That policy blocks a story that sets `container: :iframe`, so give a story that
  needs a certain size a styled `:div` container instead.
  """
  defmacro storybook_routes do
    if Code.ensure_loaded?(PhoenixStorybook.Router) do
      quote do
        import PhoenixStorybook.Router

        scope "/" do
          storybook_assets()
        end

        scope "/" do
          pipe_through :browser

          live_storybook("/storybook", backend_module: MonkeyPilotWeb.Storybook)
        end
      end
    end
  end
end
