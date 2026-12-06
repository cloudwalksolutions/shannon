#!/usr/bin/env bash
# usage: test.sh IMAGE
set -euo pipefail

docker run --rm --user root --env DOCKER_HOST=tcp://docker:2375 --entrypoint bash "$1" -euo pipefail -c '
useradd -m -s /bin/bash probe
chmod 2770 /home/probe
sudo -u probe -- bash -euo pipefail -c "
  cd \$HOME
  go version
  cargo --version
  rustc --version
  zig version
  ghc --version
  cabal --version
  tsc --version
  tsx --version
  yarn --version
  npx playwright --version
  ls \$PLAYWRIGHT_BROWSERS_PATH | grep -q chromium
  kubectl version --client
  helm version --short
  gcloud --version | head -1
  gh --version | head -1
  promtool --version | head -1
  grafanactl --version
  python3 -c \"import reportlab, pydub\"
  docker --version
  docker buildx version
  test \"\$DOCKER_HOST\" = tcp://docker:2375
  pg_ctl --version
  redis-server --version
  initdb -D pg >/dev/null && test -f pg/PG_VERSION

  printf \"package main\nfunc main() { println(\\\"go-ok\\\") }\n\" > main.go && go run main.go
  cargo new -q hello && cargo run -q --manifest-path hello/Cargo.toml
  printf \"main = putStrLn \\\"haskell-ok\\\"\n\" > hello.hs && runghc hello.hs
  printf \"const message: string = \\\"ts-ok\\\"; console.log(message)\n\" > hello.ts && tsx hello.ts
"
'
echo "every tool runs as a fresh account"
