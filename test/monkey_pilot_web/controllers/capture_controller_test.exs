defmodule MonkeyPilotWeb.CaptureControllerTest do
  use MonkeyPilotWeb.ConnCase, async: true

  alias MonkeyPilot.Captures

  @png <<137, 80, 78, 71, 13, 10, 26, 10>>

  setup do
    {:ok, path} = Captures.save("12", "001-before.png", @png)
    ~M{path}
  end

  test "a capture loads at its path", ~M{conn, path} do
    conn = get(conn, "/" <> path)

    assert response(conn, 200) == @png
    assert response_content_type(conn, :png)
    assert get_resp_header(conn, "x-content-type-options") == ["nosniff"]
  end

  # `%2f` and `%2e` reach the controller decoded, inside one part of the path.
  test "no URL reaches a file outside the captures", ~M{conn, data_folder, tmp_dir} do
    secret = Path.join(tmp_dir, "secret.png")
    File.write!(secret, "secret")
    File.write!(Path.join(data_folder.path, "secret.png"), "secret")
    File.write!(Path.join(data_folder.path, "captures/secret.png"), "secret")
    File.ln_s!(secret, Path.join(data_folder.path, "captures/12/link.png"))
    File.ln_s!(tmp_dir, Path.join(data_folder.path, "captures/linked"))
    encoded_secret = URI.encode_www_form(secret)

    for url <- [
          "/captures/12/missing.png",
          "/captures/13/001-before.png",
          "/captures/../secret.png",
          "/captures/../monkey_pilot.db",
          "/captures/%2e%2e/secret.png",
          "/captures/%2e%2e/monkey_pilot.db",
          "/captures/12/..%2f..%2fsecret.png",
          "/captures/12/..%2f..%2fmonkey_pilot.db",
          "/captures/12/..%2fsecret.png",
          "/captures/12/..%5c..%5csecret.png",
          "/captures/12/%252e%252e%252fsecret.png",
          "/captures/12%2f..%2f../secret.png",
          "/captures/./secret.png",
          "/captures/%2e/secret.png",
          "/captures/12/#{encoded_secret}",
          "/captures/#{encoded_secret}/001-before.png",
          "/captures/12/link.png",
          "/captures/linked/secret.png",
          "/captures/12/001-before.png%00.html",
          "/captures/12/001-before.png%0a",
          "/captures/12/.."
        ] do
      assert conn |> get(url) |> response(404) == "Not Found", "#{url} was served"
    end
  end
end
