FROM ghcr.io/open-webui/open-terminal:0.19.0@sha256:7573ee1240e3d175b768beeb5d93cd9448e55a3533739a3f12777d32e7b23fd3

ARG TARGETARCH
ARG GO_VERSION=1.27.3
ARG RUST_VERSION=1.99.1
ARG ZIG_VERSION=0.17.1
ARG GHC_VERSION=9.10.3
ARG CABAL_VERSION=3.16.1.0
ARG KUBECTL_VERSION=v1.35.10
ARG HELM_VERSION=v4.3.1
ARG PROMETHEUS_VERSION=3.15.1
ARG GRAFANACTL_VERSION=0.1.10
ARG TYPESCRIPT_VERSION=7.0.2
ARG TSX_VERSION=4.23.15
ARG YARN_VERSION=1.22.22
ARG PLAYWRIGHT_VERSION=1.64.1
ARG REPORTLAB_VERSION=5.1.0
ARG PYDUB_VERSION=0.25.1
ARG POSTGRES_VERSION=17

ENV PLAYWRIGHT_BROWSERS_PATH=/usr/local/ms-playwright

USER root

RUN install -d -m 0755 /etc/apt/keyrings \
 && curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /etc/apt/keyrings/google-cloud.gpg \
 && echo "deb [signed-by=/etc/apt/keyrings/google-cloud.gpg] https://packages.cloud.google.com/apt cloud-sdk main" > /etc/apt/sources.list.d/google-cloud-sdk.list \
 && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli.gpg \
 && echo "deb [signed-by=/etc/apt/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
 && curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /etc/apt/keyrings/postgresql.gpg \
 && . /etc/os-release \
 && echo "deb [signed-by=/etc/apt/keyrings/postgresql.gpg] https://apt.postgresql.org/pub/repos/apt ${VERSION_CODENAME}-pgdg main" > /etc/apt/sources.list.d/postgresql.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends google-cloud-cli gh libgmp-dev libffi-dev libncurses-dev \
      "postgresql-${POSTGRES_VERSION}" redis-server \
 && rm -rf /var/lib/apt/lists/* \
 && ln -s "/usr/lib/postgresql/${POSTGRES_VERSION}/bin/"* /usr/local/bin/

RUN curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${TARGETARCH}.tar.gz" | tar -C /usr/local -xz \
 && ln -s /usr/local/go/bin/go /usr/local/go/bin/gofmt /usr/local/bin/

RUN export RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo \
 && curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal \
      --default-toolchain "${RUST_VERSION}" --component rustfmt,clippy \
 && ln -s "$(/usr/local/cargo/bin/rustc --print sysroot)"/bin/* /usr/local/bin/ \
 && rm -rf /usr/local/cargo/registry

RUN zig_arch=$([ "$TARGETARCH" = arm64 ] && echo aarch64 || echo x86_64) \
 && mkdir /usr/local/zig \
 && curl -fsSL "https://ziglang.org/download/${ZIG_VERSION}/zig-${zig_arch}-linux-${ZIG_VERSION}.tar.xz" \
      | tar -C /usr/local/zig --strip-components=1 -xJ \
 && ln -s /usr/local/zig/zig /usr/local/bin/zig

RUN export GHCUP_INSTALL_BASE_PREFIX=/usr/local \
      BOOTSTRAP_HASKELL_NONINTERACTIVE=1 BOOTSTRAP_HASKELL_NO_UPGRADE=1 \
      BOOTSTRAP_HASKELL_GHC_VERSION="${GHC_VERSION}" BOOTSTRAP_HASKELL_CABAL_VERSION="${CABAL_VERSION}" \
 && curl -fsSL https://get-ghcup.haskell.org | sh \
 && ln -s /usr/local/.ghcup/bin/ghc /usr/local/.ghcup/bin/ghci /usr/local/.ghcup/bin/runghc \
      /usr/local/.ghcup/bin/cabal /usr/local/bin/ \
 && rm -rf /usr/local/.ghcup/cache /usr/local/.ghcup/tmp /root/.cabal

RUN curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl" -o /usr/local/bin/kubectl \
 && chmod 0755 /usr/local/bin/kubectl \
 && curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-${TARGETARCH}.tar.gz" \
      | tar -C /usr/local/bin --strip-components=1 -xz "linux-${TARGETARCH}/helm" \
 && curl -fsSL "https://github.com/prometheus/prometheus/releases/download/v${PROMETHEUS_VERSION}/prometheus-${PROMETHEUS_VERSION}.linux-${TARGETARCH}.tar.gz" \
      | tar -C /usr/local/bin --strip-components=1 -xz "prometheus-${PROMETHEUS_VERSION}.linux-${TARGETARCH}/promtool" \
 && grafana_arch=$([ "$TARGETARCH" = amd64 ] && echo x86_64 || echo arm64) \
 && curl -fsSL "https://github.com/grafana/grafanactl/releases/download/v${GRAFANACTL_VERSION}/grafanactl_Linux_${grafana_arch}.tar.gz" \
      | tar -C /usr/local/bin -xz grafanactl

RUN npm install -g "typescript@${TYPESCRIPT_VERSION}" "tsx@${TSX_VERSION}" "yarn@${YARN_VERSION}" \
      "@playwright/test@${PLAYWRIGHT_VERSION}" \
 && npx playwright install --with-deps chromium \
 && chmod -R a+rX "${PLAYWRIGHT_BROWSERS_PATH}" \
 && npm cache clean --force

RUN pip install --no-cache-dir "reportlab==${REPORTLAB_VERSION}" "pydub==${PYDUB_VERSION}"

RUN echo 'Defaults env_keep += "PLAYWRIGHT_BROWSERS_PATH DOCKER_HOST"' > /etc/sudoers.d/terminal-env \
 && chmod 0440 /etc/sudoers.d/terminal-env \
 && visudo -cf /etc/sudoers.d/terminal-env

USER user
