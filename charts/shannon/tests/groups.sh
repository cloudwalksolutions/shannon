#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$CHARTS/shannon/files/groups.sh" "$CHARTS/shannon/files/open-webui.sh" "$work/"
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; post=false
for arg in "$@"; do
  case "$arg" in http*) url="$arg" ;; POST) post=true ;; esac
done
case "$url" in
  */api/v1/groups/) cat "$STATE" ;;
  */api/v1/groups/create)
    name=$(jq -r .name)
    jq --arg n "$name" '. + [{id: "id-\($n)", name: $n}]' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
    echo '{}' ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui API_KEY=k STATE="$work/state.json"

echo '["host.example","acme.example"]' >"$work/groups.json"
echo '{"access_grants":[{"principal_id":"@@group:acme.example@@"},{"principal_id":"*"}]}' >"$work/in.json"

echo '[{"id":"id-host","name":"host.example"},{"id":"id-other","name":"admins"}]' >"$STATE"
sh "$work/groups.sh" ensure "$work/in.json" "$work/out.json" >/dev/null
[[ "$(jq -c '[.[].name]' "$STATE")" == '["host.example","admins","acme.example"]' ]] \
  && ok "ensure creates only the groups that are missing" || die "ensure created: $(cat "$STATE")"
[[ "$(jq -c '.access_grants' "$work/out.json")" == '[{"principal_id":"id-acme.example"},{"principal_id":"*"}]' ]] \
  && ok "each placeholder becomes its group's id, and everyone stays everyone" || die "got $(cat "$work/out.json")"

echo '[{"id":"a","name":"host.example"},{"id":"b","name":"acme.example"},{"id":"c","name":"acme.example"}]' >"$STATE"
sh "$work/groups.sh" resolve "$work/in.json" "$work/out.json" >/dev/null 2>&1 \
  && die "two groups with one name were accepted" || ok "two groups with one name are refused, not guessed between"

echo '{"principal_id":"@@group:globex.example@@"}' >"$work/stray.json"
echo '[{"id":"a","name":"host.example"},{"id":"b","name":"acme.example"}]' >"$STATE"
sh "$work/groups.sh" resolve "$work/stray.json" "$work/out.json" >/dev/null 2>&1 \
  && die "a grant naming an undeclared group was accepted" || ok "a grant naming an undeclared group is refused"
