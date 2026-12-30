#!/bin/sh
# usage: ensure-filter.sh on|off <id> <name> <file>
# Leaves Open WebUI with the filter function in <file> switched on for every model, or switched off.
set -eu

want="$1"
id="$2"
name="$3"
code="$4"

. "$(dirname "$0")/open-webui.sh"
wait_for_open_webui

read_filter() {
  api /functions/ | jq -c --arg id "$id" '[.[] | select(.id == $id)] | first // {}'
}

send_code() {
  jq -n --arg id "$id" --arg name "$name" --rawfile content "$code" \
      '{id: $id, name: $name, content: $content, meta: {description: $name, manifest: {}}}' \
    | api "$1" -X POST --data @- >/dev/null
}

found="$(read_filter)"
if [ "$want" = off ]; then
  if printf '%s' "$found" | jq -e '.is_active' >/dev/null; then
    api "/functions/id/$id/toggle" -X POST >/dev/null
  fi
  exit 0
fi

if [ "$found" = '{}' ]; then
  send_code /functions/create
else
  send_code "/functions/id/$id/update"
fi
found="$(read_filter)"
printf '%s' "$found" | jq -e '.is_active' >/dev/null || api "/functions/id/$id/toggle" -X POST >/dev/null
printf '%s' "$found" | jq -e '.is_global' >/dev/null || api "/functions/id/$id/toggle/global" -X POST >/dev/null
read_filter | jq -e '.is_active and .is_global' >/dev/null || { echo "the $name filter did not switch on"; exit 1; }
