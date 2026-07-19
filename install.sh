#!/bin/bash
# ABOUTME: Symlinks the don CLI into /usr/local/bin and checks dependencies.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-/usr/local/bin}/don"

if ! command -v jq &> /dev/null; then
    echo "Warning: jq is required (brew install jq)"
fi

ln -sf "$DIR/don" "$TARGET"
echo "Linked $TARGET -> $DIR/don"
