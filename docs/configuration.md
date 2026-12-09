---
title: Configuration
description: Every top-level setting of the Shannon Helm chart, what it turns on, and where Open WebUI's own settings go.
order: 3
---

# Configuration

Shannon's chart has two kinds of settings: its own, at the top level, and Open WebUI's, under
`open-webui:`. Put them in a values file and pass it with `-f`:

```sh
helm upgrade --install shannon oci://ghcr.io/cloudwalksolutions/charts/shannon \
  --version 0.2.5 -f values.yaml
```

## Open WebUI

Everything under `open-webui:` goes to the
[Open WebUI chart](https://github.com/open-webui/helm-charts) Shannon installs as a dependency.
The ones most installs set:

| Setting | What it does |
|---|---|
| `open-webui.openaiBaseApiUrl` | Your model server's OpenAI-compatible address, ending in `/v1` |
| `open-webui.openaiApiKeyExistingSecret`, `...SecretKey` | A Secret and key holding that server's API key |
| `open-webui.ingress` | `enabled`, `class`, `host`, `tls` and `annotations` for serving Shannon at a hostname |
| `open-webui.persistence.size` | The size of the volume chats and files are kept on |
| `open-webui.extraEnvVars` | Any Open WebUI environment variable, such as `DATABASE_URL` for Postgres |
| `open-webui.image.tag` | The Open WebUI release. The chart pins the one its setup is written for, and needs 0.14 or later |

## Shannon's own settings

| Setting | Default | What it does |
|---|---|---|
| `admin.create` | `true` | Creates the first admin and its API key. Turn off over an Open WebUI that already has an admin, and name its key with `openWebui.apiKeyKey` |
| `admin.name`, `admin.email` | `Admin`, `admin@shannon.local` | Who that admin is |
| `openWebui.model` | Shannon | The model people see: `id`, `name`, `base_model_id`, `meta`, `params` |
| `openWebui.defaultUserRole` | `pending` | `pending` makes a new account wait for the admin; `user` lets it straight in |
| `openWebui.webSearch` | set for the chart's SearXNG | Open WebUI's web search settings |
| `openWebui.prompts` | none | Slash commands everyone gets |
| `searxng.enabled` | `true` | Installs a private search engine and points web search at it |
| `terminal.enabled`, `terminal.image` | `true`, Shannon's image | The shared terminal that runs code |
| `comfyui.url`, `apiKeyKey`, `mcpKeyKey` | off | Image generation and ComfyUI's tools |
| `toolServers.connections` | none | MCP and OpenAPI tool servers |
| `services` | none | Extra containers to run beside Shannon, such as an MCP server |
| `terminals.connections` | none | Terminals you run yourself |
| `knowledge` | off | Knowledge bases synced from Confluence, Jira and repositories. Each of `knowledge.projects.list` gets a model of its own |
| `openWebui.projectMeta` | none | Settings every project's model shares. Its `suggestion_prompts` are written once and filled in per project: `{{ .name }}`, `{{ .key }}` and `{{ .repos }}`; a suggestion that comes out empty is left out |
| `githubAppClientId` | off | The GitHub sign-in, with a GitHub App of your own |
| `groups` | none | Groups to create, by email domain, for sharing models, tools and knowledge. The first is yours; a new chat for anyone in another group whose domain owns exactly one project opens on that project's model |
| `secretKeys` | none | The keys your Secret holds; a setting that names a missing one fails the install, not the pod |
| `networkPolicies.cilium` | `false` | Adds Cilium network policies, on a cluster that runs Cilium |
| `developerListCallers` | none | Under those policies, pods besides developers' terminals that may read the GitHub sign-in's list of developers, each as a set of pod labels |
| `images.curlJq` | Shannon's image | The image Shannon's setup jobs run |

## Secrets

Shannon never takes a credential as a value. A setting that needs one names a key in a Secret
called after the release, which you create and keep:

```sh
kubectl create secret generic shannon --from-literal=comfyui-api-key=<key>
```

The chart makes two Secrets of its own and keeps them across upgrades and uninstalls:
`<release>-admin`, with the admin's password and API key, and `<release>-terminal`, with the
shared terminal's key.

## How settings are applied

Much of Open WebUI can only be configured through its API. After every install and upgrade,
Shannon runs short jobs that set the model, search, terminals, tools and images to match your
values, then check they took. A job that fails stays in the namespace with its logs; one that
succeeds removes itself.

```sh
kubectl get jobs
kubectl logs job/shannon-open-webui-config
```
