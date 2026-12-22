# Claude Code Agent Loop

A run needs an agent loop, and that loop needs access to Claude. On 2026-12-22 we chose to run the proof of concept on the developer's own signed-in Claude Code instead of calling the Messages API with an API key. The developer already pays for a Claude subscription, and at this stage we would rather get moving and work out distribution later.

## Consequences & Tradeoffs

Distribution is an open question that we are putting off on purpose. Anthropic's documented route for a product like this is an API key, and it does not let third-party apps offer Claude subscription login without approval. Its pages are unclear on whether an app may run a user's signed-in Claude Code on their subscription. This decision covers the proof of concept and demos on the developer's own machine. Before anyone else runs MonkeyPilot on a subscription, we ask Anthropic. If the answer is no, Claude Code also accepts an API key. The [research on Claude access](https://github.com/zorn/monkey_pilot/blob/main/docs/research/claude-access-and-agent-loop.md) quotes the wording.

We also give up some control. MonkeyPilot needs Claude Code installed, and Claude Code owns the agent loop, which Elixir would own with the Messages API. Other providers and local models are a later goal, and this makes them harder to add, so the code that talks to Claude Code stays behind one module.
