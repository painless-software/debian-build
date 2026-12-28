# Build images: a stack (django, php, node, go, rust) and its variants (hooks,
# browser), built together by docker-bake.hcl
ARG DEBIAN_TAG=trixie
ARG NODE=24
ARG STACK=django

FROM node:${NODE}-${DEBIAN_TAG} AS nodejs

FROM debian:${DEBIAN_TAG} AS base

RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
  build-essential \
  ca-certificates \
  curl \
  git \
  gnupg \
  openssh-client \
  python3-dev \
  python3-venv \
 && rm -rf /var/lib/apt/lists/*

# As uv's documentation recommends
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

# just from PyPI: Debian has none for bookworm, an older one for trixie
RUN python3 -m venv /opt/venv \
 && /opt/venv/bin/pip install --quiet --no-cache-dir prek rust-just
ENV PATH=/opt/venv/bin:$PATH

FROM base AS django

RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
  default-libmysqlclient-dev \
  default-mysql-client \
  gettext \
  libatomic1 \
  libpq-dev \
  pkg-config \
  postgresql-client \
  redis-server \
  redis-tools \
 && rm -rf /var/lib/apt/lists/*

RUN pip install --quiet --no-cache-dir \
  'coverage[toml]' \
  tox

FROM base AS php

RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
  php-cli \
  php-curl \
  php-mbstring \
  php-pcov \
  php-sqlite3 \
  php-xml \
  php-zip \
  unzip \
 && rm -rf /var/lib/apt/lists/*

# As Composer's documentation recommends
COPY --from=composer/composer:2-bin /composer /usr/local/bin/composer

FROM base AS node

# Node.js and npm from Node's official image
COPY --from=nodejs /usr/local/bin/node /usr/local/bin/
COPY --from=nodejs /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

# Silent during installs: CI jobs run `npm audit` on their own
ENV npm_config_audit=false \
    npm_config_fund=false

# Rust from its official image, with the tools its CI jobs need, from their
# projects' releases; prepared here, as changing files in the image doubles them
FROM base AS rustup

COPY --from=rust:slim /usr/local/rustup /usr/local/rustup
COPY --from=rust:slim /usr/local/cargo /usr/local/cargo
ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:$PATH
RUN rustup component add clippy llvm-tools rustfmt
# llvm-tools brings a second copy of the compiler's LLVM, 200 MB
RUN cd "$RUSTUP_HOME"/toolchains/*/lib \
 && for copy in rustlib/*/lib/libLLVM.so.*; do \
  cmp "$copy" "${copy##*/}" && ln -sfr "${copy##*/}" "$copy"; done
RUN arch=$(uname -m)-unknown-linux-musl \
 && deny=$(cargo info --quiet cargo-deny | sed -n 's/^version: \([^ ]*\).*/\1/p') \
 && curl -fsSL "https://github.com/EmbarkStudios/cargo-deny/releases/download/$deny/cargo-deny-$deny-$arch.tar.gz" \
  | tar -xzo -C "$CARGO_HOME/bin" --strip-components=1 --wildcards '*/cargo-deny' \
 && curl -fsSL "https://github.com/taiki-e/cargo-llvm-cov/releases/latest/download/cargo-llvm-cov-$arch.tar.gz" \
  | tar -xzo -C "$CARGO_HOME/bin" cargo-llvm-cov \
 && rm -rf "$CARGO_HOME"/registry "$CARGO_HOME"/.*cache* "$RUSTUP_HOME"/downloads/* "$RUSTUP_HOME"/tmp/* \
 && chmod -R a+w "$RUSTUP_HOME" "$CARGO_HOME"

FROM base AS rust

COPY --from=rustup /usr/local/rustup /usr/local/rustup
COPY --from=rustup /usr/local/cargo /usr/local/cargo
ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:$PATH
# The folders themselves, whose permissions COPY doesn't keep
RUN chmod a+w "$RUSTUP_HOME" "$CARGO_HOME"

# Go from its official image, with the tools its CI jobs need; modules and
# toolchains that projects ask for go to GOPATH, which any user can write to
FROM base AS go

COPY --from=golang:latest /usr/local/go /usr/local/go
ENV GOPATH=/go \
    PATH=/go/bin:/usr/local/go/bin:$PATH
RUN arch=$(dpkg --print-architecture) \
 && lint=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/golangci/golangci-lint/releases/latest) \
 && lint=${lint##*/v} \
 && curl -fsSL "https://github.com/golangci/golangci-lint/releases/download/v$lint/golangci-lint-$lint-linux-$arch.tar.gz" \
  | tar -xzo -C /usr/local/bin --strip-components=1 --wildcards '*/golangci-lint' \
 && GOBIN=/usr/local/bin go install golang.org/x/vuln/cmd/govulncheck@latest \
 && rm -rf "$GOPATH" /root/.cache \
 && mkdir -m 1777 "$GOPATH"

# For any user in group 0 and any HOME; without download caches, Go, which
# built hooks don't need, and Node.js's C headers
FROM ${STACK} AS hooks

ENV PREK_HOME=/opt/prek
COPY hooks/pre-commit-config.yaml /usr/local/share/debian-build/.pre-commit-config.yaml
RUN cd /usr/local/share/debian-build \
 && git init -q \
 && prek autoupdate \
 && prek install-hooks \
 && rm -rf .git /root/.cache /root/.npm /root/go "${GOPATH:-/root/go}/pkg" \
  "$PREK_HOME/cache" "$PREK_HOME/scratch" "$PREK_HOME/prek.log" "$PREK_HOME/tools/go" \
  "$PREK_HOME"/tools/node/*/include \
 && chgrp -R 0 "$PREK_HOME" \
 && chmod -R g=u "$PREK_HOME"

# Playwright's headless Chromium, where Playwright looks for it, and at a path
# without its build number for other tools, such as Lighthouse (CHROME_PATH)
FROM ${STACK} AS browser

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    CHROME_PATH=/usr/local/bin/chrome-headless-shell
RUN uvx --no-cache --from playwright playwright install --with-deps --only-shell chromium \
 && ln -s "$(find "$PLAYWRIGHT_BROWSERS_PATH" -type f -name chrome-headless-shell)" "$CHROME_PATH" \
 && rm -rf /var/lib/apt/lists/* \
 && chgrp -R 0 "$PLAYWRIGHT_BROWSERS_PATH" \
 && chmod -R g=u "$PLAYWRIGHT_BROWSERS_PATH"

# Lighthouse CI, where there is Node.js
RUN if command -v npm >/dev/null; then \
  npm install --global @lhci/cli && npm cache clean --force; fi
