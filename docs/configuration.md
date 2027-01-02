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
  --version 0.2.12 -f values.yaml
```

## Open WebUI

Everything under `open-webui:` goes to the
[Open WebUI chart](https://github.com/open-webui/helm-charts) Shannon installs as a dependency.
The ones most installs set:

| Setting | What it does |
|---|---|
| `open-webui.openaiBaseApiUrl` | Your model server's OpenAI-compatible address, ending in `/v1` |
| `llm.apiKey` | That server's API key, which Shannon keeps in a Secret |
| `open-webui.openaiApiKeyExistingSecret`, `...SecretKey` | A Secret and key of your own holding that key, in place of `llm.apiKey` |
| `open-webui.ingress` | `enabled`, `class`, `host`, `tls` and `annotations` for serving Shannon at a hostname |
| `open-webui.persistence.size` | The size of the volume chats and files are kept on |
| `open-webui.extraEnvVars` | Any Open WebUI environment variable, such as `DATABASE_URL` for Postgres. The chart's own list lets the admin key call the API and ends an answer after 50 rounds of tool calls; a list of yours replaces it, so repeat those two |
| `open-webui.image.tag` | The Open WebUI release. The chart pins the one its setup is written for, and needs 0.14 or later |

## Shannon's own settings

| Setting | Default | What it does |
|---|---|---|
| `admin.create` | `true` | Creates the first admin and its API key. Turn off over an Open WebUI that already has an admin, and name its key with `openWebui.apiKeyKey` |
| `admin.name`, `admin.email` | `Admin`, `admin@shannon.local` | Who that admin is |
| `openWebui.model` | Shannon | The model people see: `id`, `name`, `base_model_id`, `meta`, `params` |
| `openWebui.defaultUserRole` | `pending` | `pending` makes a new account wait for the admin; `user` lets it straight in |
| `openWebui.webSearch` | set for the chart's SearXNG | Open WebUI's web search settings |
| `openWebui.chatConfig` | tool search on, no tool offered directly | Open WebUI's chat settings. By default the model finds every tool by searching, which keeps a model from confusing tools with similar names |
| `openWebui.loadFoundTools` | `true` | With tool search on, a tool the model has found is offered to it by name from then on, so it calls the tool instead of searching for it again. Open WebUI's `call_tool` wrapper is no longer offered: it takes a tool's arguments as JSON inside a string, which the model gets wrong for anything with quotes in it |
| `openWebui.defaults` | Shannon as the default model | Open WebUI's model defaults. The built-in tools that edit tools, models and automations, search people and channels, and read Open WebUI's own calendar are off for every model |
| `openWebui.prompts` | none | Slash commands everyone gets |
| `searxng.enabled` | `true` | Installs a private search engine and points web search at it |
| `terminal.enabled`, `terminal.image` | `true`, Shannon's image | The shared terminal that runs code |
| `comfyui.url`, `apiKey`, `mcpKey` | off | Image generation and ComfyUI's tools. `apiKeyKey` and `mcpKeyKey` name entries in your Secret instead |
| `toolServers.atlassian.enabled` | `false` | Jira and Confluence, each person signed in as themselves |
| `toolServers.flowsavvy.enabled` | `false` | FlowSavvy tasks and schedule, likewise |
| `toolServers.googleCalendar.enabled`, `clientId`, `clientSecret` | `false` | Google Calendar, through a Google OAuth client of your own. `clientSecretKey` names an entry in your Secret instead |
| `toolServers.connections` | none | Any other MCP or OpenAPI tool server |
| `services` | none | Extra containers to run beside Shannon, such as an MCP server |
| `terminals.connections` | none | Terminals you run yourself |
| `knowledge` | off | Knowledge bases synced from Confluence, Docmost, Jira and repositories. Each of `knowledge.projects.list` gets a model of its own |
| `openWebui.projectMeta` | none | Settings every project's model shares. Its `suggestion_prompts` are written once and filled in per project: `{{ .name }}`, `{{ .key }}` and `{{ .repos }}`; a suggestion that comes out empty is left out |
| `githubAppClientId` | off | The GitHub sign-in, with a GitHub App of your own |
| `groups` | none | Groups to create, by email domain, for sharing models, tools and knowledge. The first is yours; a new chat for anyone in another group whose domain owns exactly one project opens on that project's model |
| `branding.enabled`, `branding.name`, `branding.logo` | off, `Shannon`, Shannon's mark | Your name and logo in place of Open WebUI's. See [Branding](#branding) |
| `secretKeys` | none | The keys your Secret holds; a setting that names a missing one fails the install, not the pod |
| `networkPolicies.cilium` | `false` | Adds Cilium network policies, on a cluster that runs Cilium |
| `developerListCallers` | none | Under those policies, pods besides developers' terminals that may read the GitHub sign-in's list of developers, each as a set of pod labels |
| `images.curlJq` | Shannon's image | The image Shannon's setup jobs run |

## Branding

`branding.enabled` puts your name and logo in place of Open WebUI's: the browser tab, the sidebar,
the sign-in page, the app icon, and the picture on a new chat. `branding.name` is the name, and
`branding.logo` is the logo: one square PNG, base64-encoded, transparent where it should show the
page behind it, at least 512 pixels across. Line breaks in it are ignored, so it can be wrapped
with `base64 -b 76 logo.png`. Without one, it is Shannon's mark. Open WebUI's license allows
this only when no more than 50 people have access in any 30 days, or with Open WebUI's written
permission or an enterprise license. Above that, turn it off. Turning it off is that one value:
the next upgrade restores Open WebUI's own name and logos.

What stays Open WebUI's:
- The name reads "Shannon (Open WebUI)", because Open WebUI always adds its own name to a custom
  one.
- Browser notifications, the first-run screen and Settings → About keep "Open WebUI", because
  those are built into its pages.

The chart sets `open-webui.command`, `open-webui.volumes` and `open-webui.volumeMounts.container`
to do this. An install that sets any of them itself replaces the chart's, and branding stops
applying.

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
