#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"

rendered="$(helm template team-ai "$CHARTS/shannon" --set searxng.enabled=false)"
grep -q 'team-ai-searxng' <<<"$rendered" \
  && die "an install that turned the search engine off still got one" \
  || ok "an install with a search engine of its own leaves this one out"
