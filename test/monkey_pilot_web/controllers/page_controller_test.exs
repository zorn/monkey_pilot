defmodule MonkeyPilotWeb.PageControllerTest do
  use MonkeyPilotWeb.ConnCase, async: true

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Peace of mind from prototype to production"
  end

  # The CSP allows inline scripts only by nonce. The root layout's inline theme
  # script must carry the same nonce as the header, or the browser blocks it.
  test "the inline theme script carries the CSP nonce", %{conn: conn} do
    conn = get(conn, ~p"/")
    [csp] = get_resp_header(conn, "content-security-policy")
    [_, nonce] = Regex.run(~r/script-src 'nonce-([^']+)'/, csp)

    document = LazyHTML.from_document(html_response(conn, 200))

    assert document |> LazyHTML.query(~s(script[nonce="#{nonce}"])) |> Enum.count() == 1
  end
end
