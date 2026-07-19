# ABOUTME: Tests for the OpenCode provider adapter, including the
# ABOUTME: installed-but-never-logged-in case.

load test_helper

setup() {
    setup_sandbox
    seed_claude
}

@test "save skips opencode when installed but never logged in" {
    mkdir -p "$(dirname "$OPENCODE_AUTH_FILE")" # storage dir exists, no auth.json
    run don save work
    [ "$status" -eq 0 ]
    [[ "$output" == *"opencode: skipped"* ]]
}

@test "save and restore round trip with 600" {
    seed_opencode
    run don save work
    [[ "$output" == *"opencode: saved"* ]]

    rm "$OPENCODE_AUTH_FILE"
    run don use work
    [ "$status" -eq 0 ]
    [[ "$output" == *"opencode: restored"* ]]
    cmp -s "$OPENCODE_AUTH_FILE" "$FIXTURES/opencode-auth.json"
    [ "$(stat -f '%Lp' "$OPENCODE_AUTH_FILE")" = "600" ]
}

@test "describe lists connected providers" {
    seed_opencode
    don save work
    run don list
    [[ "$output" == *"opencode: anthropic, openai"* ]]
}
