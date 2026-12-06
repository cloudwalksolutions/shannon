#!/usr/bin/env bash
# usage: e2e/install.sh
# Installs charts/shannon on a throwaway k3d cluster against a stand-in LLM server.
# Needs docker, k3d, kubectl, helm, curl and jq. Touches no kubeconfig but its own.

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/../charts/lib.sh"

cluster="shannon-install-$$"
work="$(mktemp -d)"
export KUBECONFIG="$work/kubeconfig"

remove_cluster() {
  kill "${forward:-}" 2>/dev/null || true
  k3d cluster delete "$cluster" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap remove_cluster EXIT

show_pods() {
  kubectl get pods -o wide >&2 || true
  kubectl describe pods >&2 || true
  kubectl logs --all-containers --tail=50 -l app.kubernetes.io/component=open-webui >&2 || true
  kubectl logs --all-containers --tail=50 -l app.kubernetes.io/name=shannon-open-terminal >&2 || true
  kubectl logs --all-containers --tail=50 -l job-name=shannon-terminals >&2 || true
  kubectl logs --all-containers --tail=50 -l job-name=shannon-admin >&2 || true
  kubectl logs --all-containers --tail=50 -l job-name=shannon-open-webui-config >&2 || true
  kubectl logs --all-containers --tail=50 -l job-name=shannon-tool-servers >&2 || true
  kubectl logs --all-containers --tail=50 -l app=comfyui >&2 || true
}

"$here/clean.sh"
k3d cluster create "$cluster" --kubeconfig-update-default=false --wait >/dev/null
k3d kubeconfig get "$cluster" >"$KUBECONFIG"

kubectl apply -f "$here/llm.yaml" >/dev/null
kubectl rollout status deployment/llm --timeout=180s >/dev/null

helm dependency build --repository-config /dev/null "$CHARTS/shannon" >/dev/null
helm install shannon "$CHARTS/shannon" \
  --set open-webui.openaiBaseApiUrl=http://llm:8000/v1 \
  --set terminal.image=ghcr.io/open-webui/open-terminal:0.18.6@sha256:1d8ffeb6bc4b3d010d708af8efacb06981d838731289d311da0153e17838c969 \
  --wait --timeout 5m >/dev/null || { show_pods; die "the chart did not install"; }
ok "the chart installs with nothing set but the LLM server's address"

reach_open_webui() {
  kill "${forward:-}" 2>/dev/null || true
  kubectl port-forward service/shannon-open-webui :80 >"$work/forward" 2>&1 &
  forward=$!
  until grep -q 'Forwarding from 127.0.0.1' "$work/forward"; do
    kill -0 "$forward" 2>/dev/null || die "could not reach Open WebUI: $(cat "$work/forward")"
    sleep 1
  done
  url="http://127.0.0.1:$(sed -n 's/^Forwarding from 127.0.0.1:\([0-9]*\).*/\1/p' "$work/forward" | head -1)"
}
reach_open_webui

read_admin() {
  kubectl get secret shannon-admin -o json | jq -r --arg key "$1" '.data[$key] // "" | @base64d'
}

api_key="$(read_admin api-key)"
[[ -n "$api_key" ]] && ok "the install leaves an admin API key in its Secret" || { show_pods; die "the Secret shannon-admin holds no api-key"; }

models="$(curl -sS --fail-with-body "$url/api/models" -H "Authorization: Bearer $api_key" | jq -c '[.data[].id]')"
jq -e 'index("stand-in")' <<<"$models" >/dev/null \
  && ok "Open WebUI offers the model the LLM server serves" \
  || die "Open WebUI offers $models, not the LLM server's stand-in"

base="$(curl -sS "$url/api/v1/models/model?id=shannon" -H "Authorization: Bearer $api_key" | jq -r '.base_model_id // empty')"
[[ "$base" == stand-in ]] && ok "the Shannon model is set up on the first model the server serves" \
  || { show_pods; die "the Shannon model sits on '${base:-nothing}', not the server's stand-in"; }

answer="$(curl -sS "$url/api/chat/completions" -H "Authorization: Bearer $api_key" -H 'Content-Type: application/json' \
  --data '{"model": "shannon", "stream": false, "messages": [{"role": "user", "content": "hello"}]}')"
[[ "$(jq -r '.choices[0].message.content' <<<"$answer" 2>/dev/null)" == "stand-in heard: hello" ]] \
  && ok "a message to the Shannon model comes back answered by the LLM server" \
  || { show_pods; die "a chat with the Shannon model was not answered by the server: $answer"; }

searched="$(kubectl get --raw '/api/v1/namespaces/default/services/shannon-searxng:8080/proxy/search?q=shannon&format=json' 2>&1 | jq -r '.query' 2>/dev/null || true)"
[[ "$searched" == shannon ]] && ok "the install has a search engine of its own, which answers in JSON" \
  || { show_pods; die "no search engine answered a JSON search: got '${searched:-nothing}'"; }

terminals="$(curl -sS "$url/api/v1/configs/machines" -H "Authorization: Bearer $api_key")"
jq -e '[.[][]? | select(.enabled) | .id] == ["shannon"]' <<<"$terminals" >/dev/null 2>&1 \
  && ok "Open WebUI has the install's shared terminal to run code in" \
  || { show_pods; die "Open WebUI's terminals are not the install's shared one: $terminals"; }

ran="$(kubectl exec deployment/shannon-open-terminal -- sh -c '
  curl -sS "http://localhost:8000/execute?wait=30" \
    -H "Authorization: Bearer $OPEN_TERMINAL_API_KEY" -H "X-User-Id: ada" -H "Content-Type: application/json" \
    --data "{\"command\": \"echo ran-\$((6 * 7)) as \$(whoami)\"}"' 2>&1 || true)"
own_user="$(kubectl exec deployment/shannon-open-terminal -- whoami)"
jq -e --arg own "$own_user" '.exit_code == 0 and ([.output[].data] | join("") | test("ran-42 as (?!\($own)\\b)\\S+"))' <<<"$ran" >/dev/null 2>&1 \
  && ok "that terminal runs a command in the account of the person who asked, not its own" \
  || { show_pods; die "the terminal did not run a command for a person: $ran"; }

kubectl apply -f "$here/comfyui.yaml" >/dev/null
kubectl rollout status deployment/comfyui --timeout=180s >/dev/null
helm upgrade shannon "$CHARTS/shannon" --reuse-values \
  --set comfyui.url=http://comfyui:8188 \
  --set comfyui.apiKeyKey=comfyui-api-key \
  --set comfyui.mcpKeyKey=comfyui-mcp-key \
  --wait --timeout 5m >/dev/null || { show_pods; die "the chart did not upgrade with a ComfyUI set"; }

[[ "$(read_admin api-key)" == "$api_key" ]] && ok "an upgrade keeps the admin API key, so nothing that holds it breaks" \
  || { show_pods; die "the upgrade replaced the admin API key"; }

images="$(curl -sS "$url/api/v1/images/config" -H "Authorization: Bearer $api_key")"
tools="$(curl -sS "$url/api/v1/configs/tool_servers" -H "Authorization: Bearer $api_key")"
jq -e '.ENABLE_IMAGE_GENERATION and any(.IMAGE_CONNECTIONS[]; .url == "http://comfyui:8188")' <<<"$images" >/dev/null 2>&1 \
  && jq -e 'any(.TOOL_SERVER_CONNECTIONS[]; .info.id == "comfyui" and .url == "http://comfyui:8188/mcp")' <<<"$tools" >/dev/null 2>&1 \
  && ok "naming a ComfyUI turns on image generation and its tools, both checked against that server" \
  || { show_pods; die "a ComfyUI was set, but Open WebUI has images '$images' and tools '$tools'"; }

kubectl create secret generic llm --from-literal=api-key=stand-in-key >/dev/null
helm upgrade shannon "$CHARTS/shannon" --reuse-values \
  --set open-webui.openaiApiKeyExistingSecret=llm \
  --set open-webui.openaiApiKeyExistingSecretKey=api-key \
  --set open-webui.ingress.enabled=true \
  --set open-webui.ingress.class=traefik \
  --set open-webui.ingress.host=shannon.example.io \
  --wait --timeout 5m >/dev/null || { show_pods; die "the chart did not upgrade with the guide's API key and hostname"; }
reach_open_webui

answer="$(curl -sS "$url/api/chat/completions" -H "Authorization: Bearer $api_key" -H 'Content-Type: application/json' \
  --data '{"model": "shannon", "stream": false, "messages": [{"role": "user", "content": "hello"}]}')"
[[ "$(jq -r '.choices[0].message.content' <<<"$answer" 2>/dev/null)" == "stand-in heard: hello, from a caller holding the key" ]] \
  && ok "the LLM server's API key, named in a Secret as the guide says, is the one Shannon calls it with" \
  || { show_pods; die "Shannon did not call the LLM server with the key from the Secret: $answer"; }

host="$(kubectl get ingress shannon-open-webui -o jsonpath='{.spec.rules[0].host}' 2>&1)"
[[ "$host" == shannon.example.io ]] && ok "the guide's ingress settings serve Shannon at the hostname given" \
  || die "no Ingress serves shannon.example.io: $host"

helm uninstall shannon --wait >/dev/null || die "the chart did not uninstall"
kept="$(kubectl get pvc,secret -o name | grep -E '^(persistentvolumeclaim/shannon-open-webui|secret/shannon-admin|secret/shannon-terminal)$' | sort | tr '\n' ' ')"
[[ "$kept" == "persistentvolumeclaim/shannon-open-webui secret/shannon-admin secret/shannon-terminal " ]] \
  && ok "an uninstall keeps everyone's chats, the admin password and the terminal's key, as the guide says" \
  || die "after an uninstall these remain: '$kept'"
