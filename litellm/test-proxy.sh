#!/bin/bash
# ABOUTME: Smoke test for the LiteLLM proxy: model discovery, an Anthropic-format
# ABOUTME: chat call routed to OpenAI, a tool-use round trip, and streaming.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${LITELLM_TEST_PORT:-4100}"
KEY="${LITELLM_MASTER_KEY:-sk-litellm-local}"
BASE="http://localhost:$PORT"
AUTH=(-H "Authorization: Bearer $KEY" -H "content-type: application/json")
# The cheapest OpenAI model this key can reach; swap for gpt-5.6 when available.
TEST_MODEL="${LITELLM_TEST_MODEL:-gpt-4o}"

if [[ -z "$OPENAI_API_KEY" ]]; then
    echo "Error: OPENAI_API_KEY must be set to run the smoke test"
    exit 1
fi

fail() { echo "FAIL: $1"; exit 1; }

LITELLM_PORT="$PORT" "$DIR/start-proxy.sh" > "$DIR/.test-proxy.log" 2>&1 &
PROXY_PID=$!
trap 'kill "$PROXY_PID" 2>/dev/null || true' EXIT

echo "Waiting for proxy on port $PORT..."
for _ in $(seq 1 90); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -m 2 "$BASE/v1/models" "${AUTH[@]}" || true)
    [[ "$code" == "200" ]] && break
    sleep 2
done
[[ "$code" == "200" ]] || fail "proxy did not come up (see $DIR/.test-proxy.log)"

echo "1. Model discovery"
models=$(curl -s "$BASE/v1/models" "${AUTH[@]}" | jq -r '.data[].id')
echo "$models" | grep -q "gpt-5.6" || fail "gpt-5.6 missing from /v1/models"
echo "$models" | grep -q "claude-fable-5" || fail "claude-fable-5 missing from /v1/models"
echo "   OK: $(echo "$models" | tr '\n' ' ')"

echo "2. Anthropic-format chat routed to $TEST_MODEL"
text=$(curl -s "$BASE/v1/messages" "${AUTH[@]}" -d '{"model":"'"$TEST_MODEL"'","max_tokens":50,"messages":[{"role":"user","content":"Say READY and nothing else."}]}' | jq -r '.content[0].text')
[[ "$text" == *READY* ]] || fail "unexpected chat response: $text"
echo "   OK: $text"

echo "3. Tool-use round trip"
tool_call=$(curl -s "$BASE/v1/messages" "${AUTH[@]}" -d '{"model":"'"$TEST_MODEL"'","max_tokens":300,"tools":[{"name":"get_weather","description":"Get current weather for a city","input_schema":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}],"messages":[{"role":"user","content":"What is the weather in Seattle? Use the tool."}]}')
[[ $(echo "$tool_call" | jq -r '.stop_reason') == "tool_use" ]] || fail "no tool_use stop_reason: $tool_call"
tool_id=$(echo "$tool_call" | jq -r '.content[] | select(.type=="tool_use") | .id')
answer=$(curl -s "$BASE/v1/messages" "${AUTH[@]}" -d '{"model":"'"$TEST_MODEL"'","max_tokens":300,"tools":[{"name":"get_weather","description":"Get current weather for a city","input_schema":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}],"messages":[{"role":"user","content":"What is the weather in Seattle? Use the tool."},{"role":"assistant","content":[{"type":"tool_use","id":"'"$tool_id"'","name":"get_weather","input":{"city":"Seattle"}}]},{"role":"user","content":[{"type":"tool_result","tool_use_id":"'"$tool_id"'","content":"62F, light rain"}]}]}' | jq -r '.content[0].text')
[[ "$answer" == *62* ]] || fail "tool result not used in answer: $answer"
echo "   OK: $answer"

echo "4. Streaming"
first_event=$(curl -s -N -m 30 "$BASE/v1/messages" "${AUTH[@]}" -d '{"model":"'"$TEST_MODEL"'","max_tokens":50,"stream":true,"messages":[{"role":"user","content":"Count to 3."}]}' | head -1)
[[ "$first_event" == *message_start* ]] || fail "no message_start SSE event: $first_event"
echo "   OK: SSE stream in Anthropic event format"

echo "5. Anthropic route (OAuth token or API key, if credentials available)"
if "$DIR/../don" token claude > /dev/null 2>&1 || [[ -n "${ANTHROPIC_OAUTH_TOKEN:-}" ]]; then
    claude_resp=$(curl -s "$BASE/v1/messages" "${AUTH[@]}" -d '{"model":"claude-haiku-4-5-20251001","max_tokens":20,"messages":[{"role":"user","content":"Say READY and nothing else."}]}')
    claude_text=$(echo "$claude_resp" | jq -r '.content[0].text // empty')
    if [[ "$claude_text" == *READY* ]]; then
        echo "   OK: $claude_text"
    else
        echo "   WARN: Anthropic route did not answer (response: $(echo "$claude_resp" | jq -c '.error.message // .' | head -c 200))"
    fi
else
    echo "   skipped (no Claude credentials)"
fi

echo "All smoke tests passed."
