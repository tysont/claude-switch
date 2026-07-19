# ABOUTME: Tests for the Codex CLI provider adapter: auth.json round trips,
# ABOUTME: permissions, and not-logged-in skips.

load test_helper

setup() {
    setup_sandbox
    seed_claude
}

@test "save skips codex when auth file absent" {
    run don save work
    [ "$status" -eq 0 ]
    [[ "$output" == *"codex: skipped"* ]]
    [ ! -d "$DON_HOME/profiles/work/codex" ]
}

@test "save copies auth.json with 600" {
    seed_codex
    run don save work
    [[ "$output" == *"codex: saved"* ]]
    cmp -s "$CODEX_AUTH_FILE" "$DON_HOME/profiles/work/codex/auth.json"
    [ "$(stat -f '%Lp' "$DON_HOME/profiles/work/codex/auth.json")" = "600" ]
}

@test "restore recreates auth.json and parent dir with 600" {
    seed_codex
    don save work
    rm -rf "$(dirname "$CODEX_AUTH_FILE")"

    run don use work
    [ "$status" -eq 0 ]
    [[ "$output" == *"codex: restored"* ]]
    cmp -s "$CODEX_AUTH_FILE" "$DON_HOME/profiles/work/codex/auth.json"
    [ "$(stat -f '%Lp' "$CODEX_AUTH_FILE")" = "600" ]
}

@test "restore skips codex silently when profile has no codex data" {
    don save work
    run don use work
    [ "$status" -eq 0 ]
    [[ "$output" != *"codex: restored"* ]]
}

@test "describe reports API key auth" {
    seed_codex
    don save work
    run don list
    [[ "$output" == *"codex: API key"* ]]
}
