# ABOUTME: OpenCode provider adapter: captures/restores OpenCode's auth.json
# ABOUTME: (per-provider credentials for the multi-vendor OpenCode client).

opencode_detect() {
    command -v opencode &> /dev/null || [[ -f "$OPENCODE_AUTH_FILE" ]]
}

opencode_current() {
    if [[ -f "$OPENCODE_AUTH_FILE" ]]; then
        local providers
        providers=$(jq -r 'keys | join(", ")' "$OPENCODE_AUTH_FILE" 2>/dev/null || true)
        echo "logged in (${providers:-unknown})"
    else
        echo "not logged in"
    fi
}

opencode_save() {
    local dir="$1/opencode"

    if [[ ! -f "$OPENCODE_AUTH_FILE" ]]; then
        return 2
    fi

    mkdir -p "$dir"
    cp "$OPENCODE_AUTH_FILE" "$dir/auth.json"
    chmod 600 "$dir/auth.json"
    return 0
}

opencode_restore() {
    local dir="$1/opencode"

    if [[ ! -f "$dir/auth.json" ]]; then
        return 2
    fi

    mkdir -p "$(dirname "$OPENCODE_AUTH_FILE")"
    cp "$dir/auth.json" "$OPENCODE_AUTH_FILE"
    chmod 600 "$OPENCODE_AUTH_FILE"
    return 0
}

opencode_describe() {
    local dir="$1/opencode"
    if [[ -f "$dir/auth.json" ]]; then
        echo "opencode: $(jq -r 'keys | join(", ")' "$dir/auth.json" 2>/dev/null || echo "saved")"
    fi
}
