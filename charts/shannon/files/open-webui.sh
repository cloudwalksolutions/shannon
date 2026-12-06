api() {
  path="$1"; shift
  body=$(curl -sS --fail-with-body "$BASE_URL/api/v1$path" \
    -H "Authorization: Bearer $API_KEY" \
    -H 'Content-Type: application/json' "$@") \
    || { echo "$path refused: $body" >&2; return 1; }
  printf '%s\n' "$body"
}

openai() {
  path="$1"; shift
  curl -sS --fail-with-body "$BASE_URL/openai$path" \
    -H "Authorization: Bearer $API_KEY" \
    -H 'Content-Type: application/json' "$@"
}

wait_for_open_webui() {
  until curl -sf -o /dev/null "$BASE_URL/health"; do
    echo "waiting for $BASE_URL"
    sleep 5
  done
}

substitute_secrets() {
  file="$1"; shift
  for v in "$@"; do
    value=$(printenv "$v")
    sed "s|@@${v}@@|${value}|g" "$file" >"$file.new" && mv "$file.new" "$file"
  done
}
