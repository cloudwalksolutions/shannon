#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""
for arg in "$@"; do case "$arg" in http*) url="$arg" ;; esac; done
case "$url" in
  */health) [ -e "$UP" ] || { touch "$UP"; exit 7; } ;;
  */api/v1/models) echo '{"data":[]}' ;;
  */api/v1/refused) echo '{"detail":"no"}'; exit 22 ;;
  */openai/config) echo '{"OPENAI_API_CONFIGS":{}}' ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui API_KEY=k UP="$work/up"
lib="$CHARTS/shannon/files/open-webui.sh"

[[ "$(sh -c ". '$lib'; api /models")" == '{"data":[]}' ]] \
  && ok "api answers with the body of an /api/v1 call" || die "api did not return the body"

out="$(sh -c ". '$lib'; api /refused" 2>&1)" && die "a refused call was accepted"
[[ "$out" == '/refused refused: {"detail":"no"}' ]] \
  && ok "a refused call fails, naming the path and what Open WebUI said" || die "a refused call said: $out"

[[ "$(sh -c ". '$lib'; openai /config")" == '{"OPENAI_API_CONFIGS":{}}' ]] \
  && ok "openai calls the connection config under /openai" || die "openai did not return the body"

rm -f "$UP"
sh -c ". '$lib'; wait_for_open_webui" >/dev/null && [[ -e "$UP" ]] \
  && ok "waits until Open WebUI answers its health check" || die "did not wait for Open WebUI"

echo '{"key":"@@TOKEN@@","other":"@@OTHER@@"}' >"$work/connections.json"
TOKEN=s3cret sh -c ". '$lib'; substitute_secrets '$work/connections.json' TOKEN"
[[ "$(cat "$work/connections.json")" == '{"key":"s3cret","other":"@@OTHER@@"}' ]] \
  && ok "each named secret replaces its placeholder, and nothing else changes" \
  || die "substituted: $(cat "$work/connections.json")"
