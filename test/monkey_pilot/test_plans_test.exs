defmodule MonkeyPilot.TestPlansTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.GitRepo
  alias MonkeyPilot.TargetApps
  alias MonkeyPilot.TestPlans

  setup ~M{tmp_dir} do
    {:ok, target_app} =
      TargetApps.create_target_app(%{
        name: "Flick",
        folder: GitRepo.create!(Path.join(tmp_dir, "flick")),
        url: "http://localhost:4010",
        expected_branch: "main"
      })

    {:ok, loaded: TestPlans.create_from_outline(target_app)}
  end

  test "a text is not saved over one that changed since", ~M{loaded} do
    assert {:ok, _test_plan} = TestPlans.update_text(loaded, "# Theirs")

    assert TestPlans.update_text(loaded, "# Mine") == :error
    assert TestPlans.get_test_plan(loaded.id).text == "# Theirs"
  end

  test "two windows can save the same text", ~M{loaded} do
    assert {:ok, _test_plan} = TestPlans.update_text(loaded, "# Same")
    assert {:ok, %{text: "# Same"}} = TestPlans.update_text(loaded, "# Same")
  end

  test "a text can't be saved in a test plan that is gone", ~M{loaded} do
    :ok = TestPlans.delete_test_plan(loaded)
    assert TestPlans.update_text(loaded, "# Mine") == :error
  end
end
