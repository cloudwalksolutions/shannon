#!/usr/bin/env bash
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/../../charts/lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/k3d" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "cluster list") jq -R '{name: .}' "$CLUSTERS" | jq -s . ;;
  "cluster delete") echo "$3" >>"$DELETED" ;;
  *) echo "unexpected k3d $*" >&2; exit 1 ;;
esac
EOF
cat >"$work/bin/docker" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "volume ls") cat "$VOLUMES" ;;
  "volume rm") echo "$3" >>"$REMOVED" ;;
  *) echo "unexpected docker $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$work/bin/k3d" "$work/bin/docker"
export PATH="$work/bin:$PATH" CLUSTERS="$work/clusters" DELETED="$work/deleted"
export VOLUMES="$work/volumes" REMOVED="$work/removed"
: >"$VOLUMES"
: >"$REMOVED"

sleep 0 &
dead=$!
wait "$dead"

echo "shannon-install-$dead" >"$CLUSTERS"
: >"$DELETED"
"$here/../clean.sh" || die "e2e/clean.sh failed"
[[ "$(cat "$DELETED")" == "shannon-install-$dead" ]] \
  && ok "the cluster of an install test that was killed is removed" \
  || die "a killed install test's cluster was left: removed '$(cat "$DELETED")'"

printf '%s\n' "shannon-install-$$" someone-elses >"$CLUSTERS"
: >"$DELETED"
"$here/../clean.sh" || die "e2e/clean.sh failed"
[[ ! -s "$DELETED" ]] \
  && ok "an install test still running, and a cluster that is not this test's, are left alone" \
  || die "removed what it should have left: $(tr '\n' ' ' <"$DELETED")"

: >"$CLUSTERS"
printf '%s\n' "k3d-shannon-install-$dead-images" "k3d-shannon-install-$$-images" someone-elses >"$VOLUMES"
"$here/../clean.sh" || die "e2e/clean.sh failed"
[[ "$(cat "$REMOVED")" == "k3d-shannon-install-$dead-images" ]] \
  && ok "a volume a killed install test left with no cluster is removed, and no other" \
  || die "expected only the killed test's volume removed, got '$(tr '\n' ' ' <"$REMOVED")'"
