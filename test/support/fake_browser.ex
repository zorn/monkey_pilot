defmodule MonkeyPilot.FakeBrowser do
  @moduledoc """
  A browser with two fixed pages, for tests that need no real one. `config/test.exs`
  makes it the browser of every test.

  The home page, `/`, has a link to `/todos/new`, where the form is. Clicking that link
  and `MonkeyPilot.Browser.navigate/2` change the page. Every other action works and
  changes nothing. Each screenshot is the same small image.

  `use_with/1` changes how it is installed or started, for the calling test.
  """

  @behaviour MonkeyPilot.Browser

  use Boundary, top_level?: true, deps: [MonkeyPilot.Browser, MonkeyPilot.ProcessConfig]

  alias MonkeyPilot.Browser.Action
  alias MonkeyPilot.Browser.Page
  alias MonkeyPilot.ProcessConfig

  @link_ref "e3"

  @home """
  - heading "To-dos" [level=1] [ref=e2]
  - link "New to-do" [ref=e3] [cursor=pointer]:
    - /url: /todos/new
  """

  @form """
  - heading "New to-do" [level=1] [ref=e2]
  - textbox "Title" [ref=e4]
  - combobox "Priority" [ref=e5]:
    - option "Low" [selected]
    - option "High"
  - button "Save" [ref=e6]
  """

  @missing """
  - heading "Not Found" [level=1] [ref=e2]
  """

  # One transparent pixel.
  @image Base.decode64!(
           "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
         )

  @doc "The image that every screenshot shows, as a PNG."
  @spec image() :: binary()
  def image, do: @image

  @doc """
  Changes the browser of the calling test.

    * `:installed?` - `true` by default
    * `:install` - a function that installs it, and gets the function for the progress
    * `:start` - a function that runs first, and can return an error
    * `:perform` - a function that runs before each action, and gets its command. It
      returns `:ok`, or an error as `{:error, reason, message}`. It can also return a map
      with fields of the `MonkeyPilot.Browser.Action`, such as its `:console_errors`
  """
  @spec use_with(keyword()) :: :ok
  def use_with(options), do: ProcessConfig.put(:fake_browser, options)

  defp option(name, default), do: Keyword.get(ProcessConfig.get(:fake_browser, []), name, default)

  @impl MonkeyPilot.Browser
  def installed?, do: option(:installed?, true)

  @impl MonkeyPilot.Browser
  def install(on_progress), do: option(:install, &quick_install/1).(on_progress)

  defp quick_install(on_progress) do
    for percent <- [0, 50, 100], do: on_progress.(%{item: "Chromium", percent: percent})
    :ok
  end

  @impl MonkeyPilot.Browser
  def start(url) do
    with :ok <- option(:start, fn -> :ok end).(),
         do: Agent.start_link(fn -> [URI.to_string(URI.merge(url, "/"))] end)
  end

  @impl MonkeyPilot.Browser
  def stop(browser), do: Agent.stop(browser)

  @impl MonkeyPilot.Browser
  def perform(browser, command) do
    performed = option(:perform, fn _command -> :ok end).(command)
    if not is_tuple(performed), do: :ok = go(browser, command)
    action = %{action(command) | page: page(hd(Agent.get(browser, & &1)))}

    case performed do
      :ok -> {action, images(command)}
      %{} = fields -> {struct!(action, fields), images(command)}
      {:error, reason, message} -> {Action.fail(action, reason, message), images(command)}
    end
  end

  defp images(command) when command in [:read, :screenshot], do: %{}
  defp images(_command), do: %{before: @image, after: @image}

  defp go(browser, {:navigate, url}), do: Agent.update(browser, &[url | &1])

  defp go(browser, {:click, @link_ref}),
    do: Agent.update(browser, &[&1 |> hd() |> URI.merge("/todos/new") |> URI.to_string() | &1])

  defp go(browser, :go_back) do
    Agent.update(browser, fn
      [_url, earlier | rest] -> [earlier | rest]
      [url] -> [url]
    end)
  end

  defp go(_browser, _command), do: :ok

  defp action(:screenshot), do: %Action{type: :screenshot, image: @image}
  defp action(type) when is_atom(type), do: %Action{type: type}
  defp action({:navigate, url}), do: %Action{type: :navigate, text: url}
  defp action({:press_key, key}), do: %Action{type: :press_key, text: key}
  defp action({:wait, _milliseconds}), do: %Action{type: :wait}

  defp action({:click, _ref}),
    do: %Action{type: :click, box: box(), pointer: %{x: 150, y: 116}}

  defp action({type, _ref, text}), do: %Action{type: type, text: text, box: box()}

  defp box, do: %{x: 100, y: 100, width: 100, height: 32}

  defp page(url) do
    case URI.parse(url).path do
      home when home in [nil, "", "/"] -> %Page{url: url, title: "To-dos", snapshot: @home}
      "/todos/new" -> %Page{url: url, title: "New to-do", snapshot: @form}
      _path -> %Page{url: url, title: "Not Found", snapshot: @missing}
    end
  end
end
