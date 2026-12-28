#!/usr/bin/env bash
# usage: e2e/ask.sh "<question>" [tries]
# Asks the Shannon that e2e/qa-up.sh installed, as a person with a terminal, every tool server,
# web search and memory on, and prints the tool the model reached for first, one line per try.
# Nothing the model asks for is run. Needs k3d, kubectl, curl and jq.

source "$(dirname "${BASH_SOURCE[0]}")/qa-lib.sh"

question="${1:?usage: e2e/ask.sh \"<question>\" [tries]}"
tries="${2:-6}"

k3d kubeconfig get "$qa_cluster" >"$KUBECONFIG" 2>/dev/null || die "no QA install: run e2e/qa-up.sh first"
reach_shannon

terminal="$(api /api/v1/configs/machines | jq -r '[.[][]? | select(.enabled) | .id] | first // empty')"
servers="$(api /api/v1/configs/tool_servers | jq -c '[.TOOL_SERVER_CONNECTIONS[] | "server:mcp:" + .info.id]')"
jq -n --arg question "$question" --arg terminal "$terminal" --argjson servers "$servers" '{
  model: "shannon",
  stream: false,
  session_id: "live-qa",
  machine_id: $terminal,
  tool_ids: $servers,
  features: {web_search: true, memory: true},
  messages: [{role: "user", content: $question}]
}' >"$qa_work/request.json"

for _ in $(seq "$tries"); do
  api /api/chat/completions --data @"$qa_work/request.json" >"$qa_work/answer.json" \
    || { echo "(no answer: $(jq -r '.error.message // .detail // "unreadable"' "$qa_work/answer.json" 2>/dev/null | cut -c1-80))"; continue; }
  jq -r '
    [.choices[0].message.tool_calls[]?.function
      | if .name == "call_tool" then "call_tool " + (.arguments | fromjson | [.calls[].tool_name] | join(" "))
        elif .name == "search_tools" then "search_tools " + (.arguments | fromjson | .query // "" | tostring)
        else .name end]
    | if length == 0 then "(answered in words)" else join(", ") end' "$qa_work/answer.json"
done
