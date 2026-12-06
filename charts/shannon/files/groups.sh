#!/bin/sh
set -eu

mode="$1"
in="$2"
out="$3"
spec="$(dirname "$0")/groups.json"
. "$(dirname "$0")/open-webui.sh"

missing() { api /groups/ | jq -c --slurpfile want "$spec" '$want[0] - map(.name)'; }

tries=0
while [ "$(missing)" != "[]" ]; do
  if [ "$mode" = ensure ]; then
    missing | jq -r '.[]' | while read -r name; do
      jq -n --arg n "$name" '{name: $n, description: "Everyone signing in from \($n)"}' \
        | api /groups/create -X POST --data @- >/dev/null
      echo "created group $name"
    done
  else
    tries=$((tries + 1))
    [ "$tries" -le 60 ] || { echo "groups never appeared: $(missing)"; exit 1; }
    echo "waiting for groups $(missing)"
    sleep 5
  fi
done

ids=$(api /groups/ | jq -c --slurpfile want "$spec" '
  [.[] | select(.name as $n | $want[0] | index($n))] | group_by(.name)
  | map(if length > 1 then error("more than one group is named \(.[0].name)") else {(.[0].name): .[0].id} end)
  | add // {}')

jq --argjson ids "$ids" 'walk(
  if type == "string" and startswith("@@group:") then
    (ltrimstr("@@group:") | rtrimstr("@@")) as $n | $ids[$n] // error("no group is named \($n)")
  else . end)' "$in" >"$out"
