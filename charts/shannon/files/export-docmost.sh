#!/bin/sh
set -eu

out="$1"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

ask() {
  curl -fsS -b "$work/session" -c "$work/session" -X POST -H 'Content-Type: application/json' --data "$2" "$DOCMOST_URL/api$1"
}

sign_in() {
  ask /auth/login "$(jq -nc --arg email "$DOCMOST_EMAIL" --arg password "$DOCMOST_PASSWORD" '{email: $email, password: $password}')" >/dev/null 2>&1 \
    || { echo "Docmost refused the sign-in of $DOCMOST_EMAIL"; exit 1; }
}

list() {
  cursor=""
  while :; do
    ask "$1" "$(printf '%s' "$2" | jq -c --arg cursor "$cursor" '. + {limit: 100} + (if $cursor == "" then {} else {cursor: $cursor} end)')" >"$work/answer"
    jq -c '.data.items[]' "$work/answer"
    cursor=$(jq -r '.data.meta.nextCursor // ""' "$work/answer")
    [ -n "$cursor" ] || break
  done
}

write_page() {
  name=$(printf '%s' "$1" | jq -r '"\(.title // "Untitled" | gsub("[^A-Za-z0-9]+"; "-"))-\(.slugId)"')
  ask /pages/info "$(printf '%s' "$1" | jq -c '{pageId: .id, format: "markdown"}')" \
    | jq -r '"# \(.data.title // "Untitled")\n\n\(.data.content // "")"' >"$2/$name.md"
}

export_space() {
  mkdir -p "$2"
  list /pages/sidebar-pages "$(jq -nc --arg id "$1" '{spaceId: $id}')" >"$work/level"
  while [ -s "$work/level" ]; do
    : >"$work/below"
    while read -r page; do
      write_page "$page" "$2"
      if [ "$(printf '%s' "$page" | jq -r .hasChildren)" = true ]; then
        list /pages/sidebar-pages "$(printf '%s' "$page" | jq -c '{pageId: .id}')" >>"$work/below"
      fi
    done <"$work/level"
    cp "$work/below" "$work/level"
  done
}

sign_in
list /public-spaces '{}' | jq -r .spaceId >"$work/published"
[ -s "$work/published" ] || { echo "$DOCMOST_EMAIL is in no published Docmost space"; exit 1; }

mkdir -p "$out"
fresh="$(mktemp -d "$out/export.XXXXXX")"
mkdir "$fresh/public" "$fresh/private"
list /spaces '{}' >"$work/spaces"
while read -r space; do
  id=$(printf '%s' "$space" | jq -r .id)
  if grep -qx "$id" "$work/published"; then shared=public; else shared=private; fi
  export_space "$id" "$fresh/$shared/$(printf '%s' "$space" | jq -r .slug)"
done <"$work/spaces"
ln -sfn "$(basename "$fresh")" "$out/current"
for earlier in "$out"/export.*; do
  [ "$earlier" = "$fresh" ] || rm -rf "$earlier"
done
