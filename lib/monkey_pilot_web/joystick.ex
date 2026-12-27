# credo:disable-for-this-file Credo.Check.Refactor.ModuleDependencies
# The front door names every component, so its list grows with the library.
defmodule MonkeyPilotWeb.Joystick do
  @moduledoc """
  The front door to Joystick, MonkeyPilot's component library.

  Every screen is built from these function components, which draw the look that
  the [visual language guide](https://github.com/zorn/monkey_pilot/blob/main/docs/visual-language/README.md)
  sets. This module delegates each one to its home module, so a template writes
  `<Joystick.button>` and needs no deeper path. `MonkeyPilotWeb` aliases it for
  every template.

  ## Tiers

    * **Elements** are the smallest parts, such as a button or a field. They know
      nothing about MonkeyPilot's domain.
    * **Composites** combine elements into a part that knows the domain, such as
      the sidebar.
    * **Layouts** arrange whatever they are given and hold no data of their own,
      such as the window.

  ## Adding a component

  Joystick holds only what the app renders, so a component arrives with the first
  screen that needs it. It is not done until it has a story under `storybook/`.
  An attribute that takes an already formatted value ends in `_display`.
  """

  alias MonkeyPilotWeb.Joystick.Composites
  alias MonkeyPilotWeb.Joystick.Elements
  alias MonkeyPilotWeb.Joystick.Layouts

  defdelegate button(assigns), to: Elements.Button
  defdelegate card(assigns), to: Elements.Card
  defdelegate counts(assigns), to: Elements.Counts
  defdelegate details(assigns), to: Elements.Details
  defdelegate dialog(assigns), to: Elements.Dialog
  defdelegate field(assigns), to: Elements.Field
  defdelegate flash(assigns), to: Elements.Flash
  defdelegate message(assigns), to: Elements.Message
  defdelegate note(assigns), to: Elements.Note
  defdelegate option(assigns), to: Elements.Option
  defdelegate output(assigns), to: Elements.Output
  defdelegate sidebar_entry(assigns), to: Elements.SidebarEntry
  defdelegate status(assigns), to: Elements.Status
  defdelegate bug(assigns), to: Composites.Bug
  defdelegate expected_results(assigns), to: Composites.ExpectedResults
  defdelegate folder_row(assigns), to: Composites.FolderRow
  defdelegate plan_column(assigns), to: Composites.PlanColumn
  defdelegate preparation_steps(assigns), to: Composites.PreparationSteps
  defdelegate sidebar(assigns), to: Composites.Sidebar
  defdelegate target_app_fields(assigns), to: Composites.TargetAppFields
  defdelegate test_plan_editor(assigns), to: Composites.TestPlanEditor
  defdelegate walk_progress(assigns), to: Composites.WalkProgress
  defdelegate window(assigns), to: Layouts.Window
end
