#!/bin/sh
# Checks an image: tests/image.sh <image>
# Tools work for any user; -hooks run offline; -browser opens a page.
set -eu

image=$1

echo "Tools, as a user with no account"
docker run --rm --user 12345:0 "$image" sh -c \
  'git --version && uv --version && just --version && prek --version'

if docker run --rm "$image" sh -c 'command -v node' >/dev/null; then
  echo "Node.js and npm, as a user with no account"
  docker run --rm --user 12345:0 "$image" sh -c \
    'node --version && npm --version && npx --version'
fi

if docker run --rm "$image" sh -c 'command -v cargo' >/dev/null; then
  echo "Rust and its tools on a new project, as a user with no account"
  docker run --rm --user 12345:0 --env HOME=/tmp "$image" sh -c '
    cargo --version && cargo deny --version \
    && cargo new --quiet --lib /tmp/sample && cd /tmp/sample \
    && cargo add --quiet cfg-if && cargo fmt --check \
    && cargo clippy --quiet -- --deny warnings && cargo llvm-cov --quiet'
fi

if docker run --rm "$image" sh -c 'command -v go' >/dev/null; then
  echo "Go and its tools on a new module, as a user with no account"
  docker run --rm --user 12345:0 --env HOME=/tmp "$image" sh -c '
    go version && govulncheck -version \
    && mkdir /tmp/sample && cd /tmp/sample \
    && go mod init example.com/sample 2>/dev/null \
    && printf "package sample\n\nimport \"github.com/google/uuid\"\n\nfunc ID() string { return uuid.NewString() }\n" > sample.go \
    && printf "package sample\n\nimport \"testing\"\n\nfunc TestID(t *testing.T) {\n\tif ID() == \"\" {\n\t\tt.Fail()\n\t}\n}\n" > sample_test.go \
    && go mod tidy && test -z "$(gofmt -l .)" \
    && golangci-lint run && go test -cover ./... | grep "coverage: 100.0%"'
fi

if docker run --rm "$image" sh -c 'command -v mysql_config' >/dev/null; then
  echo "Database drivers built from source, as a user with no account"
  docker run --rm --user 12345:0 --env HOME=/tmp "$image" sh -c '
    uv run --quiet --no-project --no-binary-package mysqlclient \
      --no-binary-package psycopg2 --with mysqlclient --with psycopg2 \
      python -c "import MySQLdb, psycopg2; print(\"ok\")"'
fi

# The hooks on tests/project, whose files they all accept
# shellcheck disable=SC2016
hooks='cp -r /project /tmp/project \
  && cp /usr/local/share/debian-build/.pre-commit-config.yaml /tmp/project \
  && cd /tmp/project \
  && git init -q \
  && git add -A \
  && prek install-hooks \
  && prek run --files $(git ls-files | grep -v pre-commit-config)'

if docker run --rm "$image" test -f /usr/local/share/debian-build/.pre-commit-config.yaml; then
  for user in '' '--env HOME=/github/home' '--user 12345:0'; do
    echo "Hooks, offline, ${user:-as root}"
    # shellcheck disable=SC2086
    docker run --rm --network none $user --volume "$PWD/tests/project:/project:ro" \
      "$image" sh -c "$hooks"
  done
fi

if docker run --rm "$image" sh -c 'test -n "${PLAYWRIGHT_BROWSERS_PATH:-}"'; then
  version=$(docker run --rm "$image" sh -c 'ls "$PLAYWRIGHT_BROWSERS_PATH"')
  echo "Chromium at \$CHROME_PATH, as a user with no account"
  docker run --rm --user 12345:0 "$image" sh -c '"$CHROME_PATH" --version'
  if docker run --rm "$image" sh -c 'command -v node' >/dev/null; then
    echo "Lighthouse CI, as a user with no account"
    docker run --rm --user 12345:0 --env HOME=/tmp "$image" lhci --version
  fi
  echo "Chromium, as a user with no account ($version)"
  docker run --rm --user 12345:0 --env HOME=/tmp "$image" sh -c '
    uv run --quiet --no-project --with playwright python -c "
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    page = p.chromium.launch().new_page()
    page.set_content(\"<p>ok</p>\")
    print(page.text_content(\"p\"))
"'
  if docker run --rm "$image" sh -c 'command -v node' >/dev/null; then
    echo "Chromium with Node's Playwright, as a user with no account"
    docker run --rm --user 12345:0 --env HOME=/tmp --workdir /tmp "$image" sh -c '
      npm install --silent --no-save playwright && node -e "
const { chromium } = require(\"playwright\");
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.setContent(\"<p>ok</p>\");
  console.log(await page.textContent(\"p\"));
  await browser.close();
})();
"'
  fi
fi
