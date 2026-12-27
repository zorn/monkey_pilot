defmodule MonkeyPilot.TargetApps.LocalURL do
  @moduledoc """
  Decides which URLs a target app may have, so that a test run can never be
  pointed at production.

  The rule looks only at the text of the URL. A name such as `myapp.test` is
  refused even when it leads to this computer today, because it can lead somewhere
  else tomorrow. An unusual spelling, such as `127.1`, is refused too, because
  programs disagree about what it means.
  """

  @spec local?(String.t()) :: boolean()
  def local?(url) do
    case URI.new(url) do
      {:ok, %URI{scheme: scheme, userinfo: nil, host: host, port: port}}
      when scheme in ["http", "https"] and is_binary(host) and port in 1..65_535 ->
        host |> String.downcase() |> local_host?()

      _ ->
        false
    end
  end

  defp local_host?("localhost"), do: true

  defp local_host?(host) do
    case :inet.parse_strict_address(String.to_charlist(host)) do
      # Written back, an unusual spelling comes out different.
      {:ok, {127, _, _, _} = address} -> to_string(:inet.ntoa(address)) == host
      {:ok, address} -> address == {0, 0, 0, 0, 0, 0, 0, 1}
      # Browsers keep every name under `localhost` on this computer.
      {:error, :einval} -> host =~ ~r/\A[a-z0-9-]+(\.[a-z0-9-]+)*\.localhost\z/
    end
  end
end
