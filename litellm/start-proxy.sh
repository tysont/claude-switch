#!/bin/bash
# ABOUTME: Starts the LiteLLM proxy that fronts Anthropic and OpenAI models,
# ABOUTME: sourcing the active don profile's env and credentials. Run setup.sh once first.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV="$DIR/.venv"
DON="$DIR/../don"
DON_HOME="${DON_HOME:-$HOME/.don}"

# Per-profile proxy environment written by `don use` (litellm adapter).
# Variables already set in the environment win over the profile file.
if [[ -f "$DON_HOME/active/litellm.env" ]]; then
    while IFS='=' read -r key value; do
        [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
        if [[ -z "${!key:-}" ]]; then
            export "$key=$value"
        fi
    done < "$DON_HOME/active/litellm.env"
fi

PORT="${LITELLM_PORT:-4000}"
export LITELLM_MASTER_KEY="${LITELLM_MASTER_KEY:-sk-litellm-local}"

if [[ ! -x "$VENV/bin/litellm" ]]; then
    echo "Error: litellm not installed. Run $DIR/setup.sh first."
    exit 1
fi

# Anthropic auth: an explicit token/key wins; otherwise pull the Claude OAuth
# access token from the Keychain via don. Placeholder keeps the config loadable
# when neither is available (Claude models will then fail with 401).
if [[ -z "${ANTHROPIC_OAUTH_TOKEN:-}" ]]; then
    ANTHROPIC_OAUTH_TOKEN="$("$DON" token claude 2>/dev/null || true)"
fi
if [[ -z "$ANTHROPIC_OAUTH_TOKEN" ]]; then
    echo "Warning: no Claude credentials found; Anthropic models will fail"
    ANTHROPIC_OAUTH_TOKEN="unset-placeholder"
fi
export ANTHROPIC_OAUTH_TOKEN

if [[ -z "${OPENAI_API_KEY:-}" ]]; then
    echo "Warning: OPENAI_API_KEY not set; openai/* models will fail (chatgpt/* unaffected)"
fi

# ChatGPT subscription OAuth state lives with the active profile so switching
# profiles switches ChatGPT identity too.
if [[ -z "${CHATGPT_TOKEN_DIR:-}" ]] && [[ -n "${DON_ACTIVE_PROFILE:-}" ]]; then
    export CHATGPT_TOKEN_DIR="$DON_HOME/profiles/$DON_ACTIVE_PROFILE/litellm/chatgpt"
    mkdir -p "$CHATGPT_TOKEN_DIR"
fi

# A profile may carry its own config.yaml override.
CONFIG="$DIR/config.yaml"
if [[ -n "${DON_ACTIVE_PROFILE:-}" ]] && [[ -f "$DON_HOME/profiles/$DON_ACTIVE_PROFILE/litellm/config.yaml" ]]; then
    CONFIG="$DON_HOME/profiles/$DON_ACTIVE_PROFILE/litellm/config.yaml"
fi

# chatgpt/* models trigger a blocking OAuth device-code login at startup when
# no stored auth exists. Include them only once signed in, or when explicitly
# requested with CHATGPT_LOGIN=1 (the one-time sign-in run).
CHATGPT_AUTH_JSON="${CHATGPT_TOKEN_DIR:-$HOME/.config/litellm/chatgpt}/auth.json"
if [[ "${CHATGPT_LOGIN:-0}" != "1" ]] && ! jq -e '.access_token // empty' "$CHATGPT_AUTH_JSON" &> /dev/null; then
    FILTERED="$DIR/.config.effective.yaml"
    "$VENV/bin/python" - "$CONFIG" "$FILTERED" <<'EOF'
import sys, yaml
with open(sys.argv[1]) as f:
    cfg = yaml.safe_load(f)
cfg["model_list"] = [
    m for m in cfg.get("model_list", [])
    if not str(m.get("litellm_params", {}).get("model", "")).startswith("chatgpt/")
]
with open(sys.argv[2], "w") as f:
    yaml.safe_dump(cfg, f)
EOF
    echo "Note: chatgpt/* models disabled (not signed in). Run CHATGPT_LOGIN=1 $0 once to sign in."
    CONFIG="$FILTERED"
fi

exec "$VENV/bin/litellm" --config "$CONFIG" --port "$PORT"
