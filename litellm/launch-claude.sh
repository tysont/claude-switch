#!/bin/bash
# ABOUTME: Launches Claude Code pointed at the local LiteLLM proxy with
# ABOUTME: gateway model discovery on, so /model lists both vendors' models.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DON="$DIR/../don"

eval "$("$DON" proxy env)"
PORT="${ANTHROPIC_BASE_URL##*:}"

if ! curl -s -o /dev/null -m 2 "http://localhost:$PORT/health/liveliness"; then
    echo "Error: LiteLLM proxy not running on port $PORT. Start it with: don proxy start"
    exit 1
fi

exec claude "$@"
