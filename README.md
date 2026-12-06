# Shannon

Your team's AI, running on hardware you own.

This repository is being filled in piece by piece. What is here today:

| Path | What it is |
|---|---|
| `images/github-proxy` | Lets each developer use GitHub from Shannon as themselves |
| `images/open-terminal` | The terminal Shannon runs code in, with the toolchains a developer expects |
| `images/curl-jq` | `curl` and `jq`, for the jobs that set Open WebUI up through its API |
| `charts/shannon` | Open WebUI, plus what Shannon adds to it: its settings, tools, terminals, knowledge and GitHub sign-in |
| `charts/searxng` | SearXNG, the search engine Shannon's web search calls, reachable inside the cluster only |
| `charts/shannon-terminal` | One developer's own terminal, acting on GitHub as them |

## The charts

A tag `v<version>` publishes every chart at that version to
`oci://ghcr.io/cloudwalksolutions/charts/<chart>`:

```sh
helm install shannon oci://ghcr.io/cloudwalksolutions/charts/shannon --version <version> \
  --set open-webui.openaiBaseApiUrl=<your server>/v1
```

`charts/shannon` installs Open WebUI as a dependency, configured
under the `open-webui:` key, with its own Ollama and Pipelines off: the models are served by an
OpenAI-compatible server you point it at. With no values it installs Open WebUI, named for the
release, creates its first admin, and sets up a model named Shannon on the first model your
server serves (`openWebui.model.base_model_id` names another). New accounts wait for the admin
to approve them unless `openWebui.defaultUserRole` says otherwise. Everything else Shannon adds
turns on with its own
setting and, for now, takes what it needs as plain values (who the groups are, which header
carries a person's email). `networkPolicies.cilium: true` adds its Cilium policies, on a
cluster that runs Cilium.

The charts are plain Helm and know nothing of the tool that deploys them: what Shannon sets up
through Open WebUI's API runs as Helm hooks, after each install and upgrade. Under those Cilium
policies only developers' terminals may read the GitHub sign-in's list of developers;
`developerListCallers` names any other pods that may, each as a set of pod labels.

The admin signs in as `admin.email` (`admin@shannon.local` unless you set it) with the password
the chart generated:

```sh
kubectl get secret <release>-admin -o jsonpath='{.data.password}' | base64 -d
```

The same Secret holds that admin's API key, `api-key`, which Shannon's own setup uses. An
install over an Open WebUI that already has an admin sets `admin.create: false`.

Everyone gets a terminal to run code in: the chart runs `images/open-terminal` beside Open
WebUI, generates its key into the Secret `<release>-terminal`, and registers it, with an
account in it for each person. `terminal.image` names another image, such as the smaller
[open-terminal](https://github.com/open-webui/open-terminal) it is built from (ours is 3.3 GB).
`terminal.enabled: false` leaves it out, for an install that declares its own under `services`
and `terminals`.

The chart pins the Open WebUI release its setup is written for, under `open-webui.image.tag`.

Web search is on, through a [SearXNG](https://docs.searxng.org) the chart installs beside Open
WebUI from `charts/searxng`. To use a search engine you already run, set
`searxng.enabled: false` and put Open WebUI's web search settings under `openWebui.webSearch`.

Image generation turns on when you name a [ComfyUI](https://www.comfy.org) that also serves
its tools over MCP, as [llm-server](https://github.com/cloudwalksolutions/llm-server)'s does:

```yaml
comfyui:
  url: https://comfyui.example
  apiKeyKey: comfyui-api-key
  mcpKeyKey: comfyui-mcp-key
```

The two keys name entries in a Secret called after the release, which you create. Shannon then
draws with ComfyUI from the chat and can call its tools. The workflow it sends is for Z-Image
Turbo; `comfyui.model`, `workflow`, `nodes`, `size` and `steps` change it for another model.

```sh
charts/test.sh
```

needs `helm` and its [unittest plugin](https://github.com/helm-unittest/helm-unittest).

```sh
e2e/install.sh
```

installs the chart on a throwaway [k3d](https://k3d.io) cluster against a stand-in LLM server,
and deletes the cluster when it is done. It needs `docker`, `k3d`, `kubectl`, `helm`, `curl`
and `jq`, and leaves your kubeconfig alone. A run that is killed cannot clean up after itself;
the next run removes what it left, and so does

```sh
make clean
```

which removes everything the tests here put on a machine: clusters and volumes named for an
install test that is no longer running, the `shannon-terminal` image built below, and the chart
dependencies `charts/test.sh` downloads.

## `images/open-terminal`

Open Terminal's image with Go, Rust, Zig, Haskell, TypeScript, Playwright with Chromium, kubectl,
Helm, the Google Cloud and GitHub CLIs, PostgreSQL and Redis added. Every version is an `ARG` at
the top of the `Dockerfile`. Each person gets their own account inside the terminal, so
`test.sh` proves every tool runs as an account created after the image was built:

```sh
docker build -t shannon-terminal images/open-terminal
images/open-terminal/test.sh shannon-terminal
```

## `images/github-proxy`

One image, two modes.

`github-proxy signin` serves a page at `/github` where a developer connects their own GitHub
account through a GitHub App, and stores their token in a Kubernetes Secret. It trusts the email
in the request header named by `EMAIL_HEADER`, so it must sit behind something that sets that
header and strips whatever a client sent.

| Setting | |
|---|---|
| `EMAIL_HEADER` | the request header that carries the signed-in person's email |
| `BASE_URL` | the public URL the page is served under |
| `DEVELOPERS_FILE` | a JSON list of `{name, email, github}`: who may connect, and as which GitHub login |
| `GITHUB_APP_CLIENT_ID`, `GITHUB_APP_CLIENT_SECRET` | the GitHub App's OAuth credentials |
| `SECRET_PREFIX` | prefix of each developer's Secret; `shannon-github-user-` by default |

`github-proxy sidecar` runs beside one developer's terminal and adds their token to its requests
to GitHub, so the token never enters the terminal.

| Setting | |
|---|---|
| `DEVELOPER` | the developer's name on the list |
| `SIGNIN_URL` | where the sign-in service answers inside the cluster |
| `BASE_URL` | the public URL of the sign-in page, shown when there is no token yet |
| `SECRET_DIR` | where the developer's Secret is mounted; `/var/run/github-user` by default |

```sh
cd images/github-proxy && go test -race ./...
```

## License

Apache-2.0. See [LICENSE](LICENSE).
