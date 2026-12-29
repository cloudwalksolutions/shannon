---
title: Install Shannon
description: Install Shannon on your own Kubernetes cluster with one Helm command, sign in as its admin, and point it at your model server.
order: 1
---

# Install Shannon

Shannon is a Helm chart. One command puts a shared AI assistant on your cluster, talking to a
model server you run.

## What you need

- A Kubernetes cluster with a default StorageClass, and `kubectl` pointed at it.
- [Helm](https://helm.sh) 3.8 or newer.
- A model server that speaks the OpenAI API and can be reached from the cluster.
  [llm-server](https://github.com/cloudwalksolutions/llm-server) runs open models on your own
  GPUs; anything OpenAI-compatible works.

## Install

```sh
helm install shannon oci://ghcr.io/cloudwalksolutions/charts/shannon \
  --version 0.2.12 \
  --set open-webui.openaiBaseApiUrl=https://your-llm-server/v1 \
  --wait --timeout 15m
```

The first install pulls a 3 GB terminal image, which is most of the wait. When it returns you
have:

- **Shannon**, a chat built on [Open WebUI](https://openwebui.com), with a model named Shannon
  set up on the first model your server serves.
- **Web search**, through a private SearXNG installed beside it.
- **A terminal** that runs code, with an account in it for each person.
- **An admin account** and its API key, which Shannon's own setup uses.

If your server wants an API key, add `--set llm.apiKey=<your key>`. Shannon keeps it in a Secret.

To keep the key out of your values altogether, as you would when the values live in git, put it in
a Secret of your own and name that instead:

```yaml
open-webui:
  openaiApiKeyExistingSecret: llm
  openaiApiKeyExistingSecretKey: api-key
```

## What most teams turn on next

Each is one setting, and [Features](/docs/features/) has the detail:

```yaml
comfyui:
  url: https://comfyui.example.io
  apiKey: <key>
  mcpKey: <key>
toolServers:
  atlassian:
    enabled: true
  flowsavvy:
    enabled: true
  googleCalendar:
    enabled: true
    clientId: <your Google OAuth client's id>
    clientSecret: <its secret>
```

## Sign in

```sh
kubectl port-forward svc/shannon-open-webui 8080:80
```

Open http://localhost:8080 and sign in as `admin@shannon.local` with the generated password:

```sh
kubectl get secret shannon-admin -o jsonpath='{.data.password}' | base64 -d
```

Set `admin.email` at install to use an address of your own.

## Let your team in

Serve Shannon at a hostname through your ingress controller:

```yaml
open-webui:
  ingress:
    enabled: true
    class: nginx
    host: shannon.example.io
    tls: true
```

People create an account on the sign-in page. A new account waits for the admin to approve it
under Admin → Users; set `openWebui.defaultUserRole: user` to let people straight in when
something else, such as your SSO, already decides who can reach the page.

## Upgrade

```sh
helm upgrade shannon oci://ghcr.io/cloudwalksolutions/charts/shannon --version <new version> --reuse-values
```

Chats, accounts and the admin key are kept. Shannon's setup runs again after every upgrade, so
a setting changed in your values is applied without touching the UI.

## Uninstall

```sh
helm uninstall shannon
```

Three things are left on purpose, so that a reinstall under the same name finds your team's
work: the volume that holds everyone's chats, accounts and files, and two Secrets with the admin
password and the terminal's key. Delete them to remove Shannon completely:

```sh
kubectl delete pvc shannon-open-webui
kubectl delete secret shannon-admin shannon-terminal
```
