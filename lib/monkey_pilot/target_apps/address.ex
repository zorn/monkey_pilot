defmodule MonkeyPilot.TargetApps.Address do
  @moduledoc """
  Asks whether something answers at a target app's URL.

  The URL is one that `MonkeyPilot.TargetApps.LocalURL` accepts, so it leads to
  this computer.
  """

  @connect_ms 500
  @pause_ms 200

  @doc "Whether any program uses the port of `url`, even one that is not a web app."
  @spec in_use?(String.t()) :: boolean()
  def in_use?(url) do
    %URI{host: host, port: port} = URI.parse(url)
    Enum.any?(addresses(host), &connects?(&1, port))
  end

  # A browser may pick either address for `localhost`.
  defp addresses(host) do
    case :inet.parse_address(String.to_charlist(host)) do
      {:ok, address} -> [address]
      {:error, :einval} -> [{127, 0, 0, 1}, {0, 0, 0, 0, 0, 0, 0, 1}]
    end
  end

  defp connects?(address, port) do
    case :gen_tcp.connect(address, port, [], @connect_ms) do
      {:ok, socket} -> :gen_tcp.close(socket) == :ok
      {:error, _reason} -> false
    end
  end

  @doc """
  Waits until a web app answers at `url`, with any status, however long it takes.

  A connection is not enough. A container can accept one before the app in it runs.
  """
  @spec await_answer(String.t()) :: :ok
  def await_answer(url) do
    if in_use?(url) and answers?(url) do
      :ok
    else
      Process.sleep(@pause_ms)
      await_answer(url)
    end
  end

  defp answers?(url) do
    uri = URI.parse(url)

    # Not every system finds names such as `flick.localhost`, but all find this one.
    {uri, headers} =
      if String.ends_with?(uri.host, ".localhost"),
        do: {%{uri | host: "localhost"}, [host: "#{uri.host}:#{uri.port}"]},
        else: {uri, []}

    result =
      Req.head(uri,
        # An open connection would keep the app from stopping quickly.
        headers: [connection: "close"] ++ headers,
        # The first request to an app in development can wait for it to compile.
        receive_timeout: 30_000,
        retry: false,
        redirect: false,
        connect_options: [transport_opts: connect_options(uri.scheme)]
      )

    match?({:ok, _response}, result)
  end

  # An app in development signs its own certificate.
  defp connect_options("https"), do: [inet6: true, verify: :verify_none]
  defp connect_options("http"), do: [inet6: true]
end
