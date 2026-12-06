#!/usr/bin/env bash
# usage: charts/test.sh
# Unit-tests every chart. Offline, no cluster. Needs helm and its unittest plugin.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

helm unittest "$CHARTS"/*/

for script in "$CHARTS"/*/tests/*.sh; do
  "$script"
done
