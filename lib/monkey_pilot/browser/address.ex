defmodule MonkeyPilot.Browser.Address do
  @moduledoc """
  Tells the target app's own pages from all others, by scheme, host, and port.
  """

  @doc "Checks that `url` is a full web address, which a target app needs."
  @spec web?(String.t()) :: boolean()
  def web?(url) do
    case URI.new(url) do
      {:ok, %URI{scheme: scheme, host: host}} ->
        scheme in ["http", "https"] and host not in [nil, ""]

      {:error, _part} ->
        false
    end
  end

  @doc "Turns an address or a path that the persona gives into a full address."
  @spec resolve(String.t(), String.t()) :: {:ok, String.t()} | :error
  def resolve(target_app, address) do
    with {:ok, uri} <- URI.new(address),
         url = target_app |> URI.merge(uri) |> URI.to_string(),
         true <- inside?(target_app, url) do
      {:ok, url}
    else
      _error -> :error
    end
  end

  @doc "Checks that `url` is a page of the target app."
  @spec inside?(String.t(), String.t()) :: boolean()
  def inside?(target_app, url) do
    # The end of the port has to match too, so that 4000 does not allow 40001.
    [url, origin] = Enum.map([url, origin(target_app)], &String.downcase/1)

    url == origin or String.starts_with?(url, for(mark <- ["/", "?", "#"], do: origin <> mark))
  end

  @doc "A pattern for every address outside the target app, which JavaScript can read too."
  @spec outside(String.t()) :: Regex.t()
  # The origin is escaped, so the pattern is as simple as it looks.
  # sobelow_skip ["DOS.Regex"]
  def outside(target_app),
    do: Regex.compile!("^(?!#{target_app |> origin() |> Regex.escape()}([/?#]|$))", "i")

  defp origin(target_app) do
    uri = URI.parse(target_app)
    port = if uri.port == URI.default_port(uri.scheme), do: "", else: ":#{uri.port}"
    "#{uri.scheme}://#{host(uri.host)}#{port}"
  end

  # An IPv6 address loses its brackets when it is parsed.
  defp host(host), do: if(host =~ ":", do: "[#{host}]", else: host)
end
