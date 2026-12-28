# AGENTS.md

Guidance for coding agents working in this repository. `CLAUDE.md` imports this file; edit here only.

## What this is

Shannon: Open WebUI set up as a team's own assistant, against an OpenAI-compatible server the
team runs. The repository publishes Helm charts and the images they run. `README.md` says what
each chart and image does and how to install it; read it first.

This repository is public. Nothing private goes into it, in code, tests, commits, pull request
text or issues: no real hostnames, people, organizations, tokens or App ids. Tests and examples
use made-up names (`acme`, `example.io`, `ada`).

## Gates

Run each as its own command and read its result before the next.

```sh
charts/test.sh                              # every chart's unit tests; offline, seconds
e2e/install.sh                              # a real install on a throwaway k3d cluster; ~4 minutes
(cd images/github-proxy && go test -race ./...)
yarn --cwd site lint                        # the site at shannon.money
yarn --cwd site build                       # its static export, into site/out
make clean                                  # removes what all of these leave on this machine
```

The site is Next.js with plain SCSS, built with yarn, never npm. It has no browser tests: look
at a change with `yarn --cwd site dev` before opening its pull request. Its colors and type
live in `site/styles/_variables.scss`; a merge to `main` deploys it.

`e2e/install.sh` is expensive. Run it once a change is believed finished, not while iterating:
drive the change with `charts/test.sh` and the script tests under `charts/*/tests/`, and check
anything a stand-in server must answer on its own before a full run.

`images/open-terminal` is 3 GB; its test runs in CI. Build it locally only to change it.

Which tool the model reaches for cannot be a test: it takes a real model, and the answer varies
from try to try. It is QA'd with the `live-qa` skill, on a local install against a model of your
own, before a change to which tools a model is offered, the system prompt or the model's settings.

## How to work here

- **Test first, one at a time.** Write one failing test, run it, read why it fails, then write
  the least code that passes it. A chart behavior is a `helm unittest` case under
  `charts/<chart>/tests/`; logic the chart ships as a script is a `tests/*.sh` beside it that
  runs the script against a stand-in `curl`; what only a running install can show is a check in
  `e2e/install.sh`.
- **Tests describe behavior, not template internals.** Tooling around the tests (`make clean`,
  the stand-ins) gets no tests of its own.
- **A plain `helm install` must keep working.** Anything a default install does not need is off
  until its own setting turns it on, and `charts/shannon/tests/defaults_test.yaml` is where a
  default is pinned.
- **The charts know nothing of what deploys them.** Setup that goes through Open WebUI's API
  runs as Helm hooks. `charts/shannon/tests/deploy-tool.sh` fails if a render names ArgoCD.
- **An install that sets everything must not change by accident.**
  `charts/shannon/tests/fixtures/shannon.yaml` is such an install. When a change adds a default,
  render that fixture before and after and compare; turn the new default off in the fixture if
  it would otherwise change the render.
- **No comments that explain code.** Put intent in names and tests, and the why in the commit.
- **Images are pinned by digest**, in chart defaults and in tests.

## Releases

A tag `v<version>` on `main` publishes every chart at that version
(`.github/workflows/charts-release.yaml`). Images publish from `main` when their folder changes,
tagged with the commit. A chart default that names one of this repository's images is moved to
the new digest in its own pull request, after the publish succeeds. Tagging is the maintainer's
call: ask before pushing a tag.

## Live QA of a chart change

1. `e2e/install.sh` passes.
2. For anything a person would see, install on a cluster of your own and look:

   ```sh
   helm dependency build charts/shannon
   helm install shannon charts/shannon --set open-webui.openaiBaseApiUrl=<server>/v1 --wait --timeout 15m
   kubectl port-forward svc/shannon-open-webui 8080:80
   ```

   Sign in as the admin (`README.md` says where the password is), send a chat, and try the
   feature the change touches.
3. An upgrade matters as much as an install: `helm upgrade` over the previous release and check
   that chats, the admin key and the terminals are still there.

## Deferred work

`specs/` is the queue: one file per piece of work that was decided but not done, removed in the
pull request that finishes it. Work that can be done now is done, not written down.
