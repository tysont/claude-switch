# ABOUTME: Codex CLI provider adapter: captures/restores ~/.codex/auth.json,
# ABOUTME: which holds either an API key or ChatGPT OAuth tokens.

codex_detect() {
    command -v codex &> /dev/null || [[ -f "$CODEX_AUTH_FILE" ]]
}

codex_current() {
    if [[ -f "$CODEX_AUTH_FILE" ]]; then
        local email
        email=$(jq -r '.tokens.id_token // empty' "$CODEX_AUTH_FILE" 2>/dev/null | cut -d. -f2 | base64 -d 2>/dev/null | jq -r '.email // empty' 2>/dev/null || true)
        if [[ -n "$email" ]]; then
            echo "$email"
        elif jq -e '.OPENAI_API_KEY // empty' "$CODEX_AUTH_FILE" &> /dev/null; then
            echo "logged in (API key)"
        else
            echo "logged in"
        fi
    else
        echo "not logged in"
    fi
}

codex_save() {
    local dir="$1/codex"

    if [[ ! -f "$CODEX_AUTH_FILE" ]]; then
        return 2
    fi

    mkdir -p "$dir"
    cp "$CODEX_AUTH_FILE" "$dir/auth.json"
    chmod 600 "$dir/auth.json"
    return 0
}

codex_restore() {
    local dir="$1/codex"

    if [[ ! -f "$dir/auth.json" ]]; then
        return 2
    fi

    mkdir -p "$(dirname "$CODEX_AUTH_FILE")"
    cp "$dir/auth.json" "$CODEX_AUTH_FILE"
    chmod 600 "$CODEX_AUTH_FILE"
    return 0
}

codex_describe() {
    local dir="$1/codex"
    if [[ -f "$dir/auth.json" ]]; then
        if jq -e '.OPENAI_API_KEY // empty' "$dir/auth.json" &> /dev/null; then
            echo "codex: API key"
        else
            echo "codex: OAuth"
        fi
    fi
}
