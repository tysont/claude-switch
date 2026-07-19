#!/bin/bash
# ABOUTME: Creates a local Python venv and installs a pinned LiteLLM release
# ABOUTME: for the Claude Code multi-vendor proxy prototype.

set -e

# Pinned: 1.82.7 and 1.82.8 on PyPI contained credential-stealing malware.
# Only bump this after checking the release is clean.
LITELLM_VERSION="1.93.0"

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV="$DIR/.venv"

if [[ ! -d "$VENV" ]]; then
    python3 -m venv "$VENV"
fi

PIP_USER=0 "$VENV/bin/pip" install --quiet "litellm[proxy]==$LITELLM_VERSION"
echo "Installed litellm $LITELLM_VERSION into $VENV"
