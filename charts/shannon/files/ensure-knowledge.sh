#!/bin/sh
set -eu

mode="$1"
out="$2"
spec="$(dirname "$0")/bases.json"

. "$(dirname "$0")/open-webui.sh"
wait_for_open_webui

named() {
  api "/knowledge/search?query=$2" | jq -c --arg n "$1" '[.items[] | select(.name == $n) | .id]'
}

ids='{}'
count=$(jq '.bases | length' "$spec")
i=0
while [ "$i" -lt "$count" ]; do
  base=$(jq -c ".bases[$i]" "$spec")
  name=$(printf '%s' "$base" | jq -r .name)
  query=$(jq -rn --arg n "$name" '$n | @uri')
  found=$(named "$name" "$query")

  case $(printf '%s' "$found" | jq length) in
    0)
      [ "$mode" = create ] || { echo "no knowledge base is named '$name'"; exit 1; }
      made=$(jq -n --argjson b "$base" '{name: $b.name, description: ($b.description // ""), access_grants: []}' \
             | api /knowledge/create -X POST --data @- | jq -r .id)
      id=$(named "$name" "$query" | jq -r 'sort | first')
      if [ "$id" != "$made" ]; then
        api "/knowledge/$made/delete" -X DELETE >/dev/null
        echo "another pod created '$name' at the same moment: keeping $id"
      fi ;;
    1)
      id=$(printf '%s' "$found" | jq -r '.[0]') ;;
    *)
      echo "more than one knowledge base is named '$name': $found"; exit 1 ;;
  esac

  echo "$name -> $id"
  ids=$(printf '%s' "$ids" | jq -c --arg n "$name" --arg id "$id" '. + {($n): $id}')
  i=$((i + 1))
done

if [ "$mode" = create ]; then
  jq --argjson ids "$ids" \
    '{defaults: {interval: .interval}, sources: [.bases[] as $b | $b.sources[] | . + {"kb-id": $ids[$b.name]}]}' \
    "$spec" >"$out"
else
  jq --argjson ids "$ids" '[.bases[] | {id: $ids[.name], name, type: "collection"}]' "$spec" >"$out"
fi
