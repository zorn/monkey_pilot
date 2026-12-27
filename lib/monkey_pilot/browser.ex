defmodule MonkeyPilot.Browser do
  @moduledoc """
  The real browser that a persona uses to walk a target app.

      {:ok, browser} = Browser.open("http://localhost:4000", "12")
      {:ok, action} = Browser.navigate(browser, "/")
      {:ok, action} = Browser.click(browser, "e7")
      :ok = Browser.close(browser)

  `open/2` starts a browser with a fresh profile. It stays on the target app, and it
  closes when the process that opened it exits. The second argument is the test run
  that owns the screenshots, which `MonkeyPilot.Captures` keeps.

  Every action returns a `MonkeyPilot.Browser.Action`, in `:ok` or `:error`, with a
  fresh snapshot of the page. An action that uses an element names it by its ref in
  the latest snapshot. Each action has a time limit, so none of them waits forever.

  ## The browser behind it

  This module is also the behaviour of the browser itself.
  `MonkeyPilot.Browser.Chromium` drives the real one, and it is the only code that
  calls Playwright. Tests use `MonkeyPilot.FakeBrowser`, which `config/test.exs`
  sets as `:browser`. `docs/browser-tests.md` describes the suite that drives the
  real one.
  """

  use Boundary,
    top_level?: true,
    deps: [MonkeyPilot.Captures, MonkeyPilot.DataFolder, MonkeyPilot.ProcessConfig, Playwright],
    exports: [Action, Page]

  alias MonkeyPilot.Browser.Action
  alias MonkeyPilot.Browser.Address
  alias MonkeyPilot.Browser.Chromium
  alias MonkeyPilot.Browser.Session
  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.ProcessConfig

  @typedoc "An open browser."
  @opaque t() :: pid()

  @type result() :: {:ok, Action.t()} | {:error, Action.t()}

  @typedoc "How much of one download is done, such as 40 percent of Chromium."
  @type progress() :: %{item: String.t(), percent: 0..100}

  @type command() ::
          :read
          | :screenshot
          | :go_back
          | {:navigate, url :: String.t()}
          | {:click, ref :: String.t()}
          | {:fill, ref :: String.t(), text :: String.t()}
          | {:select_option, ref :: String.t(), option :: String.t()}
          | {:press_key, key :: String.t()}
          | {:wait, milliseconds :: non_neg_integer()}

  @typedoc "PNG images from before and after an action."
  @type screenshots() :: %{optional(:before) => binary(), optional(:after) => binary()}

  @doc "Whether the browser is installed."
  @callback installed?() :: boolean()

  @doc "Installs the browser, and reports each step to the function."
  @callback install((progress() -> term())) :: :ok | {:error, String.t()}

  @doc "Starts a browser for the target app at `url`, linked to the caller."
  @callback start(url :: String.t()) :: {:ok, term()} | {:error, String.t()}

  @doc "Performs one action. A ref is in the latest snapshot, and a URL is in the target app."
  @callback perform(browser :: term(), command()) :: {Action.t(), screenshots()}

  @doc "Stops the browser, and leaves none of its processes behind."
  @callback stop(browser :: term()) :: :ok

  @viewport %{width: 1280, height: 800}

  # The longest that `wait/2` waits.
  @longest_wait_ms 10_000

  @doc "The size of the page area in every browser, in CSS pixels."
  @spec viewport() :: %{width: pos_integer(), height: pos_integer()}
  def viewport, do: @viewport

  @doc "Says whether MonkeyPilot has its browser. If not, `install/1` downloads it."
  @spec installed?() :: boolean()
  def installed?, do: implementation().installed?()

  @doc """
  Downloads MonkeyPilot's browser, about 370 MB, unless it is there already. It calls
  `on_progress` in the calling process. The error is a sentence for the user.
  """
  @spec install((progress() -> term())) :: :ok | {:error, String.t()}
  def install(on_progress \\ fn _progress -> :ok end),
    do: implementation().install(on_progress)

  @doc """
  Opens a browser for the target app at `url`. The page is blank until the first
  `navigate/2`. Its screenshots become captures of the test run `owner`. The error is
  a sentence for the user.
  """
  @spec open(String.t(), MonkeyPilot.Captures.owner()) :: {:ok, t()} | {:error, String.t()}
  def open(url, owner) do
    if Address.web?(url) do
      Session.start(%{
        implementation: implementation(),
        url: url,
        owner: owner,
        opener: self(),
        data_folder: DataFolder.current()
      })
    else
      {:error, "#{url} is not a web address."}
    end
  end

  @doc """
  Closes the browser. An action in progress ends at once, as failed. It is fine when the
  browser is closed already.
  """
  @spec close(t()) :: :ok
  defdelegate close(browser), to: Session

  @doc "Reads the page."
  @spec read(t()) :: result()
  def read(browser), do: Session.perform(browser, :read)

  @doc "Takes a picture of the page for the persona, in the action's `:image`."
  @spec screenshot(t()) :: result()
  def screenshot(browser), do: Session.perform(browser, :screenshot)

  @doc "Opens a page of the target app, by its path or its full address."
  @spec navigate(t(), String.t()) :: result()
  def navigate(browser, address), do: Session.perform(browser, {:navigate, address})

  @doc "Goes back to the page before this one."
  @spec go_back(t()) :: result()
  def go_back(browser), do: Session.perform(browser, :go_back)

  @doc "Clicks an element."
  @spec click(t(), String.t()) :: result()
  def click(browser, ref), do: Session.perform(browser, {:click, ref})

  @doc "Replaces the text in a field."
  @spec fill(t(), String.t(), String.t()) :: result()
  def fill(browser, ref, text), do: Session.perform(browser, {:fill, ref, text})

  @doc "Chooses an option of a dropdown, by its label or its value."
  @spec select_option(t(), String.t(), String.t()) :: result()
  def select_option(browser, ref, option),
    do: Session.perform(browser, {:select_option, ref, option})

  @doc "Presses a key, such as `Enter` or `Control+A`, on the element that has the focus."
  @spec press_key(t(), String.t()) :: result()
  def press_key(browser, key), do: Session.perform(browser, {:press_key, key})

  @doc "Waits, for 10 seconds at most, and reads the page again."
  @spec wait(t(), number()) :: result()
  def wait(browser, seconds) do
    milliseconds = seconds |> max(0) |> min(@longest_wait_ms / 1000) |> Kernel.*(1000) |> round()
    Session.perform(browser, {:wait, milliseconds})
  end

  defp implementation, do: ProcessConfig.get(:browser, Chromium)
end
