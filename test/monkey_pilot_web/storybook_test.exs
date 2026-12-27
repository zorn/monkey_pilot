defmodule MonkeyPilotWeb.StorybookTest do
  use MonkeyPilotWeb.ConnCase, async: true

  import PhoenixTest

  alias MonkeyPilotWeb.Joystick
  alias MonkeyPilotWeb.Storybook

  for %{path: path, name: name} <- Storybook.leaves() do
    test "the #{path} story renders", %{conn: conn} do
      conn
      |> visit("/storybook" <> unquote(path))
      |> assert_has("#psb-main h2", text: unquote(name))
      |> assert_has("#psb-main .joystick")
    end
  end

  test "every Joystick component has a story" do
    stories = Enum.map(Storybook.leaves(), &Path.basename(&1.path))
    components = for {name, 1} <- Joystick.__info__(:functions), do: Atom.to_string(name)

    assert components -- stories == []
  end
end
