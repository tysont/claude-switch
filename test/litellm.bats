# ABOUTME: Tests for the LiteLLM provider adapter: env bundle round trips and
# ABOUTME: activation via ~/.don/active/litellm.env.

load test_helper

setup() {
    setup_sandbox
    seed_claude
}

@test "save creates template env with 600 when none active" {
    run don save work
    [[ "$output" == *"litellm: saved"* ]]
    [ -f "$DON_HOME/profiles/work/litellm/env" ]
    [ "$(stat -f '%Lp' "$DON_HOME/profiles/work/litellm/env")" = "600" ]
}

@test "restore writes active litellm.env with profile marker" {
    don save work
    printf 'OPENAI_API_KEY=sk-test\nLITELLM_PORT=4321\n' > "$DON_HOME/profiles/work/litellm/env"

    run don use work
    [ "$status" -eq 0 ]
    [[ "$output" == *"litellm: restored"* ]]
    grep -q '^DON_ACTIVE_PROFILE=work$' "$DON_HOME/active/litellm.env"
    grep -q '^OPENAI_API_KEY=sk-test$' "$DON_HOME/active/litellm.env"
    grep -q '^LITELLM_PORT=4321$' "$DON_HOME/active/litellm.env"
    [ "$(stat -f '%Lp' "$DON_HOME/active/litellm.env")" = "600" ]
}

@test "save round-trips active env back into profile without marker" {
    don save work
    printf 'OPENAI_API_KEY=sk-test\n' > "$DON_HOME/profiles/work/litellm/env"
    don use work

    run don save other
    [ "$status" -eq 0 ]
    grep -q '^OPENAI_API_KEY=sk-test$' "$DON_HOME/profiles/other/litellm/env"
    ! grep -q 'DON_ACTIVE_PROFILE' "$DON_HOME/profiles/other/litellm/env"
}

@test "switching profiles switches active env" {
    don save alpha
    printf 'LITELLM_PORT=1111\n' > "$DON_HOME/profiles/alpha/litellm/env"
    don save beta
    printf 'LITELLM_PORT=2222\n' > "$DON_HOME/profiles/beta/litellm/env"

    don use alpha
    grep -q '^LITELLM_PORT=1111$' "$DON_HOME/active/litellm.env"
    don use beta
    grep -q '^LITELLM_PORT=2222$' "$DON_HOME/active/litellm.env"
    grep -q '^DON_ACTIVE_PROFILE=beta$' "$DON_HOME/active/litellm.env"
}
