#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$CHARTS/shannon-terminal/files/machine.sh" "$work/"
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; post=false; data=""
while [ $# -gt 0 ]; do
  case "$1" in
    http*) url="$1" ;;
    -X) shift; [ "$1" = POST ] && post=true ;;
    --data) shift; data="$1" ;;
  esac
  shift
done
body() { case "$data" in @-) cat ;; @*) cat "${data#@}" ;; *) printf '%s' "$data" ;; esac; }
case "$url" in
  */health) echo ok ;;
  */api/v1/users/?query=*) jq -c '{users: .users}' "$STATE" ;;
  */api/v1/auths/add)
    new=$(body | jq -c '. + {id: ("id-" + .email)}')
    jq --argjson u "$new" '.users += [$u]' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
    printf '%s' "$new" ;;
  */api/v1/configs/machines/verify) echo '{"status": true}' ;;
  */api/v1/configs/machines)
    if $post; then
      if [ -f "$STATE.drop" ]; then
        rm "$STATE.drop"
      else
        body | jq -c '.' >"$STATE.machines.new" && mv "$STATE.machines.new" "$STATE.machines"
      fi
      echo '{}'
    else
      cat "$STATE.machines" 2>/dev/null || echo '{"MACHINE_CONNECTIONS": []}'
    fi ;;
  *) echo "unexpected $url" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui API_KEY=k STATE="$work/state.json"
export NAME=ada EMAIL=Ada@Example.io URL=http://shannon-terminal-ada:8000 MACHINE_KEY=machine-key

echo '{"users":[{"id":"u-ada","email":"ada@example.io"}]}' >"$STATE"
echo '{"MACHINE_CONNECTIONS":[{"id":"shannon","name":"Terminal"}]}' >"$STATE.machines"
sh "$work/machine.sh" register >/dev/null
[[ "$(jq -c '.MACHINE_CONNECTIONS | map(.id)' "$STATE.machines")" == '["shannon","terminal-ada"]' ]] \
  && ok "the person's terminal joins the machines, and the shared one stays" || die "machines: $(cat "$STATE.machines")"
[[ "$(jq -c '.MACHINE_CONNECTIONS[1] | [.url, .key, .config.access_grants, .config.chat_uploads]' "$STATE.machines")" \
  == '["http://shannon-terminal-ada:8000","machine-key",[{"principal_type":"user","principal_id":"u-ada","permission":"read"}],"filesystem"]' ]] \
  && ok "it is granted to that person alone, by their id, whatever the case of their email" || die "got $(jq -c '.MACHINE_CONNECTIONS[1]' "$STATE.machines")"

echo '{"users":[]}' >"$STATE"
echo '{"MACHINE_CONNECTIONS":[]}' >"$STATE.machines"
sh "$work/machine.sh" register >/dev/null
[[ "$(jq -c '.users | map(.email)' "$STATE")" == '["Ada@Example.io"]' ]] \
  && ok "a person who has never opened Shannon gets their account first" || die "users: $(cat "$STATE")"
[[ "$(jq -r '.MACHINE_CONNECTIONS[0].config.access_grants[0].principal_id' "$STATE.machines")" == "id-Ada@Example.io" ]] \
  && ok "and the terminal is granted to that new account" || die "got $(cat "$STATE.machines")"

echo '{"MACHINE_CONNECTIONS":[{"id":"shannon"},{"id":"terminal-ada"},{"id":"terminal-xon"}]}' >"$STATE.machines"
sh "$work/machine.sh" remove >/dev/null
[[ "$(jq -c '.MACHINE_CONNECTIONS | map(.id)' "$STATE.machines")" == '["shannon","terminal-xon"]' ]] \
  && ok "leaving removes only this person's terminal" || die "machines: $(cat "$STATE.machines")"

echo '{"users":[{"id":"u-ada","email":"ada@example.io"}]}' >"$STATE"
echo '{"MACHINE_CONNECTIONS":[{"id":"shannon"}]}' >"$STATE.machines"
touch "$STATE.drop"
sh "$work/machine.sh" register >/dev/null
[[ "$(jq -c '.MACHINE_CONNECTIONS | map(.id)' "$STATE.machines")" == '["shannon","terminal-ada"]' ]] \
  && ok "a write another sync overtook is noticed and done again" || die "machines: $(cat "$STATE.machines" 2>/dev/null)"
