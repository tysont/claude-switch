# ABOUTME: Claude Code provider adapter: captures/restores ~/.claude.json and
# ABOUTME: the OAuth credential blob in the macOS Keychain.

claude_detect() {
    command -v claude &> /dev/null || [[ -f "$CLAUDE_CONFIG_FILE" ]]
}

claude_email() {
    if [[ -f "$CLAUDE_CONFIG_FILE" ]]; then
        jq -r '.oauthAccount.emailAddress // "not logged in"' "$CLAUDE_CONFIG_FILE" 2>/dev/null || echo "not logged in"
    else
        echo "not logged in"
    fi
}

claude_current() {
    claude_email
}

claude_save() {
    local dir="$1/claude"

    if [[ ! -f "$CLAUDE_CONFIG_FILE" ]]; then
        return 2
    fi
    local token
    token=$(keychain_read)
    if [[ -z "$token" ]]; then
        return 2
    fi

    mkdir -p "$dir"
    cp "$CLAUDE_CONFIG_FILE" "$dir/claude.json"
    printf '%s\n' "$token" > "$dir/token"
    chmod 600 "$dir/token"
    claude_email > "$dir/email"
    return 0
}

claude_restore() {
    local dir="$1/claude"

    if [[ ! -f "$dir/claude.json" ]] || [[ ! -f "$dir/token" ]]; then
        return 2
    fi

    cp "$dir/claude.json" "$CLAUDE_CONFIG_FILE"
    keychain_write "$(cat "$dir/token")"
    return 0
}

claude_describe() {
    local dir="$1/claude"
    if [[ -f "$dir/email" ]]; then
        echo "claude: $(cat "$dir/email")"
    fi
}

# Prints the live OAuth access token for use as an API bearer token (the
# Keychain blob is JSON; fall back to the raw value if it isn't).
claude_token() {
    local blob token
    blob=$(keychain_read)
    [[ -n "$blob" ]] || die "no Claude credentials found in Keychain"
    token=$(printf '%s' "$blob" | jq -r '.claudeAiOauth.accessToken // empty' 2>/dev/null || true)
    if [[ -n "$token" ]]; then
        printf '%s\n' "$token"
    else
        printf '%s\n' "$blob"
    fi
}
