defmodule AgentWalk.MixProject do
  use Mix.Project

  # PROTOTYPE. Throwaway code for issue 18. Do not merge.
  def project do
    [app: :agent_walk, version: "0.0.1", elixir: "~> 1.20", deps: deps()]
  end

  def application, do: [extra_applications: [:logger, :inets]]

  defp deps do
    [
      {:playwright, "~> 1.66.0", hex: :playwright_ex},
      {:bandit, "~> 1.5"},
      {:jason, "~> 1.2"}
    ]
  end
end
