# Build images: a stack (django, php) and its variants (hooks, browser), built
# together by docker-bake.hcl
ARG DEBIAN_TAG=trixie
ARG STACK=django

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
  gettext \
  libatomic1 \
  libpq-dev \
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

# For any user in group 0 and any HOME; without download caches, Go, which
# built hooks don't need, and Node.js's C headers
FROM ${STACK} AS hooks

ENV PREK_HOME=/opt/prek
COPY hooks/pre-commit-config.yaml /usr/local/share/debian-build/.pre-commit-config.yaml
RUN cd /usr/local/share/debian-build \
 && git init -q \
 && prek autoupdate \
 && prek install-hooks \
 && rm -rf .git /root/.cache /root/.npm /root/go "$PREK_HOME/cache" \
  "$PREK_HOME/scratch" "$PREK_HOME/prek.log" "$PREK_HOME/tools/go" \
  "$PREK_HOME"/tools/node/*/include \
 && chgrp -R 0 "$PREK_HOME" \
 && chmod -R g=u "$PREK_HOME"

# Playwright's headless Chromium, where Playwright looks for it
FROM ${STACK} AS browser

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
RUN uvx --no-cache --from playwright playwright install --with-deps --only-shell chromium \
 && rm -rf /var/lib/apt/lists/* \
 && chgrp -R 0 "$PLAYWRIGHT_BROWSERS_PATH" \
 && chmod -R g=u "$PLAYWRIGHT_BROWSERS_PATH"
