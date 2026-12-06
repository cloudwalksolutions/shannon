# Shannon

Your team's AI, running on hardware you own.

Shannon is an assistant a whole team shares: it chats on your own model, searches the web, runs
code and draws, all inside your network. What is in this repository:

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

That one command gives you the chat with a model named Shannon, web search through a private
SearXNG, a terminal that runs code, and an admin account. The guide at
[shannon.money](https://shannon.money/docs/install/) takes it from there, and is written in
this repository:

- [Install](docs/install.md): what you need, signing in, letting your team in, upgrading.
- [Features](docs/features.md): web search, the terminal, image generation with ComfyUI, GitHub
  as yourself, knowledge bases.
- [Configuration](docs/configuration.md): every setting, and how Shannon applies them.

The charts are plain Helm and know nothing of the tool that deploys them: what Shannon sets up
through Open WebUI's API runs as Helm hooks, after each install and upgrade.

## Working on it

`AGENTS.md` has the gates and the rules for a change. The site at shannon.money is `site/`,
built from `docs/` and deployed from `main`.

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
