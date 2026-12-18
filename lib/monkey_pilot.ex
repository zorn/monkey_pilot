defmodule MonkeyPilot do
  @moduledoc """
  MonkeyPilot keeps the contexts that define your domain
  and business logic.

  Contexts are also responsible for managing your data, regardless
  if it comes from the database, an external API or others.

  This is also the root boundary. It holds shared infrastructure, such as
  `MonkeyPilot.Mailer`, that no other boundary may call. Each domain context
  is a top-level boundary of its own. See `docs/module-boundaries.md`.
  """

  use Boundary, deps: [], exports: []
end
