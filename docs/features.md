---
title: Features
description: What Shannon adds to a chat on your own model, and the setting that turns each feature on, off or toward a service you already run.
order: 2
---

# Features

A plain install gives you the first three. The rest turn on with a setting each.

## The Shannon model

Shannon appears in the model list as one model, named Shannon, on top of a model your server
serves. It is the default and is pinned for everyone.

```yaml
openWebui:
  model:
    id: shannon
    name: Shannon
    base_model_id: your-model-name
```

Leave `base_model_id` out and Shannon takes the first model your server lists.

## Web search

On by default. The chart installs [SearXNG](https://docs.searxng.org) beside Shannon, reachable
only inside the cluster, and points web search at it. No search API key is involved.

To use a search engine you already run:

```yaml
searxng:
  enabled: false
openWebui:
  webSearch:
    ENABLE_WEB_SEARCH: true
    WEB_SEARCH_ENGINE: searxng
    SEARXNG_QUERY_URL: http://searxng.example.svc:8080/search?q=<query>
```

## A terminal that runs code

On by default. Everyone shares one terminal, with an account of their own inside it, and the
Shannon model opens with it already chosen. It carries Python, Node with TypeScript, Go, Rust,
Zig, Haskell, Playwright with Chromium, `kubectl`, `helm`, PostgreSQL and Redis.

```yaml
terminal:
  enabled: true
  image: ghcr.io/open-webui/open-terminal:0.18.6
```

`terminal.image` names another image, such as the much smaller upstream one above.
`terminal.enabled: false` leaves the terminal out.

## Image generation

Name a [ComfyUI](https://www.comfy.org) that also serves its tools over MCP, as
[llm-server](https://github.com/cloudwalksolutions/llm-server)'s does, and Shannon draws from
the chat and can call ComfyUI's tools:

```yaml
comfyui:
  url: https://comfyui.example.io
  apiKey: <key>
  mcpKey: <key>
```

To keep the keys out of your values, set `apiKeyKey` and `mcpKeyKey` instead: each names an entry
in a Secret called after the release, which you create:

```sh
kubectl create secret generic shannon \
  --from-literal=comfyui-api-key=<key> --from-literal=comfyui-mcp-key=<key>
```

The workflow Shannon sends is for Z-Image Turbo. `comfyui.model`, `workflow`, `nodes`, `size`
and `steps` change it for another model.

## GitHub as yourself

With a GitHub App of your own, each developer connects their GitHub account at
`https://<your host>/github` and gets a terminal of their own that clones, pushes and opens
pull requests as them. Their token stays in a sidecar; the terminal never holds it.

This needs more than one setting: the App's client id (`githubAppClientId`), its credentials
in the release's Secret, a header that carries each person's verified email (`emailHeader`),
and the `shannon-terminal` chart installed once per developer. The
[repository's README](https://github.com/cloudwalksolutions/shannon#imagesgithub-proxy) lists
what each part reads.

## Knowledge bases

Shannon keeps knowledge bases in sync from Confluence, Docmost, Jira and the docs in your repositories,
and can give each project a model of its own that knows them:

```yaml
knowledge:
  interval: 1h
  bases:
    - name: Handbook
      everyone: true
      sources:
        - name: confluence-handbook
          source: confluence:HB
```

Credentials for each source come from the release's Secret, named under
`knowledge.oikb.secretEnv`.

### Docmost

A Docmost wiki syncs through an account of its own, since Docmost's community edition has no
API keys. Shannon signs in as that account and reads every space the account is a member of:

```yaml
knowledge:
  docmost:
    url: https://wiki.example
    secretEnv:
      DOCMOST_EMAIL: wiki-reader-email
      DOCMOST_PASSWORD: wiki-reader-password
  bases:
    - name: Handbook
      everyone: true
      sources:
        - name: handbook
          source: docmost:public
    - name: Team notes
      sources:
        - name: team-notes
          source: docmost:private
```

`docmost:public` is every space published to the web, and `docmost:private` every other space
the account is in. Reader on a space is enough. What reaches a knowledge base is decided in
Docmost, by which spaces the account is added to, so adding a space needs no change here.

The account must be in at least one published space. Without one the export stops, so that
unpublishing a space by mistake cannot quietly empty the public knowledge base.

## More tools

Three tool servers many teams use are a switch each. Every person signs in to them as themselves,
from the chat's tool menu:

```yaml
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

Google Calendar needs an OAuth client of your own, whose redirect URI is
`https://<your host>/oauth/clients/mcp:google-calendar/callback`. `clientSecretKey` in place of
`clientSecret` names an entry in the release's Secret, to keep the secret out of your values.

Any other MCP or OpenAPI tool server joins Shannon under `toolServers.connections`, and any
container your tools need runs beside it under `services`. See
[Configuration](/docs/configuration/).

A server that registers clients on its own needs only `auth_type: oauth_2.1`. One that doesn't
takes `oauth_2.1_static` and the OAuth client you made for it, read from the release's Secret:

```yaml
toolServers:
  secretEnv:
    ORDERS_CLIENT_ID: orders-client-id
    ORDERS_CLIENT_SECRET: orders-client-secret
  connections:
    - url: https://orders.example.io
      path: /mcp
      type: mcp
      auth_type: oauth_2.1_static
      everyone: true
      info:
        id: orders
        name: Orders
        oauth_client_id: "@@ORDERS_CLIENT_ID@@"
        oauth_client_secret: "@@ORDERS_CLIENT_SECRET@@"
```

The client's redirect URI is `https://<your host>/oauth/clients/mcp:<info.id>/callback`.
