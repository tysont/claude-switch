#!/bin/bash
# ABOUTME: Launches Claude Code pointed at the local LiteLLM proxy with
# ABOUTME: gateway model discovery on, so /model lists both vendors' models.

set -e

DON_HOME="${DON_HOME:-$HOME/.don}"
if [[ -f "$DON_HOME/active/litellm.env" ]]; then
    while IFS='=' read -r key value; do
        [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
        if [[ -z "${!key:-}" ]]; then
            export "$key=$value"
        fi
    done < "$DON_HOME/active/litellm.env"
fi

PORT="${LITELLM_PORT:-4000}"

if ! curl -s -o /dev/null -m 2 "http://localhost:$PORT/health/liveliness"; then
    echo "Error: LiteLLM proxy not running on port $PORT. Start it with start-proxy.sh"
    exit 1
fi

export ANTHROPIC_BASE_URL="http://localhost:$PORT"
export ANTHROPIC_AUTH_TOKEN="${LITELLM_MASTER_KEY:-sk-litellm-local}"
export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1

exec claude "$@"
