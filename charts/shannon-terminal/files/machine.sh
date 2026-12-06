#!/bin/sh
set -eu

mode="$1"
id="terminal-$NAME"
machines=/configs/machines

api() {
  path="$1"; shift
  body=$(curl -sS --fail-with-body "$BASE_URL/api/v1$path" \
    -H "Authorization: Bearer $API_KEY" \
    -H 'Content-Type: application/json' "$@") \
    || { echo "$path refused: $body" >&2; return 1; }
  printf '%s\n' "$body"
}

until curl -sf -o /dev/null "$BASE_URL/health"; do
  echo "waiting for $BASE_URL"
  sleep 5
done

user_id() {
  api "/users/?query=$(printf '%s' "$EMAIL" | jq -sRr @uri)" \
    | jq -r --arg e "$EMAIL" '.users[] | select((.email | ascii_downcase) == ($e | ascii_downcase)) | .id' \
    | head -n 1
}

registered() {
  api $machines | jq -e --argjson want "$want" '
      def grants: map({principal_type, principal_id, permission}) | sort;
      first(.[]) | any(.id == $want.id and .enabled
        and (.config.access_grants | grants) == ($want.config.access_grants | grants))' >/dev/null
}

case "$mode" in
  register)
    user=$(user_id)
    if [ -z "$user" ]; then
      user=$(jq -n --arg e "$EMAIL" --arg n "$NAME" --arg p "$(head -c 24 /dev/urandom | base64)" \
          '{email: $e, name: $n, password: $p, role: "user"}' \
        | api /auths/add -X POST --data @- | jq -r .id)
      echo "created the Open WebUI account for $EMAIL"
    fi
    want=$(jq -n --arg id "$id" --arg label "$NAME's terminal" --arg url "$URL" --arg key "$MACHINE_KEY" --arg user "$user" '{
      id: $id, name: $label, enabled: true, url: $url, path: "/openapi.json",
      auth_type: "bearer", key: $key,
      config: {
        access_grants: [{principal_type: "user", principal_id: $user, permission: "read"}],
        chat_uploads: "filesystem",
        working_directory_context: true}}')
    tries=0
    until registered; do
      tries=$((tries + 1))
      [ "$tries" -le 5 ] || { echo "$id did not take after $tries writes"; exit 1; }
      api $machines | jq --argjson want "$want" 'map_values([.[]? | select(.id != $want.id)] + [$want])' \
        | api $machines -X POST --data @- >/dev/null
    done
    printf '%s' "$want" | api $machines/verify -X POST --data @- | jq -e '.status == true' >/dev/null \
      || { echo "Open WebUI cannot connect to $URL"; exit 1; }
    echo "registered $id for $EMAIL"
    ;;
  remove)
    api $machines | jq --arg id "$id" 'map_values([.[]? | select(.id != $id)])' \
      | api $machines -X POST --data @- >/dev/null
    echo "removed $id"
    ;;
esac
