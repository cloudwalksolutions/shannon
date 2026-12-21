#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

fixtures="$CHARTS/shannon/tests/fixtures/docmost"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
docs="$work/docs"

export PATH="$fixtures/bin:$PATH"
export WIKI="$work/wiki.json"
export DOCMOST_URL=http://wiki
export DOCMOST_EMAIL=reader@host.example
export DOCMOST_PASSWORD=right

serve_wiki() {
  jq "$1" "$fixtures/wiki.json" >"$WIKI"
}

export_docs() {
  sh "$CHARTS/shannon/files/export-docmost.sh" "$docs" 2>&1
}

list_exported() {
  (cd "$docs/current" && find . -type f | sort)
}

expect() {
  [[ "$2" == "$3" ]] || die "$1"$'\n'"expected: $3"$'\n'"     got: $2"
  ok "$1"
}


serve_wiki '.password = "changed"'
said="$(export_docs)" && die "a refused sign-in was taken as an export"

expect "a refused sign-in fails, naming the account" \
  "$said" \
  "Docmost refused the sign-in of reader@host.example"


serve_wiki '.published = []'
said="$(export_docs)" && die "an export with no published space was accepted"

expect "an account in no published space fails, since the public docs would silently go missing" \
  "$said" \
  "reader@host.example is in no published Docmost space"


serve_wiki .
export_docs >/dev/null || die "the export failed"

expect "every page lands under public or private by whether its space is published, child pages too" \
  "$(list_exported)" \
  "./private/team/Salaries-ccc333.md
./public/handbook/Getting-started-aaa111.md
./public/handbook/Your-first-week-bbb222.md"

expect "a page is its title and its text, as markdown" \
  "$(cat "$docs/current/public/handbook/Getting-started-aaa111.md")" \
  "# Getting started

Welcome."


serve_wiki 'del(.pages[] | select(.title == "Salaries"))'
export_docs >/dev/null || die "the second export failed"

expect "a page deleted in Docmost is gone after the next export" \
  "$(list_exported)" \
  "./public/handbook/Getting-started-aaa111.md
./public/handbook/Your-first-week-bbb222.md"

expect "nothing of an earlier export is kept" \
  "$(find "$docs" -name 'Salaries-*')" \
  ""


serve_wiki .
PAGE_SIZE=1 export_docs >/dev/null || die "the export of a long list failed"

expect "a list Docmost answers a page at a time is read to its end" \
  "$(list_exported)" \
  "./private/team/Salaries-ccc333.md
./public/handbook/Getting-started-aaa111.md
./public/handbook/Your-first-week-bbb222.md"
