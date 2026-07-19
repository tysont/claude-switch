# ABOUTME: Shared helpers for don: path resolution, dependency checks, and
# ABOUTME: Keychain access with a file-backed seam for tests.

DON_HOME="${DON_HOME:-$HOME/.don}"
DON_PROFILES_DIR="$DON_HOME/profiles"
DON_ACTIVE_DIR="$DON_HOME/active"
DON_V1_PROFILES_DIR="${DON_V1_PROFILES_DIR:-$HOME/.claude-profiles}"

CLAUDE_CONFIG_FILE="${CLAUDE_CONFIG_FILE:-$HOME/.claude.json}"
CODEX_AUTH_FILE="${CODEX_AUTH_FILE:-$HOME/.codex/auth.json}"
OPENCODE_AUTH_FILE="${OPENCODE_AUTH_FILE:-$HOME/.local/share/opencode/auth.json}"

KEYCHAIN_SERVICE="Claude Code-credentials"
KEYCHAIN_ACCOUNT="$USER"

die() {
    echo "Error: $*" >&2
    exit 1
}

warn() {
    echo "Warning: $*" >&2
}

check_dependencies() {
    if ! command -v jq &> /dev/null; then
        die "jq is required but not installed (brew install jq)"
    fi
}

# Keychain access. When DON_KEYCHAIN_FILE is set (tests), a plain file stands
# in for the macOS Keychain so tests never touch real credentials.
keychain_read() {
    if [[ -n "${DON_KEYCHAIN_FILE:-}" ]]; then
        cat "$DON_KEYCHAIN_FILE" 2>/dev/null || true
    else
        security find-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w 2>/dev/null || true
    fi
}

keychain_write() {
    local value="$1"
    if [[ -n "${DON_KEYCHAIN_FILE:-}" ]]; then
        printf '%s\n' "$value" > "$DON_KEYCHAIN_FILE"
        chmod 600 "$DON_KEYCHAIN_FILE"
    else
        security delete-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" 2>/dev/null || true
        security add-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w "$value"
    fi
}
