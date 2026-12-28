defmodule MonkeyPilot.CapturesTest do
  use MonkeyPilot.DataCase, async: true

  alias MonkeyPilot.Captures

  test "a saved capture has a path relative to the data folder, and can be read back",
       ~M{data_folder} do
    assert {:ok, "captures/12/001-before.png" = path} =
             Captures.save("12", "001-before.png", "an image")

    assert {:ok, "an image"} = Captures.read(path)
    assert File.read!(Path.join(data_folder.path, path)) == "an image"
  end

  test "a capture is never overwritten" do
    {:ok, path} = Captures.save("12", "001-before.png", "first")

    assert {:error, message} = Captures.save("12", "001-before.png", "second")
    assert message =~ "already"
    assert {:ok, "first"} = Captures.read(path)
  end

  test "an owner or a name that could leave the captures is refused" do
    for {owner, name} <- [
          {"..", "001.png"},
          {"../..", "001.png"},
          {"", "001.png"},
          {"a/b", "001.png"},
          {"12\n", "001.png"},
          {"12", "../001.png"},
          {"12", "/001.png"},
          {"12", ".png"},
          {"12", "001.html"},
          {"12", "001.png\0.html"}
        ] do
      assert {:error, _message} = Captures.save(owner, name, "x")
    end
  end

  test "only a capture can be read", ~M{data_folder, tmp_dir} do
    {:ok, _path} = Captures.save("12", "001.png", "x")
    captures = Path.join(data_folder.path, "captures")
    secret = Path.join(tmp_dir, "secret.png")
    File.write!(secret, "secret")
    File.ln_s!(secret, Path.join(captures, "12/link.png"))
    File.ln_s!(tmp_dir, Path.join(captures, "linked"))
    File.mkdir!(Path.join(captures, "12/folder.png"))

    for path <- [
          "monkey_pilot.db",
          "captures/../monkey_pilot.db",
          "captures/12/../../../secret.png",
          "captures/12/../12/001.png",
          "captures/12/link.png",
          "captures/linked/secret.png",
          "captures/12/folder.png",
          "captures/12/missing.png",
          "captures/12",
          "/captures/12/001.png",
          secret
        ] do
      assert Captures.read(path) == :error, "read #{path}"
    end
  end

  test "captures are deleted by owner" do
    {:ok, first} = Captures.save("12", "001.png", "1")
    {:ok, second} = Captures.save("12", "002.png", "2")
    {:ok, kept} = Captures.save("13", "001.png", "1")

    assert Captures.delete("12") == :ok
    assert Captures.delete("12") == :ok
    for path <- [first, second], do: assert(Captures.read(path) == :error)
    assert {:ok, "1"} = Captures.read(kept)
  end

  test "a link in place of an owner's folder is never followed", ~M{data_folder, tmp_dir} do
    elsewhere = Path.join(tmp_dir, "elsewhere")
    File.mkdir!(elsewhere)
    File.write!(Path.join(elsewhere, "001.png"), "x")
    File.mkdir!(Path.join(data_folder.path, "captures"))
    File.ln_s!(elsewhere, Path.join(data_folder.path, "captures/12"))

    assert {:error, message} = Captures.save("12", "002.png", "x")
    assert message =~ "link"
    assert Captures.read("captures/12/001.png") == :error
    assert Captures.delete("12") == :ok
    assert File.ls!(elsewhere) == ["001.png"]
  end

  test "a link in place of the captures folder is never followed", ~M{data_folder, tmp_dir} do
    elsewhere = Path.join(tmp_dir, "elsewhere")
    File.mkdir_p!(Path.join(elsewhere, "12"))
    File.write!(Path.join(elsewhere, "12/001.png"), "x")
    File.ln_s!(elsewhere, Path.join(data_folder.path, "captures"))

    assert {:error, message} = Captures.save("12", "002.png", "x")
    assert message =~ "link"
    assert Captures.read("captures/12/001.png") == :error
    assert {:error, _message} = Captures.delete("12")
    assert File.ls!(Path.join(elsewhere, "12")) == ["001.png"]
  end

  test "a bad owner deletes nothing", ~M{data_folder} do
    {:ok, kept} = Captures.save("12", "001.png", "x")

    for owner <- ["", ".", "..", "../captures"] do
      assert {:error, _message} = Captures.delete(owner)
    end

    assert {:ok, "x"} = Captures.read(kept)
    assert File.exists?(Path.join(data_folder.path, "monkey_pilot.db"))
  end
end
