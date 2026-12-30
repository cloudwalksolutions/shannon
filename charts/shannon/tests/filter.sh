#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$CHARTS/shannon/files/ensure-filter.sh" "$CHARTS/shannon/files/open-webui.sh" "$work/"
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; method=GET
while [ $# -gt 0 ]; do
  case "$1" in http*) url="$1" ;; -X) shift; method="$1" ;; esac
  shift
done
change() { jq "$@" "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"; }
case "$method $url" in
  "GET "*/health) ;;
  "GET "*/api/v1/functions/) cat "$STATE" ;;
  "POST "*/api/v1/functions/create)
    change --slurpfile made /dev/stdin '. + [$made[0] + {is_active: false, is_global: false}]' ;;
  "POST "*/api/v1/functions/id/*/update)
    id=${url%/update}; id=${id##*/}
    change --arg id "$id" --slurpfile sent /dev/stdin 'map(if .id == $id then . + $sent[0] else . end)' ;;
  "POST "*/api/v1/functions/id/*/toggle/global)
    id=${url%/toggle/global}; id=${id##*/}
    change --arg id "$id" 'map(if .id == $id then .is_global |= not else . end)' ;;
  "POST "*/api/v1/functions/id/*/toggle)
    id=${url%/toggle}; id=${id##*/}
    change --arg id "$id" 'map(if .id == $id then .is_active |= not else . end)' ;;
  *) echo "unexpected $method $url" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" BASE_URL=http://webui API_KEY=k STATE="$work/state.json"
echo 'class Filter: pass' >"$work/tidy.py"
ensure() { sh "$work/ensure-filter.sh" "$1" tidy "Tidy" "$work/tidy.py" >/dev/null; }
filter() { jq -c '.[] | select(.id == "tidy") | {content, is_active, is_global}' "$STATE"; }

echo '[]' >"$STATE"
ensure on
[[ "$(filter)" == '{"content":"class Filter: pass\n","is_active":true,"is_global":true}' ]] \
  && ok "a filter Open WebUI does not have is added, switched on, for every model" \
  || die "the filter is: $(filter)"

echo '[{"id":"tidy","content":"old","is_active":true,"is_global":true}]' >"$STATE"
ensure on
[[ "$(filter)" == '{"content":"class Filter: pass\n","is_active":true,"is_global":true}' ]] \
  && ok "a filter that is already on gets the chart's code and stays on" \
  || die "the filter is: $(filter)"

ensure off
[[ "$(filter)" == '{"content":"class Filter: pass\n","is_active":false,"is_global":true}' ]] \
  && ok "a filter the install no longer wants is switched off" \
  || die "the filter is: $(filter)"

echo '[]' >"$STATE"
ensure off
[[ "$(cat "$STATE")" == '[]' ]] \
  && ok "an install that never had the filter is left without it" \
  || die "functions: $(cat "$STATE")"
