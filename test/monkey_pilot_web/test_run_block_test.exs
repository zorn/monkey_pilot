defmodule MonkeyPilotWeb.TestRunBlockTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias MonkeyPilot.TargetApps.TargetApp
  alias MonkeyPilotWeb.TestRunBlock

  # The other reasons are tested on the start screen. Every test shares the `PATH` that
  # MonkeyPilot finds Git with, so no screen test can take Git away.
  test "a computer without Git offers to check again after an install" do
    html =
      render_component(&TestRunBlock.block/1,
        block: :git_not_found,
        target_app: %TargetApp{name: "Flick"},
        run_in_progress: nil
      )

    assert html =~ "MonkeyPilot can&#39;t find Git"
    assert html =~ "Install Git, then check again."
    assert html =~ ~s(phx-click="check_again")
  end
end
