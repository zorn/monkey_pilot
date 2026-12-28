defmodule MonkeyPilot.TestRuns.PlanOutlineTest do
  use ExUnit.Case, async: true

  alias MonkeyPilot.TestRuns.PlanOutline

  # The titles of the steps, and each expected result with the number of its step.
  defp outline(text) do
    %{steps: steps, expected_results: results} = PlanOutline.parse(text)
    assert_counted(steps)
    assert_counted(results)
    {Enum.map(steps, & &1.title), Enum.map(results, &{&1.step, &1.text})}
  end

  defp assert_counted(items) do
    assert Enum.map(items, & &1.number) == Enum.to_list(1..length(items)//1)
  end

  for line <- [
        "Expect: it is saved.",
        "Expected: it is saved.",
        "Expected result: it is saved.",
        "expect: it is saved.",
        "**Expect:** it is saved.",
        "**Expect**: it is saved.",
        "__Expect:__ it is saved.",
        "- Expect: it is saved.",
        "  * **Expected:** it is saved.  ",
        "2. Expect: it is saved."
      ] do
    test "#{inspect(line)} is an expected result" do
      assert outline("## 1. Save\n\n#{unquote(line)}") == {["Save"], [{1, "it is saved."}]}
    end
  end

  for line <- [
        "Expect it is saved.",
        "Expect:",
        "**Expect:**",
        "We expect: it is saved.",
        "Expectation: it is saved."
      ] do
    test "#{inspect(line)} is not an expected result" do
      assert outline("## 1. Save\n\n#{unquote(line)}") == {["Save"], []}
    end
  end

  for {heading, title} <- [
        {"## 1. Save a draft", "Save a draft"},
        {"## 1) Save a draft", "Save a draft"},
        {"### 7. Save a draft", "Save a draft"},
        {"## 1. Save a draft ##", "Save a draft"},
        {"## 1.   Save a draft  ", "Save a draft"},
        {"## 1. Save draft #2", "Save draft #2"}
      ] do
    test "#{inspect(heading)} is a step" do
      assert outline(unquote(heading)) == {[unquote(title)], []}
    end
  end

  test "a title, a heading without a number, and a number without a title are no steps" do
    assert outline("# 1. The title\n## Before you start\n## 2.\n##3. Close") == {[], []}
  end

  test "steps and expected results are counted from 1, whatever the user wrote" do
    text = """
    ## 3. First
    - Expect: one.
    - Expect: two.
    ## 3. Second
    - Expect: three.
    """

    assert outline(text) == {["First", "Second"], [{1, "one."}, {1, "two."}, {2, "three."}]}
  end

  test "a numbered list has the steps only when no heading does" do
    assert outline("1. Open it.\n2) Save it.\n   Expect: it is saved.") ==
             {["Open it.", "Save it."], [{2, "it is saved."}]}

    assert outline("## 1. Save\n1. Open it.\n2. Press Save.") == {["Save"], []}
  end

  test "an expected result goes on until a blank line or a new block" do
    text = """
    ## 1. Save
    - Expect: it is saved,
      and the list shows it.

      More about the list.
    - Expect: a message says so.
    - Close it.
    """

    assert outline(text) ==
             {["Save"], [{1, "it is saved, and the list shows it."}, {1, "a message says so."}]}
  end

  test "an example in a code block is neither a step nor an expected result" do
    for {open, close} <- [
          {"```", "```"},
          {"```markdown", "````"},
          {"~~~", "~~~"},
          {"  ```", "  ```"}
        ] do
      text = """
      ## 1. Save
      - Expect: it is saved,
      #{open}
      ## 2. Example
      - **Expect:** an example.
      ~~
      #{close}
      - Expect: a message says so.
      """

      assert outline(text) == {["Save"], [{1, "it is saved,"}, {1, "a message says so."}]}
    end
  end

  test "a code block ends only at a fence like its own, or at the end of the plan" do
    text = "1. Save\n````\n```\n~~~~\n```` elixir\n2. Example\n````\n2. Close\n```\n3. Example"
    assert outline(text) == {["Save", "Close"], []}
  end

  test "code within a line does not start a code block" do
    assert outline("1. Save\n```a``` is code\n2. Close") == {["Save", "Close"], []}
  end

  test "lines can end as on Windows" do
    assert outline("## 1. Save\r\n- Expect: it is saved,\r\n  and shown.\r\n## 2. Close\r\n") ==
             {["Save", "Close"], [{1, "it is saved, and shown."}]}
  end

  test "a plan may have expected results and no steps, or nothing at all" do
    assert outline("The home page opens.\n\nExpect: it has a title.") ==
             {[], [{nil, "it has a title."}]}

    assert outline("") == {[], []}
  end
end
