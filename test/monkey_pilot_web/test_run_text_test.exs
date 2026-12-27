defmodule MonkeyPilotWeb.TestRunTextTest do
  use ExUnit.Case, async: true

  alias MonkeyPilotWeb.TestRunText

  test "a time is as short as today's date allows" do
    now = ~N[2026-12-24 17:30:00]

    for {time, words} <- [
          {~N[2026-12-24 00:05:00], "Today, 12:05 AM"},
          {~N[2026-12-23 23:59:00], "Dec 23, 11:59 PM"},
          {~N[2026-02-03 16:40:00], "Feb 3, 4:40 PM"},
          {~N[2025-12-24 09:00:00], "Dec 24, 2025, 9:00 AM"}
        ] do
      assert TestRunText.time(time, now) == words
    end
  end
end
