# Phoenix Storybook is a dev and test dependency, so a release has no such module.
if Code.ensure_loaded?(PhoenixStorybook) do
  defmodule MonkeyPilotWeb.Storybook do
    @moduledoc """
    Shows each Joystick component on its own page, at `/storybook`.

    The stories are under `storybook/`, in the same tiers as
    `MonkeyPilotWeb.Joystick`.
    """

    use PhoenixStorybook,
      otp_app: :monkey_pilot,
      content_path: Path.expand("../../storybook", __DIR__),
      # The path in a URL, not on disk.
      css_path: "/assets/css/storybook.css",
      sandbox_class: "joystick",
      title: "Joystick"
  end
end
