defmodule MonkeyPilot.Browser.Page do
  @moduledoc """
  The page that the browser shows, as text.

  The snapshot lists the elements that a screen reader would find. An element that
  can be used has a ref, such as `button "Save" [ref=e12]`. A ref counts only until
  the next snapshot.
  """

  @enforce_keys [:url, :title, :snapshot]
  defstruct @enforce_keys

  @type t() :: %__MODULE__{url: String.t(), title: String.t(), snapshot: String.t()}
end
