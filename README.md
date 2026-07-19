# don

> **don** (verb): to put on — as in *don your work hat*.

`don` switches every AI credential on your
machine between named profiles — Claude Code, Codex CLI, OpenCode, and an
optional local LiteLLM proxy — so `don personal` and `don work` each restore a
complete, consistent identity across tools.

```bash
don save personal      # capture current logins as a profile
don use work           # switch everything to the work context
```

## Why

If you use AI dev tools across personal and work/side-project contexts,
switching means logging in and out of each tool separately — and inevitably
ending up half in one context, half in the other. `don` treats the whole
credential surface as one switchable unit.

## Installation

```bash
git clone https://github.com/tysont/don.git
ln -s "$(pwd)/don/don" /usr/local/bin/don
```

Requires `jq` (`brew install jq`). macOS only (Keychain integration). Tests
require `bats` (`brew install bats-core`).

## Usage

```bash
don save <profile>     # Save current credentials as a named profile
don use <profile>      # Switch all providers to a saved profile
don list               # List profiles and what each contains
don current            # Show current identity per provider
don providers          # Show which providers are detected
don delete <profile>   # Delete a profile
don token claude       # Print the live Claude OAuth access token
```

`save` and `use` accept `--only a,b` / `--skip c` to restrict which providers
participate.

## Providers

| Provider  | What it captures |
|-----------|-----------------|
| claude    | `~/.claude.json` + the Claude Code OAuth credential in the macOS Keychain |
| codex     | `~/.codex/auth.json` (API key or ChatGPT OAuth) |
| opencode  | `~/.local/share/opencode/auth.json` |
| litellm   | Per-profile proxy environment (`litellm/env`) and ChatGPT OAuth state |

Providers that aren't installed or aren't logged in are skipped with a note.
Each provider adapter is a small shell file in `providers/`; adding a provider
means implementing five functions (`_detect`, `_current`, `_save`, `_restore`,
`_describe`).

Note: `~/.claude.json` contains more than identity (project history,
settings), and is swapped wholesale — switching profiles switches that state
too.

## Migrating from claude-switch

Profiles in `~/.claude-profiles/` are migrated automatically the first time
`don` runs. Originals are left in place; delete them yourself once satisfied.

## Multi-vendor proxy (optional)

don runs a local [LiteLLM](https://docs.litellm.ai/) proxy that fronts
Anthropic and OpenAI models behind one Anthropic-compatible endpoint, so
Claude Code's `/model` (and OpenCode) can select models from either vendor —
including cross-vendor subagents (a Claude parent dispatching a GPT subagent
and vice versa, verified working).

```bash
don setup               # one-time install
don claude              # launch Claude Code via the proxy (auto-starts it)
```

`/model` inside that session lists both vendors' models ("From gateway").
Manage the proxy directly with `don proxy start|stop|status|logs`. The
`litellm/` directory holds the implementation and `config.yaml` (edit it to
change the model roster).

If you launch Claude Code your own way (tmux wrappers, scripts), route it
through the proxy by evaluating `don proxy env` in the launching context:

```bash
eval "$(don proxy env)"     # sets ANTHROPIC_BASE_URL, ANTHROPIC_AUTH_TOKEN,
claude                      # and gateway model discovery for this shell
```

Authentication, per model entry in `litellm/config.yaml`:

- **Anthropic** (`claude-*`): uses `ANTHROPIC_OAUTH_TOKEN`, which
  `start-proxy.sh` resolves from your active Claude Code login via
  `don token claude` (an Anthropic API key works too — export it as
  `ANTHROPIC_OAUTH_TOKEN`).
- **OpenAI platform** (`gpt-5.6`, `gpt-4o`): metered API key from
  `OPENAI_API_KEY`.
- **ChatGPT subscription** (`gpt-5.4`, `gpt-5.3-codex` via LiteLLM's
  `chatgpt` provider): OAuth device-code sign-in. Disabled until you run
  `don login chatgpt` once and complete the login; tokens are stored with the
  active profile so ChatGPT identity switches with `don use`.

Per-profile proxy settings live in the profile's `litellm/env` file
(mode 600; if you'd rather not keep keys at rest there, leave it empty and
export them in your shell instead). A profile may also carry its own
`litellm/config.yaml` override.

For OpenCode, merge `litellm/opencode.litellm.json` into
`~/.config/opencode/opencode.json` to add the proxy as a provider.

Tested with Claude Code gateway model discovery
(`CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1`) and LiteLLM 1.93.0. Both are
fast-moving surfaces; pin versions and re-verify after upgrades. Non-Claude
models inside Claude Code work but are noticeably weaker with its tooling
(its prompts are tuned for Claude), and prompt caching does not cross the
vendor boundary.

## Responsible use

`don` manages credentials that already live on your machine, and the proxy
authenticates with credentials you supply. Model providers differ in what
their consumer subscriptions and terms permit regarding third-party clients
and gateways; none of this is officially supported by Anthropic or OpenAI.
You are responsible for using these configurations in accordance with your
agreements with each provider.

## Testing

```bash
bats test/                      # sandboxed; never touches real credentials
./litellm/test-proxy.sh         # live proxy smoke test (needs OPENAI_API_KEY)
```

## License

MIT
