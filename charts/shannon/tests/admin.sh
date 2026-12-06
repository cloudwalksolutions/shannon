#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$CHARTS/shannon/files/admin.sh" "$CHARTS/shannon/files/open-webui.sh" "$work/"
mkdir "$work/bin" "$work/account"
echo cluster-token >"$work/account/token"
touch "$work/account/ca.crt"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; data=""; bearer=""; patch=false
while [ $# -gt 0 ]; do
  case "$1" in
    http*) url="$1" ;;
    --data) shift; data="$1" ;;
    -X) shift; [ "$1" = PATCH ] && patch=true ;;
    -H) shift; case "$1" in "Authorization: Bearer "*) bearer="${1#Authorization: Bearer }" ;; esac ;;
  esac
  shift
done
matches() { [ "$(printf '%s' "$data" | jq -r "$1")" = "$(jq -r "$1" "$STATE")" ]; }
case "$url" in
  */health) ;;
  */api/v1/auths/) [ "$bearer" = session ] || exit 22 ;;
  */api/v1/configs/tool_servers) [ "$bearer" = "$(jq -r '.key // "none"' "$STATE")" ] || exit 22 ;;
  */api/v1/auths/signin) matches .email && matches .password && echo '{"token":"session"}' || exit 22 ;;
  */api/v1/auths/signup)
    [ "$(jq -r '.email // ""' "$STATE")" = "" ] || exit 22
    printf '%s' "$data" | jq -c '{email, password}' >"$STATE"
    echo '{"token":"session"}' ;;
  */api/v1/auths/api_key) [ "$bearer" = session ] && echo '{"api_key":"sk-new"}' || exit 22 ;;
  */api/v1/namespaces/team/secrets/team-ai-admin)
    $patch && [ "$bearer" = cluster-token ] && printf '%s' "$data" >"$STORED" || exit 22 ;;
  *) echo "unexpected $url" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui STATE="$work/state.json" STORED="$work/stored.json"
export KUBERNETES_URL=https://cluster SERVICE_ACCOUNT="$work/account" NAMESPACE=team SECRET=team-ai-admin
export ADMIN_NAME=Admin ADMIN_EMAIL=admin@example.io ADMIN_PASSWORD=generated

echo '{"email":"someone@example.io","password":"theirs"}' >"$STATE"
out="$(sh "$work/admin.sh" 2>&1)" && die "an Open WebUI that already has another admin was accepted"
[[ "$out" == *"already has an admin that is not admin@example.io"* && ! -e "$STORED" ]] \
  && ok "an Open WebUI someone else already administers is refused, saying so" || die "it said: $out"

echo '{}' >"$STATE"
sh "$work/admin.sh" >/dev/null
[[ "$(jq -c . "$STATE")" == '{"email":"admin@example.io","password":"generated"}' ]] \
  && ok "a new Open WebUI gets its first account, which makes it the admin" || die "accounts: $(cat "$STATE")"
[[ "$(jq -c . "$STORED")" == '{"stringData":{"api-key":"sk-new"}}' ]] \
  && ok "and that admin's API key is stored in the Secret" || die "stored: $(cat "$STORED" 2>/dev/null)"

rm "$STORED"
echo '{"email":"admin@example.io","password":"generated","key":"sk-kept"}' >"$STATE"
API_KEY=sk-kept sh "$work/admin.sh" >/dev/null
[[ ! -e "$STORED" ]] && ok "a key that already works is kept, so nothing that uses it breaks" || die "replaced a working key: $(cat "$STORED")"
