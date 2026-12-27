defmodule MonkeyPilotWeb.TargetAppText do
  @moduledoc """
  The words for a target app's settings.
  """

  use Gettext, backend: MonkeyPilotWeb.Gettext

  @doc "Names a setting that `MonkeyPilot.TargetApps.missing_to_run/1` returns."
  @spec setting_name(:shell | :start_command | :reset_command) :: String.t()
  def setting_name(:shell), do: gettext("shell")
  def setting_name(:start_command), do: gettext("start command")
  def setting_name(:reset_command), do: gettext("reset command")
end
