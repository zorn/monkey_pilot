defmodule MonkeyPilotWeb.ContentSecurityPolicyTest do
  use MonkeyPilotWeb.ConnCase, async: true

  # Storybook is here because it must not need a looser policy than the app.
  for path <- ["/", "/storybook/elements/button"] do
    test "#{path} allows scripts only from the app itself, or with a fresh nonce", %{conn: conn} do
      policy = policy(conn, unquote(path))

      assert [_, nonce] = Regex.run(~r/; script-src 'nonce-([^' ]+)' 'self';/, policy)
      assert policy =~ "frame-ancestors 'none'"
      refute policy(conn, unquote(path)) =~ nonce
    end
  end

  defp policy(conn, path) do
    [policy] = conn |> get(path) |> get_resp_header("content-security-policy")
    policy
  end
end
