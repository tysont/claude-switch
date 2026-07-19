# ABOUTME: CLI-level tests for don: usage, argument validation, profile
# ABOUTME: lifecycle round trips, and provider filtering flags.

load test_helper

setup() {
    setup_sandbox
    seed_claude
}

@test "no args prints usage and exits 1" {
    run don
    [ "$status" -eq 1 ]
    [[ "$output" == *"Usage: don"* ]]
}

@test "unknown command exits 1 with usage" {
    run don frobnicate
    [ "$status" -eq 1 ]
    [[ "$output" == *"Usage: don"* ]]
}

@test "save without profile name errors" {
    run don save
    [ "$status" -eq 1 ]
    [[ "$output" == *"Profile name required"* ]]
}

@test "use without profile name errors" {
    run don use
    [ "$status" -eq 1 ]
}

@test "use nonexistent profile errors and lists profiles" {
    run don use nope
    [ "$status" -eq 1 ]
    [[ "$output" == *"not found"* ]]
}

@test "delete nonexistent profile errors" {
    run don delete nope
    [ "$status" -eq 1 ]
}

@test "list with no profiles" {
    run don list
    [ "$status" -eq 0 ]
    [[ "$output" == *"No profiles saved yet"* ]]
}

@test "save, list, delete round trip" {
    run don save work
    [ "$status" -eq 0 ]
    [[ "$output" == *"claude: saved"* ]]
    [[ "$output" == *"Saved profile 'work'"* ]]

    run don list
    [ "$status" -eq 0 ]
    [[ "$output" == *"work"* ]]
    [[ "$output" == *"claude: test@example.com"* ]]

    run don delete work
    [ "$status" -eq 0 ]

    run don list
    [[ "$output" == *"No profiles saved yet"* ]]
}

@test "active marker shown for matching claude email" {
    don save work
    run don list
    [[ "$output" == *"work (active)"* ]]
}

@test "--only claude saves only claude data" {
    seed_codex
    run don save work --only claude
    [ "$status" -eq 0 ]
    [ -d "$DON_HOME/profiles/work/claude" ]
    [ ! -d "$DON_HOME/profiles/work/codex" ]
    [ ! -d "$DON_HOME/profiles/work/litellm" ]
}

@test "--skip codex omits codex" {
    seed_codex
    run don save work --skip codex
    [ "$status" -eq 0 ]
    [ -d "$DON_HOME/profiles/work/claude" ]
    [ ! -d "$DON_HOME/profiles/work/codex" ]
}

@test "unknown provider in --only errors" {
    run don save work --only bogus
    [ "$status" -eq 1 ]
    [[ "$output" == *"unknown provider"* ]]
}

@test "providers command lists all four" {
    run don providers
    [ "$status" -eq 0 ]
    for p in claude codex opencode litellm; do
        [[ "$output" == *"$p:"* ]]
    done
}

@test "profile.json manifest written with saved providers" {
    don save work
    run jq -r '.version' "$DON_HOME/profiles/work/profile.json"
    [ "$output" = "2" ]
    run jq -r '.providers | index("claude") != null' "$DON_HOME/profiles/work/profile.json"
    [ "$output" = "true" ]
}

@test "proxy without subcommand errors with usage" {
    run don proxy
    [ "$status" -eq 1 ]
    [[ "$output" == *"don proxy start|stop|status|logs"* ]]
}

@test "proxy status reports not running" {
    LITELLM_PORT=45999 run don proxy status
    [ "$status" -eq 0 ]
    [[ "$output" == *"not running"* ]]
}

@test "proxy stop when not running is graceful" {
    LITELLM_PORT=45999 run don proxy stop
    [ "$status" -eq 0 ]
    [[ "$output" == *"was not running"* ]]
}

@test "proxy env prints export lines with defaults" {
    run don proxy env
    [ "$status" -eq 0 ]
    [[ "$output" == *"export ANTHROPIC_BASE_URL=http://localhost:4000"* ]]
    [[ "$output" == *"export ANTHROPIC_AUTH_TOKEN=sk-litellm-local"* ]]
    [[ "$output" == *"export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1"* ]]
}

@test "proxy env reflects active profile port and key" {
    mkdir -p "$DON_HOME/active"
    printf 'LITELLM_PORT=4321\nLITELLM_MASTER_KEY=sk-custom\n' > "$DON_HOME/active/litellm.env"
    run don proxy env
    [[ "$output" == *"http://localhost:4321"* ]]
    [[ "$output" == *"ANTHROPIC_AUTH_TOKEN=sk-custom"* ]]
}

@test "login without valid target errors" {
    run don login
    [ "$status" -eq 1 ]
    [[ "$output" == *"don login chatgpt"* ]]
}

@test "usage lists proxy commands" {
    run don
    [[ "$output" == *"proxy start"* ]]
    [[ "$output" == *"claude [args]"* ]]
}

@test "use profile without profile.json errors" {
    mkdir -p "$DON_HOME/profiles/broken/claude"
    run don use broken
    [ "$status" -eq 1 ]
    [[ "$output" == *"profile.json"* ]]
}
