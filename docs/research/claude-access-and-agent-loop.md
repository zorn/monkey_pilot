# Claude Access and the Agent Loop

Research for [issue 13](https://github.com/zorn/monkey_pilot/issues/13). Sources checked on 2026-12-22. This is a reading of public docs, not legal advice.

## Recommendation

**Do not build a "Log in with Claude" button that uses a person's subscription.** Anthropic's docs do not allow it without prior approval. For the spike, let the user supply their own Claude Console API key, and run the loop in Elixir with the Messages API through `Req`. Use Anthropic's `browser_toolset_20260801` tool, which needs no Node, Python, or Claude Code install.

The user can still "connect Claude," but the account is a Claude Console organization with API billing. Max, Ultra, and Team subscribers can claim monthly API credits, which softens the cost.

**Main risk: cost and setup friction.** A Pro subscriber pays separately for every run, and every new user must create a key. We have no real cost per run yet, so the spike should measure it.

**Fallback to clarify with Anthropic:** run the user's own unmodified, already signed-in Claude Code. One page describes conditions that appear to permit this, but other pages pull the other way. Get a written answer before shipping it.

## Which connections are allowed

| Connection | Allowed for a distributed app? | Setup | Who pays | Limits |
| --- | --- | --- | --- | --- |
| Subscription login inside MonkeyPilot | No, unless Anthropic approves it | Not available | Subscriber | Not available |
| User's Console API key | Yes, the documented route | Create a Console account and key, add credits, paste the key | User's Console organization | API rate and spend limits |
| User's signed-in Claude Code | Unclear; conditions apply | Install Claude Code, sign in there | User's plan, or their API account if signed in that way | Plan limits, shared with their other Claude use |
| Linked billing (beta) | Yes, through a hosted back end | Click a link button, approve | User's Console organization | MonkeyPilot's rate limits, plus the user's spend cap |

### Subscription login

The [Claude Code legal page](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use) says:

> Anthropic does not permit third-party developers to offer Claude.ai login into their own applications, or to route requests through Free, Pro, Max, or Ultra plan credentials on behalf of their users. Moreover, developers may not collect, store, or intermediate Claude.ai credentials or session tokens — sign-in to a Claude account must complete through Anthropic's own flow.

The [Agent SDK overview](https://code.claude.com/docs/en/agent-sdk/overview) adds an exception for approval:

> Unless previously approved, Anthropic does not allow third party developers to offer claude.ai login or rate limits for their products, including agents built on the Claude Agent SDK.

Asking the user to paste a `claude setup-token` value into MonkeyPilot would mean collecting a subscription token. My reading is that the first quote rules that out.

["Sign in with Claude"](https://platform.claude.com/docs/en/manage-claude/oauth-apps/sign-in-with-claude) is a real beta feature, but it only identifies the user: "Approving the sign-in doesn't let your app use Claude on the user's behalf or bill them."

### Claude Code already signed in on the machine

The same legal page has a section on products that preinstall or run Claude Code. It requires agreement to the [Commercial Terms](https://www.anthropic.com/legal/commercial-terms), an unmodified binary with every sign-in method left in place, and this:

> Each end user must authenticate with their own Anthropic API key, Claude subscription plan credentials, or 3P inference provider credential

It also says the login restriction does not "prevent an end user from signing in to the unmodified Claude Code binary with their own Claude subscription, including where a platform hosts Claude Code".

Three statements pull the other way:

- Developers building products, "including those using the Agent SDK, should use API key authentication" ([legal page](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use)).
- Plan limits "assume ordinary, individual usage of Claude Code and the Agent SDK" ([same page](https://code.claude.com/docs/en/legal-and-compliance#acceptable-use)).
- Anthropic "may at its discretion allow" some third-party tools to use subscription access, and may charge usage credits instead ([Help Center](https://support.claude.com/en/articles/13189465-log-in-to-your-claude-account)).

A separate [Help Center notice](https://support.claude.com/en/articles/15036540-use-the-claude-agent-sdk-with-your-claude-plan) says the Agent SDK, `claude -p`, and third-party app usage "still draw from your subscription limits". That describes metering, not permission.

**What stays unclear:** no source says whether a GUI app may drive `claude -p` in the background on the user's subscription. It could count as running unmodified Claude Code, or as routing requests on a user's behalf.

### Console API key

The [Help Center](https://support.claude.com/en/articles/13189465-log-in-to-your-claude-account) is direct: "If you're building a product, application, or tool for others, use API key authentication through Claude Console or a supported cloud provider."

- **Credits:** [Max includes $100 a month of API credits, Ultra $200, and Team up to $500 pooled](https://platform.claude.com/docs/en/about-claude/api-credits-for-subscribers). Free, Pro, and Enterprise include none. The user claims them by linking a Console organization. They cover the Claude API; I found no carve-out for a third-party app using the subscriber's own key.
- **Limits:** the Start tier has a [$500 monthly spend cap](https://platform.claude.com/docs/en/api/rate-limits#spend-limits). New organizations may start in an Evaluation tier with lower, unpublished limits.
- **Storage:** keep the key on the user's machine, in the operating system's keychain. The spike can read `ANTHROPIC_API_KEY`.

The [`ant` CLI sign-in](https://platform.claude.com/docs/en/manage-claude/authentication#sign-in-with-the-cli) replaces a key with a browser login to a Console organization. The docs describe it for a developer's own computer. I found nothing on third-party apps reusing that login.

### Linked billing

[Linked billing](https://platform.claude.com/docs/en/manage-claude/oauth-apps/linked-billing) is the closest approved match to "connect your Claude account." The user approves MonkeyPilot in a browser, and Anthropic bills their Console organization. It does not suit a local open source app today:

- It needs a [back end with its own identity provider](https://platform.claude.com/docs/en/manage-claude/oauth-apps/linked-billing/set-up-your-app#before-you-begin). I found no flow for a desktop-only client.
- Requests [run in MonkeyPilot's organization](https://platform.claude.com/docs/en/manage-claude/oauth-apps/linked-billing#whose-terms-and-limits-apply), under its rate limits and data retention.
- Subscription-only accounts [cannot link](https://platform.claude.com/docs/en/manage-claude/oauth-apps/linked-billing#eligible-customers), and the monthly plan credits [cannot pay](https://platform.claude.com/docs/en/manage-claude/oauth-apps/linked-billing#which-credits-can-pay).
- The [terms](https://www.anthropic.com/legal/linked-billing-terms) forbid using it to power Claude Code.

It is worth another look if MonkeyPilot gains a cloud version.

## Ways to run the loop

| | Messages API through `Req` | Claude Code CLI or Agent SDK | ReqLLM or LangChain |
| --- | --- | --- | --- |
| Browser tools | Built-in browser toolset; we write the executor | Our own tools over MCP | Our own custom tools |
| Images | Image blocks in tool results | Image blocks in MCP results | Supported |
| Progress | Server-sent events to PubSub | JSON lines to PubSub | Library streams |
| Stopping | Stop the run process and cancel the request | Interrupt the turn, then end the process | ReqLLM has a cancel function |
| Ship in Tauri | Nothing extra for the agent | Claude Code binary, or require an install | Elixir dependency only |
| Other providers | Needs an adapter we write | Mostly tied to Claude | Best |

All three also need a browser, which is covered by the browser-driving research.

### Messages API through `Req`

Anthropic has no Elixir SDK, so this is plain HTTP. The [browser use tool](https://platform.claude.com/docs/en/agents-and-tools/tool-use/browser-use-tool) is generally available and gives Claude 27 actions, such as `navigate`, `read_page`, `left_click`, and `screenshot`. Our code runs each action and returns text or an image. The definition adds about 6,600 input tokens per request, so [prompt caching](https://platform.claude.com/docs/en/build-with-claude/prompt-caching) matters.

A supervised process per run fits this well (inference). It broadcasts each action and screenshot to the LiveView, checks for a stop between actions, and enforces turn and token limits. We own retries, history size, and error handling. I did not verify how Anthropic bills a response canceled partway.

### Claude Code CLI or Agent SDK

The official SDKs are Python and TypeScript, and both [spawn a `claude` process](https://code.claude.com/docs/en/agent-sdk/hosting). From Elixir we would call the CLI directly. It offers [streaming JSON](https://code.claude.com/docs/en/headless), [`--max-turns` and `--max-budget-usd`](https://code.claude.com/docs/en/cli-reference), and [image results from custom tools](https://code.claude.com/docs/en/agent-sdk/custom-tools#return-images-and-resources). `--tools ""` turns off its built-in file and shell tools, and `--strict-mcp-config` ignores the user's own MCP servers.

The costs are weight and control. The macOS ARM binary package is about 340 MB unpacked ([npm metadata](https://registry.npmjs.org/@anthropic-ai/claude-agent-sdk-darwin-arm64/latest)), and the docs suggest [1 GiB of RAM per agent](https://code.claude.com/docs/en/agent-sdk/hosting#resources). Without `--bare`, a run also [executes hooks from the target app's repo](https://code.claude.com/docs/en/headless#start-faster-with-bare-mode), but `--bare` does not use the subscription login.

### Elixir libraries

- **[ReqLLM](https://hex.pm/packages/req_llm)** 1.33.0 (2026-12-17) is active and supports many providers, including Ollama. Its source has no reference to the browser toolset. **Avoid its `with_claude_subscription` option.** Its [Anthropic guide](https://github.com/agentjido/req_llm/blob/main/guides/anthropic.md) describes reporting a Claude Code version in the user agent and billing header. Anthropic [prohibits](https://support.claude.com/en/articles/13189465-log-in-to-your-claude-account) apps that "misrepresent their identity to Anthropic's servers".
- **[LangChain](https://hex.pm/packages/langchain)** 0.17.0 (2026-12-10) is active, with tool calling, streaming, images, and local models.
- **[claude_agent_sdk](https://hex.pm/packages/claude_agent_sdk)** 0.21.3 (2026-12-18), **[claude_wrapper](https://hex.pm/packages/claude_wrapper)** 0.24.0 (2026-12-13), and **[claude_code](https://hex.pm/packages/claude_code)** 0.36.5 (2026-05-28) wrap the CLI. All are community projects.

I read their docs and package data but ran none of them.

## Keeping other providers possible

The browser toolset, its result format, and Claude's thinking blocks are specific to Anthropic. To limit the lock-in:

- Give MonkeyPilot its own small set of browser actions, and translate the toolset into them at the edge.
- Store runs in our own event format. Keep the raw provider messages only for continuing the loop.
- Put "take the next turn" behind one module, with Claude as its first implementation.

Choosing Claude Code as the loop would make this harder, because it owns the conversation and the loop.

## What the spike should measure

- Tokens, dollars, and minutes for one Flick test plan, on at least two models.
- How often Claude needs a screenshot rather than the page's text structure.
- How quickly a run stops.

Two safety points affect the design. Anthropic [recommends](https://platform.claude.com/docs/en/agents-and-tools/tool-use/browser-use-tool#security-considerations) a fresh browser profile and an allowlist of hosts, with loopback addresses blocked unless the task needs them; a local target app does. It also says to tell users the risks and get consent before enabling browser use.

## Not verified

- Whether Anthropic accepts an app driving a signed-in Claude Code on a subscription. Ask [Anthropic sales](https://www.anthropic.com/contact-sales), which the legal page names for this question.
- Whether an app may reuse an `ant` sign-in.
- The real cost of a run, and the Evaluation tier's limits.
- Any of this in running code. No API calls were made.
