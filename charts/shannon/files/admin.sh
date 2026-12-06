set -eu
. "$(dirname "$0")/open-webui.sh"

account=$(jq -n --arg name "$ADMIN_NAME" --arg email "$ADMIN_EMAIL" --arg password "$ADMIN_PASSWORD" \
  '{name: $name, email: $email, password: $password}')

open_session() {
  curl -sS --fail-with-body "$BASE_URL/api/v1/auths/$1" -H 'Content-Type: application/json' --data "$account" 2>/dev/null \
    | jq -er .token
}

store_key() {
  curl -sS --fail-with-body -X PATCH "$KUBERNETES_URL/api/v1/namespaces/$NAMESPACE/secrets/$SECRET" \
    --cacert "$SERVICE_ACCOUNT/ca.crt" \
    -H "Authorization: Bearer $(cat "$SERVICE_ACCOUNT/token")" \
    -H 'Content-Type: application/merge-patch+json' \
    --data "$(jq -cn --arg key "$1" '{stringData: {"api-key": $key}}')" >/dev/null
}

wait_for_open_webui
if [ -n "${API_KEY:-}" ] && api /configs/tool_servers >/dev/null 2>&1; then
  echo "the admin API key in $SECRET already works"
  exit 0
fi
API_KEY=$(open_session signin) || API_KEY=$(open_session signup) || {
  echo "Open WebUI already has an admin that is not $ADMIN_EMAIL: create an API key as that admin and name its Secret key in openWebui.apiKeyKey" >&2
  exit 1
}
store_key "$(api /auths/api_key -X POST | jq -er .api_key)"
echo "stored the admin API key in $SECRET"
