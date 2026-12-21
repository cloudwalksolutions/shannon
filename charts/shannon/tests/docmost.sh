#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
url=""; body='{}'
while [ $# -gt 0 ]; do
  case "$1" in http*) url="$1" ;; --data) shift; body="$1" ;; esac
  shift
done
listed='{data: {items: $items[$from:$from + $size], meta: {nextCursor: (if $from + $size < ($items | length) then ($from + $size | tostring) else null end)}}}'
list() {
  jq -c --argjson body "$body" --argjson size "${PAGE_SIZE:-100}" \
    "($1) as \$items | (\$body.cursor // \"0\" | tonumber) as \$from | $listed" "$WIKI"
}
case "$url" in
  */api/auth/login)
    [ "$(printf '%s' "$body" | jq -r .password)" = "$(jq -r .password "$WIKI")" ] || exit 22 ;;
  */api/spaces) list '.spaces' ;;
  */api/public-spaces) list '[.published[] | {spaceId: .}]' ;;
  */api/pages/sidebar-pages)
    list '.pages as $all | [$all[] | select(if $body.pageId then .parentPageId == $body.pageId else .spaceId == $body.spaceId and .parentPageId == null end)
          | . as $page | {id, slugId, title, hasChildren: any($all[]; .parentPageId == $page.id)}]' ;;
  */api/pages/info)
    jq -c --argjson body "$body" '{data: (.pages[] | select(.id == $body.pageId) | {title, content})}' "$WIKI" ;;
  *) echo "unexpected $url" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" WIKI="$work/wiki.json"
export DOCMOST_URL=http://wiki DOCMOST_EMAIL=reader@host.example DOCMOST_PASSWORD=right
export="$CHARTS/shannon/files/export-docmost.sh"

echo '{"password":"changed"}' >"$WIKI"
out="$(sh "$export" "$work/docs" 2>&1)" && die "a refused sign-in was taken as an export"
[[ "$out" == "Docmost refused the sign-in of reader@host.example" ]] \
  && ok "a refused sign-in fails, naming the account" || die "a refused sign-in said: $out"

echo '{"password":"right","spaces":[{"id":"s-team","slug":"team"}],"published":[],"pages":[]}' >"$WIKI"
out="$(sh "$export" "$work/docs" 2>&1)" && die "an export with no published space was accepted"
[[ "$out" == "reader@host.example is in no published Docmost space" ]] \
  && ok "an account in no published space fails, since the public docs would silently go missing" \
  || die "no published space said: $out"

cat >"$WIKI" <<'EOF'
{"password": "right",
 "spaces": [{"id": "s-handbook", "slug": "handbook"}, {"id": "s-team", "slug": "team"}],
 "published": ["s-handbook"],
 "pages": [
   {"id": "p1", "slugId": "aaa111", "spaceId": "s-handbook", "parentPageId": null, "title": "Getting started", "content": "Welcome."},
   {"id": "p2", "slugId": "bbb222", "spaceId": "s-handbook", "parentPageId": "p1", "title": "Your first week", "content": "Meet the team."},
   {"id": "p3", "slugId": "ccc333", "spaceId": "s-team", "parentPageId": null, "title": "Salaries", "content": "Private."}]}
EOF
sh "$export" "$work/docs" >/dev/null || die "the export failed"
[[ "$(cd "$work/docs/current" && find . -type f | sort | tr '\n' ' ')" \
   == "./private/team/Salaries-ccc333.md ./public/handbook/Getting-started-aaa111.md ./public/handbook/Your-first-week-bbb222.md " ]] \
  && ok "every page lands under public or private by whether its space is published, child pages too" \
  || die "exported: $(cd "$work/docs" && find . | sort)"
[[ "$(cat "$work/docs/current/public/handbook/Getting-started-aaa111.md")" == $'# Getting started\n\nWelcome.' ]] \
  && ok "a page is its title and its text, as markdown" \
  || die "a page read: $(cat "$work/docs/current/public/handbook/Getting-started-aaa111.md")"

jq 'del(.pages[] | select(.id == "p3"))' "$WIKI" >"$WIKI.new" && mv "$WIKI.new" "$WIKI"
sh "$export" "$work/docs" >/dev/null || die "the second export failed"
[[ -z "$(find "$work/docs" -name 'Salaries-*')" && -f "$work/docs/current/public/handbook/Getting-started-aaa111.md" ]] \
  && ok "a page deleted in Docmost is gone after the next export, and nothing of the last export is kept" \
  || die "after a page was deleted: $(cd "$work/docs" && find . | sort)"

PAGE_SIZE=1 sh "$export" "$work/docs" >/dev/null || die "the export of a long list failed"
[[ "$(cd "$work/docs/current" && find . -type f | sort | tr '\n' ' ')" \
   == "./public/handbook/Getting-started-aaa111.md ./public/handbook/Your-first-week-bbb222.md " \
   && -d "$work/docs/current/private/team" ]] \
  && ok "a list Docmost answers a page at a time is read to its end" \
  || die "from a paged list: $(cd "$work/docs/current" && find . | sort)"
