# Potential Resources

Libraries, tools, and articles that may help MonkeyPilot later. A listing here is a bookmark, not a decision to adopt. Investigated topics live in [`research/`](research/), and settled choices live in [`adr/`](adr/).

For each entry, say what it is, why it might matter to us, and when to look again. Include the date you checked it, because these facts go stale.

## Claude access

### Anthropic Erlang SDK

[Announcement](https://elixirstatus.com/p/4uvFr-anthropic-erlang-sdk-010---native-claude-api-integration-for-the-beam) · [GitHub](https://github.com/scalicon/anthropic-sdk-erlang) · [Hex](https://hex.pm/packages/anthropic_sdk_erlang) · [Docs](https://scalicon.github.io/anthropic-erlang/sdk/0.1.0/)

**What it is:** a community Erlang client for the Claude API from Scalicon, not an official Anthropic SDK. It is Apache-2.0 licensed, needs OTP 27 or later, and installs through Mix. Its docs list streaming, a tool runner, image input, prompt caching, and the browser use tool.

**Why it might matter:** it could replace a hand-written `Req` client if we move the agent loop to the Messages API. The proof of concept runs on Claude Code instead ([ADR 0002](adr/0002-claude-code-agent-loop.md)), so it has no use for this today.

**When to look again:** when we revisit distribution or API key access. Version 0.1.0 is the only release, so check then that it is still maintained, and test its browser use support, which we have not tried.

**Checked:** 2026-12-24
