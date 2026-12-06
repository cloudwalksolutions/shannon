#!/usr/bin/env bash
# usage: e2e/clean.sh
# Removes what an install test that was killed left behind. Needs docker, k3d and jq.

source "$(dirname "${BASH_SOURCE[0]}")/../charts/lib.sh"

k3d cluster list -o json | jq -r '.[].name | select(startswith("shannon-install-"))' | while read -r cluster; do
  kill -0 "${cluster#shannon-install-}" 2>/dev/null || k3d cluster delete "$cluster" >/dev/null
done

docker volume ls -q | sed -n '/^k3d-shannon-install-/p' | while read -r volume; do
  run="${volume#k3d-shannon-install-}"
  kill -0 "${run%%-*}" 2>/dev/null || docker volume rm "$volume" >/dev/null
done
