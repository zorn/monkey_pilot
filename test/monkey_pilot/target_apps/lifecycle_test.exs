defmodule MonkeyPilot.TargetApps.LifecycleTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.StandInApp
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TargetApps.Preparation

  setup ~M{tmp_dir} do
    {:ok, stand_in: StandInApp.create!(Path.join(tmp_dir, "bananas"))}
  end

  defp target_app(stand_in, changes \\ %{}) do
    {:ok, target_app} = TargetApps.create_target_app(Map.merge(stand_in.attrs, changes))
    target_app
  end

  # Returns every report about the preparation, the last one first.
  defp reports(%Preparation{id: id} = preparation, earlier \\ []) do
    receive do
      {TargetApps, %Preparation{id: ^id, result: nil} = report} ->
        reports(preparation, [report | earlier])

      {TargetApps, %Preparation{id: ^id} = report} ->
        [report | earlier]
    after
      15_000 -> flunk("the preparation did not end")
    end
  end

  defp prepare(target_app) do
    {:ok, preparation} = TargetApps.prepare(target_app)
    preparation |> reports() |> hd()
  end

  test "resets and starts a target app, and reports each step", ~M{stand_in} do
    {:ok, preparation} = stand_in |> target_app() |> TargetApps.prepare()
    reports = preparation |> reports() |> Enum.reverse()

    assert Enum.map(reports, & &1.steps) == [
             [stop: :now, reset: :waiting, start: :waiting],
             [stop: :done, reset: :now, start: :waiting],
             [stop: :done, reset: :done, start: :now],
             [stop: :done, reset: :done, start: :done]
           ]

    assert List.last(reports).result == :ready
    assert StandInApp.read_page(stand_in.port) == {:ok, "fresh"}
  end
end
