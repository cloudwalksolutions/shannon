#!/usr/bin/env bash
# usage: e2e/ask.sh "<question>" [tries]
# Asks the Shannon that e2e/qa-up.sh installed, in a chat of its own each try, as a person with a
# terminal, every tool server, web search and memory on. Shannon runs the whole answer, tools
# included, and each try prints the tools it called in order, `(refused)` after a call whose
# arguments were refused, then whether an answer came.
# Needs k3d, kubectl, curl and jq.

source "$(dirname "${BASH_SOURCE[0]}")/qa-lib.sh"

question="${1:?usage: e2e/ask.sh \"<question>\" [tries]}"
tries="${2:-6}"
patience=300

k3d kubeconfig get "$qa_cluster" >"$KUBECONFIG" 2>/dev/null || die "no QA install: run e2e/qa-up.sh first"
reach_shannon

terminal="$(api /api/v1/configs/machines | jq -r '[.[][]? | select(.enabled) | .id] | first // empty')"
servers="$(api /api/v1/configs/tool_servers | jq -c '[.TOOL_SERVER_CONNECTIONS[] | "server:mcp:" + .info.id]')"

start_chat() {
  jq -n --arg question "$question" '{chat: {title: "live-qa", models: ["shannon"],
    messages: [{id: "asked", role: "user", content: $question}],
    history: {currentId: "asked", messages: {asked: {id: "asked", parentId: null, childrenIds: [], role: "user", content: $question, models: ["shannon"]}}}}}' \
    | api /api/v1/chats/new -X POST --data @- | jq -r .id
}

ask_in() {
  jq -n --arg question "$question" --arg chat "$1" --arg terminal "$terminal" --argjson servers "$servers" '{
    model: "shannon",
    stream: true,
    chat_id: $chat,
    id: "answered",
    parent_id: "asked",
    session_id: "live-qa",
    machine_id: $terminal,
    tool_ids: $servers,
    features: {web_search: true, memory: true},
    messages: [{role: "user", content: $question}]
  }' | api /api/chat/completions --data @- >/dev/null
}

read_answer() {
  api "/api/v1/chats/$1" | jq -c '.chat.history.messages.answered // {}'
}

for _ in $(seq "$tries"); do
  chat="$(start_chat)"
  ask_in "$chat" || { echo "(Shannon refused the question)"; continue; }
  waited=0
  until answer="$(read_answer "$chat")" && jq -e '.done == true' <<<"$answer" >/dev/null; do
    [[ $waited -lt $patience ]] || { api "/api/v1/chats/$chat/runs/cancel" -X POST >/dev/null; break; }
    sleep 5
    waited=$((waited + 5))
  done
  jq -r --argjson done "$([[ $waited -lt $patience ]] && echo true || echo false)" '
    ([(.output // [])[] | select(.type == "function_call_output")
      | {key: .call_id, value: (.output | if type == "array" then (map(.text // "") | join(" ")) else tostring end)}] | from_entries) as $results
    | [(.output // [])[] | select(.type == "function_call")
      | (if .name == "call_tool" then "call_tool " + ((.arguments | fromjson? // {}) | [.calls[]?.tool_name] | join(" "))
         elif .name == "search_tools" then "search_tools " + ((.arguments | fromjson? // {}) | .query // "" | tostring)
         else .name end)
        + (if ($results[.call_id] // "" | test("^Error:|HTTP error 4")) then " (refused)" else "" end)]
    + [if $done | not then "(still going after 5 minutes)"
       elif ([(.output // [])[] | select(.type == "message") | .content[]?.text // ""] | join("") | test("\\S")) then "(answered)"
       else "(no answer)" end]
    | join(" > ")' <<<"$answer"
done
