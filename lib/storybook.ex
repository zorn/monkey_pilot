defmodule Storybook do
  @moduledoc false

  # Phoenix Storybook compiles the files under `storybook/` into `Storybook.*`
  # modules. They only present components, so this boundary claims them and turns
  # its checks off.
  use Boundary, check: [in: false, out: false]
end
