# ABOUTME: LiteLLM provider adapter: per-profile proxy environment (keys, port,
# ABOUTME: master key) and ChatGPT OAuth state, activated via ~/.don/active.

litellm_detect() {
    return 0
}

litellm_current() {
    if [[ -f "$DON_ACTIVE_DIR/litellm.env" ]]; then
        local profile
        profile=$(grep '^DON_ACTIVE_PROFILE=' "$DON_ACTIVE_DIR/litellm.env" | cut -d= -f2)
        echo "active env from profile '${profile:-unknown}'"
    else
        echo "no active env"
    fi
}

litellm_save() {
    local dir="$1/litellm"

    mkdir -p "$dir"
    if [[ -f "$DON_ACTIVE_DIR/litellm.env" ]]; then
        grep -v '^DON_ACTIVE_PROFILE=' "$DON_ACTIVE_DIR/litellm.env" > "$dir/env" || true
    elif [[ ! -f "$dir/env" ]]; then
        cat > "$dir/env" <<'EOF'
# Per-profile environment for the LiteLLM proxy (KEY=value lines).
# Stored with mode 600; prefer exporting keys in your shell if you don't
# want them at rest here.
#OPENAI_API_KEY=
#LITELLM_MASTER_KEY=sk-litellm-local
#LITELLM_PORT=4000
EOF
    fi
    chmod 600 "$dir/env"
    return 0
}

litellm_restore() {
    local profile_dir="$1"
    local dir="$profile_dir/litellm"
    local profile
    profile=$(basename "$profile_dir")

    if [[ ! -f "$dir/env" ]]; then
        return 2
    fi

    mkdir -p "$DON_ACTIVE_DIR"
    {
        echo "DON_ACTIVE_PROFILE=$profile"
        cat "$dir/env"
    } > "$DON_ACTIVE_DIR/litellm.env"
    chmod 600 "$DON_ACTIVE_DIR/litellm.env"
    return 0
}

litellm_describe() {
    local dir="$1/litellm"
    if [[ -f "$dir/env" ]]; then
        echo "litellm: env bundle"
    fi
}
