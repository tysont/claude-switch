# ABOUTME: Shared bats setup: sandboxes every don path (profiles, credentials,
# ABOUTME: keychain seam) under the test tmpdir so real credentials are never touched.

DON_REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURES="$DON_REPO_DIR/test/fixtures"

setup_sandbox() {
    export SANDBOX="$BATS_TEST_TMPDIR/sandbox"
    mkdir -p "$SANDBOX"

    export DON_HOME="$SANDBOX/.don"
    export DON_V1_PROFILES_DIR="$SANDBOX/.claude-profiles"
    export CLAUDE_CONFIG_FILE="$SANDBOX/.claude.json"
    export CODEX_AUTH_FILE="$SANDBOX/.codex/auth.json"
    export OPENCODE_AUTH_FILE="$SANDBOX/opencode/auth.json"
    export DON_KEYCHAIN_FILE="$SANDBOX/keychain"
}

don() {
    "$DON_REPO_DIR/don" "$@"
}

# Seed helpers: put fixture credentials into the sandboxed "live" locations.
seed_claude() {
    cp "$FIXTURES/claude.json" "$CLAUDE_CONFIG_FILE"
    cp "$FIXTURES/keychain-blob.json" "$DON_KEYCHAIN_FILE"
}

seed_codex() {
    mkdir -p "$(dirname "$CODEX_AUTH_FILE")"
    cp "$FIXTURES/codex-auth.json" "$CODEX_AUTH_FILE"
}

seed_opencode() {
    mkdir -p "$(dirname "$OPENCODE_AUTH_FILE")"
    cp "$FIXTURES/opencode-auth.json" "$OPENCODE_AUTH_FILE"
}
