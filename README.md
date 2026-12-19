# debian-build

Debian build images for CI jobs, with common tools preinstalled. They work
out of the box on GitHub Actions, GitLab CI and locally, as any user. They
are rebuilt daily, and compressed with [zstd][zstd] (Docker 23 or newer).

```sh
docker pull ghcr.io/painless-software/debian-build-django:trixie-slim
```

## Images

All images have Git, build tools, Python with [uv][uv], [just][just] and
[prek][prek].

- **`ghcr.io/painless-software/debian-build-django`**: PostgreSQL and
  MariaDB/MySQL clients, with the headers that build psycopg2 and
  mysqlclient, Redis, gettext, [tox][tox], [coverage][coverage].
- **`ghcr.io/painless-software/debian-build-php`**: Debian's PHP with pcov,
  SQLite and common extensions, [Composer][composer].
- **`ghcr.io/painless-software/debian-build-node22`**, **`-node24`**,
  **`-node26`**: [Node.js][node] of that major version with npm, from Node's
  official image. npm neither audits during installs nor asks for funding.

## Tags

- **`bookworm`, `trixie`**, each also **`-slim`**, Debian's slim image, about
  100 MB smaller (without documentation, man pages and translations).
- **`-hooks`**: with the environments of the hooks in
  [`hooks/pre-commit-config.yaml`](hooks/pre-commit-config.yaml), for lint
  jobs. prek uses them for the revisions a project pins, and installs others.
- **`-browser`**: with Playwright's Chromium, for browser tests.
  `playwright install --with-deps --only-shell chromium` finds it, and other
  tools, such as Lighthouse, at `$CHROME_PATH`. The Node.js images also have
  [Lighthouse CI][lhci] (`lhci`).

## Development

```sh
STACK=django DEBIAN=trixie-slim docker buildx bake --load
STACK=node24 DEBIAN=trixie-slim docker buildx bake --load
tests/image.sh ghcr.io/painless-software/debian-build-django:trixie-slim-hooks
```

[composer]: https://getcomposer.org/
[coverage]: https://coverage.readthedocs.io/
[just]: https://just.systems/
[lhci]: https://github.com/GoogleChrome/lighthouse-ci
[node]: https://nodejs.org/
[prek]: https://prek.j178.dev/
[tox]: https://tox.wiki/
[uv]: https://docs.astral.sh/uv/
[zstd]: https://facebook.github.io/zstd/
