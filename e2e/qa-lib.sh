source "$(dirname "${BASH_SOURCE[0]}")/../charts/lib.sh"

qa_cluster=shannon-qa
qa_work="$(mktemp -d)"
export KUBECONFIG="$qa_work/kubeconfig"
trap 'kill "${qa_forward:-}" 2>/dev/null || true; rm -rf "$qa_work"' EXIT

reach_shannon() {
  kubectl port-forward service/shannon-open-webui :80 >"$qa_work/forward" 2>&1 &
  qa_forward=$!
  until grep -q 'Forwarding from 127.0.0.1' "$qa_work/forward"; do
    kill -0 "$qa_forward" 2>/dev/null || die "could not reach Open WebUI: $(cat "$qa_work/forward")"
    sleep 1
  done
  qa_url="http://127.0.0.1:$(sed -n 's/^Forwarding from 127.0.0.1:\([0-9]*\).*/\1/p' "$qa_work/forward" | head -1)"
  qa_api_key="$(kubectl get secret shannon-admin -o json | jq -r '.data["api-key"] | @base64d')"
}

api() {
  curl -sS --fail-with-body "$qa_url$1" -H "Authorization: Bearer $qa_api_key" -H 'Content-Type: application/json' "${@:2}"
}
