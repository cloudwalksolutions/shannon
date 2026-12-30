#!/usr/bin/env bash
# usage: LLM_URL=<url the cluster can reach> LLM_MODEL=<model> [LLM_API_KEY=<key>] e2e/qa-up.sh [values file]
# Installs charts/shannon on the k3d cluster shannon-qa against a real LLM server, with the
# settings in the values file, a stand-in tool server and a knowledge base named Acme docs.
# Run again to apply a changed file.
# Needs docker, k3d, kubectl, helm, curl and jq. Touches no kubeconfig but its own; `make clean` removes it.

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/qa-lib.sh"

[[ -n "${LLM_URL:-}" && -n "${LLM_MODEL:-}" ]] || die "set LLM_URL and LLM_MODEL to the LLM server and the model to ask"
values=()
[[ $# -eq 0 ]] || values=(-f "$1")

k3d cluster list "$qa_cluster" >/dev/null 2>&1 \
  || k3d cluster create "$qa_cluster" --kubeconfig-update-default=false --wait >/dev/null
k3d kubeconfig get "$qa_cluster" >"$KUBECONFIG"

kubectl apply -f "$here/acme.yaml" >/dev/null
kubectl rollout status deployment/acme --timeout=300s >/dev/null

helm dependency build --repository-config /dev/null "$CHARTS/shannon" >/dev/null
helm upgrade --install shannon "$CHARTS/shannon" "${values[@]}" -f "$here/qa.yaml" \
  -f <(jq -n '{llm: {apiKey: (env.LLM_API_KEY // "")}}') \
  --set open-webui.openaiBaseApiUrl="$LLM_URL" \
  --set openWebui.model.base_model_id="$LLM_MODEL" \
  --set terminal.image=ghcr.io/open-webui/open-terminal:0.18.6@sha256:1d8ffeb6bc4b3d010d708af8efacb06981d838731289d311da0153e17838c969 \
  --wait --timeout 10m >/dev/null || { kubectl get pods >&2; die "the chart did not install with these values"; }

reach_shannon
docs="$(api '/api/v1/knowledge/search?query=Acme%20docs' | jq -r '[.items[] | select(.name == "Acme docs") | .id] | first // empty')"
if [[ -z "$docs" ]]; then
  docs="$(api /api/v1/knowledge/create -X POST \
    --data '{"name": "Acme docs", "description": "The handbook and runbooks of Acme, a made-up company.", "access_grants": []}' | jq -r .id)"
  for page in "$here"/docs/*.md; do
    file="$(curl -sS --fail-with-body "$qa_url/api/v1/files/" -H "Authorization: Bearer $qa_api_key" -F "file=@$page" | jq -r .id)"
    api "/api/v1/knowledge/$docs/file/add" -X POST --data "{\"file_id\": \"$file\"}" >/dev/null \
      || die "could not add $(basename "$page") to the Acme docs knowledge base"
  done
fi
api '/api/v1/models/model?id=shannon' \
  | jq --arg id "$docs" '.meta.knowledge = [{id: $id, name: "Acme docs", type: "collection"}]' \
  | api '/api/v1/models/model/update?id=shannon' -X POST --data @- >/dev/null \
  || die "could not attach the Acme docs knowledge base to the Shannon model"
if ! api /api/v1/notes/ | jq -e 'any(.[]; .title == "Q3 roadmap")' >/dev/null; then
  api /api/v1/notes/create -X POST --data '{"title": "Q3 roadmap", "data": {"content": {"md": "Q3 roadmap for Acme: ship the returns portal in July, open the Lisbon warehouse in August, retire the old checkout in September.", "html": "<p>Q3 roadmap for Acme: ship the returns portal in July, open the Lisbon warehouse in August, retire the old checkout in September.</p>", "json": null}}}' >/dev/null \
    || die "could not write the Q3 roadmap note"
fi
ok "Shannon is installed on $qa_cluster, asking $LLM_MODEL at $LLM_URL"
