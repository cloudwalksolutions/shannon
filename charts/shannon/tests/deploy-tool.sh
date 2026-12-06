#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

fixtures="$CHARTS/shannon/tests/fixtures"
rendered="$(
  helm template shannon "$CHARTS/shannon" -f "$fixtures/shannon.yaml" -f "$fixtures/facts.yaml"
  helm template ada "$CHARTS/shannon-terminal" -f "$CHARTS/shannon-terminal/tests/fixtures/ada.yaml"
)"
named="$(grep -i -n argo <<<"$rendered" || true)"
[[ -z "$named" ]] && ok "the charts render nothing that names ArgoCD, so Helm alone installs them" \
  || die "the charts still name ArgoCD:"$'\n'"$named"
