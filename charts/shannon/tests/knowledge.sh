#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$CHARTS/shannon/files/ensure-knowledge.sh" "$CHARTS/shannon/files/open-webui.sh" "$work/"
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; method=GET
while [ $# -gt 0 ]; do
  case "$1" in http*) url="$1" ;; -X) shift; method="$1" ;; esac
  shift
done
case "$method $url" in
  "GET "*/health) ;;
  "GET "*/api/v1/knowledge/search*) jq -c '{items: .}' "$STATE" ;;
  "POST "*/api/v1/knowledge/create)
    name=$(jq -r .name)
    if [ -f "$RIVAL" ]; then
      jq --slurpfile rival "$RIVAL" '. + $rival[0]' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
      rm "$RIVAL"
    fi
    jq --arg n "$name" '. + [{id: "id-mine", name: $n}]' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
    echo '{"id":"id-mine"}' ;;
  "DELETE "*/api/v1/knowledge/*/delete)
    id=${url%/delete}; id=${id##*/}
    jq --arg id "$id" 'map(select(.id != $id))' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
    echo true ;;
  *) echo "unexpected $method $url" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui API_KEY=k STATE="$work/state.json" RIVAL="$work/rival.json"
echo '{"interval":"1h","bases":[{"name":"Handbook","sources":[{"name":"handbook","source":"confluence:HB"}]}]}' >"$work/bases.json"

echo '[]' >"$STATE"
sh "$work/ensure-knowledge.sh" create "$work/config.json" >/dev/null
[[ "$(jq -c '[.[].id]' "$STATE")" == '["id-mine"]' && "$(jq -r '.sources[0]["kb-id"]' "$work/config.json")" == id-mine ]] \
  && ok "a knowledge base nobody has made yet is created, and its sources sync into it" \
  || die "bases: $(cat "$STATE"), config: $(cat "$work/config.json")"

echo '[]' >"$STATE"
echo '[{"id":"id-first","name":"Handbook"}]' >"$RIVAL"
sh "$work/ensure-knowledge.sh" create "$work/config.json" >/dev/null || die "two pods starting at once left the sync unable to start"
[[ "$(jq -c '[.[].id]' "$STATE")" == '["id-first"]' && "$(jq -r '.sources[0]["kb-id"]' "$work/config.json")" == id-first ]] \
  && ok "two pods creating the same base at once end with one base, which both sync into" \
  || die "bases: $(cat "$STATE"), config: $(cat "$work/config.json")"
