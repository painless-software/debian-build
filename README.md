# debian-build

Debian build images for CI jobs, with common tools preinstalled. They work
out of the box on GitHub Actions, GitLab CI and locally, as any user. They
are rebuilt daily, and compressed with [zstd][zstd] (Docker 23 or newer).

```sh
docker pull ghcr.io/painless-software/debian-build-django:trixie-slim
```

## Images

`ghcr.io/painless-software/debian-build-<stack>:<tag>`

| `django` |  `php`   | `node22`<br>`node24`<br>`node26` | Included in every tag                                                                |
|:--------:|:--------:|:--------:|--------------------------------------------------------------------------------------|
|    ✓     |    ✓     |    ✓     | Git, build tools, Python with [uv][uv], [just][just], [prek][prek]                   |
|          |    ✓     |          | Debian's PHP with pcov, [SQLite][sqlite] and common extensions, [Composer][composer] |
|          |          |    ✓     | [Node.js][node] of that major version with npm, from Node's official image           |
|    ✓     |          |          | [PostgreSQL][postgresql] client, with the headers that build psycopg2                |
|    ✓     |          |          | [MariaDB][mariadb]/[MySQL][mysql] client, with the headers that build mysqlclient    |
|    ✓     |          |          | [Redis][redis], [gettext][gettext], [tox][tox], [coverage][coverage]                 |

## Tags

A tag is a Debian release, `bookworm` or `trixie`, followed by `-slim` and a
variant if you like, e.g. `trixie-slim-hooks`.

| `django` |  `php`   | `node22`<br>`node24`<br>`node26` | Added by the variant tags                                                       |
|:--------:|:--------:|:--------:|---------------------------------------------------------------------------------|
|    ✓     |    ✓     |    ✓     | `-hooks`: [common pre-commit hooks](hooks/pre-commit-config.yaml), preinstalled |
|    ✓     |    ✓     |    ✓     | `-browser`: [Playwright][playwright]'s Chromium                                 |
|          |          |    ✓     | `-browser`: [Lighthouse CI][lhci] (`lhci`)                                      |

- `-slim`: built on Debian's slim image, without documentation, man pages
  and translations.
- `-hooks`: prek uses the preinstalled hooks if your project pins the same
  revisions, and downloads any others.
- `-browser`: `playwright install --with-deps --only-shell chromium` finds
  the preinstalled Chromium, other tools find it at `$CHROME_PATH`.

## Sizes

The chart shows how much a CI job downloads for each image. It's updated
after every build.

- An image without `-hooks` or `-browser` is about 190 to 260 MB.
- `-hooks` adds about 90 to 130 MB.
- `-browser` adds about 200 to 230 MB.
- `-slim` makes an image about 35 to 45 MB smaller.

![Download sizes of the images in MB, by stack, Debian release and variant, -slim and not](https://raw.githubusercontent.com/painless-software/debian-build/sizes/sizes.svg)

## Development

```sh
STACK=django DEBIAN=trixie-slim docker buildx bake --load
STACK=node24 DEBIAN=trixie-slim docker buildx bake --load
tests/image.sh ghcr.io/painless-software/debian-build-django:trixie-slim-hooks
```

[composer]: https://getcomposer.org/
[coverage]: https://coverage.readthedocs.io/
[gettext]: https://www.gnu.org/software/gettext/
[just]: https://just.systems/
[lhci]: https://github.com/GoogleChrome/lighthouse-ci
[mariadb]: https://mariadb.org/
[mysql]: https://www.mysql.com/
[node]: https://nodejs.org/
[playwright]: https://playwright.dev/
[postgresql]: https://www.postgresql.org/
[prek]: https://prek.j178.dev/
[redis]: https://redis.io/
[sqlite]: https://www.sqlite.org/
[tox]: https://tox.wiki/
[uv]: https://docs.astral.sh/uv/
[zstd]: https://facebook.github.io/zstd/
