# ABOUTME: Tests for the Claude Code provider adapter: save/restore fidelity,
# ABOUTME: permissions, error cases, and OAuth token extraction.

load test_helper

setup() {
    setup_sandbox
}

@test "save captures config, token, and email with 600 on token" {
    seed_claude
    run don save work
    [ "$status" -eq 0 ]
    cmp -s "$CLAUDE_CONFIG_FILE" "$DON_HOME/profiles/work/claude/claude.json"
    [ "$(cat "$DON_HOME/profiles/work/claude/email")" = "test@example.com" ]
    [ "$(stat -f '%Lp' "$DON_HOME/profiles/work/claude/token")" = "600" ]
}

@test "save skips claude when config missing" {
    printf 'blob\n' > "$DON_KEYCHAIN_FILE"
    run don save work
    [[ "$output" == *"claude: skipped (not logged in)"* ]]
}

@test "save skips claude when keychain empty" {
    cp "$FIXTURES/claude.json" "$CLAUDE_CONFIG_FILE"
    run don save work
    [[ "$output" == *"claude: skipped (not logged in)"* ]]
}

@test "restore rewrites config and keychain byte-identically" {
    seed_claude
    don save work
    local orig_config orig_blob
    orig_config=$(cat "$CLAUDE_CONFIG_FILE")
    orig_blob=$(cat "$DON_KEYCHAIN_FILE")

    printf '{"oauthAccount":{"emailAddress":"other@x.com"}}\n' > "$CLAUDE_CONFIG_FILE"
    printf 'other-blob\n' > "$DON_KEYCHAIN_FILE"

    run don use work
    [ "$status" -eq 0 ]
    [[ "$output" == *"claude: restored"* ]]
    [ "$(cat "$CLAUDE_CONFIG_FILE")" = "$orig_config" ]
    [ "$(cat "$DON_KEYCHAIN_FILE")" = "$orig_blob" ]
}

@test "current prints email" {
    seed_claude
    run don current
    [[ "$output" == *"claude: test@example.com"* ]]
}

@test "token claude extracts accessToken from JSON blob" {
    seed_claude
    run don token claude
    [ "$status" -eq 0 ]
    [ "$output" = "sk-ant-oat01-testtoken" ]
}

@test "token claude falls back to raw value for non-JSON blob" {
    cp "$FIXTURES/bare-token" "$DON_KEYCHAIN_FILE"
    run don token claude
    [ "$status" -eq 0 ]
    [ "$output" = "sk-ant-oat01-baretoken" ]
}

@test "token claude errors when keychain empty" {
    run don token claude
    [ "$status" -eq 1 ]
    [[ "$output" == *"no Claude credentials"* ]]
}
