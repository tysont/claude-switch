# ABOUTME: Tests for automatic migration from the claude-switch v1 profile
# ABOUTME: layout (~/.claude-profiles) to the don v2 schema.

load test_helper

setup() {
    setup_sandbox
    seed_claude
    mkdir -p "$DON_V1_PROFILES_DIR"
    cp -R "$FIXTURES/old-profiles/alpha" "$DON_V1_PROFILES_DIR/alpha"
}

@test "any command triggers migration" {
    run don list
    [ "$status" -eq 0 ]
    [[ "$output" == *"Migrated 1 profile(s)"* ]]
    [[ "$output" == *"alpha"* ]]
}

@test "migrated files are byte-identical, token 600" {
    don list > /dev/null
    for f in claude.json token email; do
        cmp -s "$DON_V1_PROFILES_DIR/alpha/$f" "$DON_HOME/profiles/alpha/claude/$f"
    done
    [ "$(stat -f '%Lp' "$DON_HOME/profiles/alpha/claude/token")" = "600" ]
}

@test "old profiles dir left untouched" {
    don list > /dev/null
    [ -f "$DON_V1_PROFILES_DIR/alpha/claude.json" ]
    [ -f "$DON_V1_PROFILES_DIR/alpha/token" ]
    [ -f "$DON_V1_PROFILES_DIR/alpha/email" ]
}

@test "migration writes v2 manifest with claude provider" {
    don list > /dev/null
    run jq -r '.version' "$DON_HOME/profiles/alpha/profile.json"
    [ "$output" = "2" ]
    run jq -r '.providers[0]' "$DON_HOME/profiles/alpha/profile.json"
    [ "$output" = "claude" ]
}

@test "second run is idempotent and does not overwrite" {
    don list > /dev/null
    printf 'sentinel\n' > "$DON_HOME/profiles/alpha/claude/email"
    run don list
    [[ "$output" != *"Migrated"* ]]
    [ "$(cat "$DON_HOME/profiles/alpha/claude/email")" = "sentinel" ]
}

@test "migrated profile is usable" {
    don list > /dev/null
    run don use alpha
    [ "$status" -eq 0 ]
    [[ "$output" == *"claude: restored"* ]]
    [ "$(jq -r '.oauthAccount.emailAddress' "$CLAUDE_CONFIG_FILE")" = "alpha@example.com" ]
}
