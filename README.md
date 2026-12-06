# Shannon

Your team's AI, running on hardware you own.

This repository is being filled in piece by piece. What is here today:

| Path | What it is |
|---|---|
| `images/github-proxy` | Lets each developer use GitHub from Shannon as themselves |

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
