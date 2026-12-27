defmodule MonkeyPilot.TargetApps.SettingsSuggestion do
  @moduledoc """
  What came of asking the AI tool for a new target app's settings.

    * `:suggested` - `settings` holds what it suggested. In a draft, those are only the
      ones that filled an empty field
    * `:nothing_found` - the repo did not show any
    * `:stopped` - the user stopped it
    * `:time_limit`, `:usage_limit` - it reached the limit of a session
    * `:failed` - something broke

  `separate_data` says whether a reset with these settings leaves the data alone that
  the developer uses in development.
  """

  use Ecto.Schema

  alias MonkeyPilot.AiTool
  alias MonkeyPilot.TargetApps.LocalURL

  @type outcome() :: :suggested | :nothing_found | :stopped | AiTool.session_error()

  @type t() :: %__MODULE__{
          outcome: outcome(),
          settings: %{String.t() => String.t()},
          separate_data: boolean() | nil
        }

  @fields [:url, :shell, :start_command, :reset_command, :starting_state]

  @primary_key false
  embedded_schema do
    field :outcome, Ecto.Enum,
      values: [:suggested, :nothing_found, :stopped, :time_limit, :usage_limit, :failed]

    field :settings, :map, default: %{}
    field :separate_data, :boolean
  end

  @doc "The names of the settings that the AI tool can suggest, as a form has them."
  @spec fields() :: [String.t()]
  def fields, do: Enum.map(@fields, &Atom.to_string/1)

  @doc "Keeps what is usable in the AI tool's answer."
  @spec new({:ok, AiTool.settings()} | {:error, AiTool.session_error()}) :: t()
  def new({:error, reason}), do: %__MODULE__{outcome: reason}

  def new({:ok, answer}) do
    settings =
      for field <- @fields,
          text = usable(field, answer[field]),
          into: %{},
          do: {Atom.to_string(field), text}

    if settings == %{},
      do: %__MODULE__{outcome: :nothing_found},
      else: %__MODULE__{
        outcome: :suggested,
        settings: settings,
        separate_data: answer.separate_data
      }
  end

  defp usable(_field, nil), do: nil

  defp usable(:starting_state, text), do: visible(String.replace(text, ~r/\s+/, " "))

  defp usable(:url, text) do
    url = visible(text)
    if url && LocalURL.local?(url), do: url
  end

  defp usable(_field, text), do: visible(text)

  # The user has to see all of a command before it runs. A field shows only one line,
  # and no control or other hidden characters.
  defp visible(text) do
    text = String.trim(text)
    if text =~ ~r/\A[^\p{C}\p{Zl}\p{Zp}]+\z/u, do: text
  end
end
