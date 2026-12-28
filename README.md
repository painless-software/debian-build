# debian-build

Debian build images for CI jobs, with common tools preinstalled:

- ready to use on GitHub Actions, GitLab CI and locally, under any user ID
- rebuilt daily, so they carry Debian's latest updates
- compressed with [zstd][zstd] for faster downloads (needs Docker 23 or
  newer)

```sh
docker pull ghcr.io/painless-software/debian-build-django:trixie-slim
```

## Images

```text
ghcr.io/painless-software/debian-build-<stack>:<release>
ghcr.io/painless-software/debian-build-<stack>:<release>-<variant>
ghcr.io/painless-software/debian-build-<stack>:<release>-slim
ghcr.io/painless-software/debian-build-<stack>:<release>-slim-<variant>
```

## Stacks

Each stack has the software for one kind of project.

| `django` | `php` | `node22`<br>`node24`<br>`node26` | `rust` | `go` | Included in every tag                                                                                             |
|:--------:|:-----:|:--------------------------------:|:------:|:----:|-------------------------------------------------------------------------------------------------------------------|
|    ✓     |   ✓   |                ✓                 |   ✓    |  ✓   | Git, build tools, Python with [uv][uv], [just][just], [prek][prek]                                                |
|          |   ✓   |                                  |        |      | Debian's PHP with pcov, [SQLite][sqlite] and common extensions, [Composer][composer]                              |
|          |       |                ✓                 |        |      | [Node.js][node] of that major version with npm, from Node's official image                                        |
|          |       |                                  |   ✓    |      | [Rust][rust], the latest stable, with Clippy, rustfmt, [cargo-deny][cargo-deny], [cargo-llvm-cov][cargo-llvm-cov] |
|          |       |                                  |        |  ✓   | [Go][go], the latest stable, with [golangci-lint][golangci-lint], [govulncheck][govulncheck]                      |
|    ✓     |       |                                  |        |      | [PostgreSQL][postgresql] client, with the headers that build psycopg2                                             |
|    ✓     |       |                                  |        |      | [MariaDB][mariadb]/[MySQL][mysql] client, with the headers that build mysqlclient                                 |
|    ✓     |       |                                  |        |      | [Redis][redis], [gettext][gettext], [tox][tox], [coverage][coverage]                                              |

## Releases

Each image is built on a Debian release, which also decides the versions of
Python and PHP.

| Release    | Debian | Python | PHP | Description                                                   |
|------------|:------:|:------:|:---:|---------------------------------------------------------------|
| `bookworm` |   12   |  3.11  | 8.2 | [Oldstable][bookworm], with Long Term Support until June 2028 |
| `trixie`   |   13   |  3.13  | 8.4 | [Stable][trixie], with Long Term Support until June 2030      |

The `-slim` images build on Debian's [slim image][debian-slim], which leaves
out documentation, man pages and translations.

## Variants

Each image also comes as a variant, with tools for one kind of job.

| Variant   | `django` | `php` | `node22`<br>`node24`<br>`node26` | `rust` | `go` | Additionally installed software                                                                                                  |
|-----------|:--------:|:-----:|:--------------------------------:|:------:|:----:|----------------------------------------------------------------------------------------------------------------------------------|
| `hooks`   |    ✓     |   ✓   |                ✓                 |   ✓    |  ✓   | [Common pre-commit hooks](hooks/pre-commit-config.yaml) for lint jobs; prek uses them where your project pins the same revisions |
| `browser` |    ✓     |   ✓   |                ✓                 |   ✓    |  ✓   | [Playwright][playwright]'s Chromium for browser tests; `playwright install` finds it, other tools at `$CHROME_PATH`              |
| `browser` |          |       |                ✓                 |        |      | [Lighthouse CI][lhci] (`lhci`)                                                                                                   |

## Sizes

The chart shows the current sizes of each image when downloaded, e.g. by a
CI runner.

![Download sizes of the images in MB, by stack, Debian release and variant, -slim and not](https://raw.githubusercontent.com/painless-software/debian-build/sizes/sizes.svg)

An image without a variant is about 220 to 260 MB, with Go about 300 MB, with
Rust about 390 MB. From there:

- `-slim` makes an image about 35 to 45 MB smaller.
- `-hooks` adds about 90 to 130 MB.
- `-browser` adds about 200 to 230 MB.

## Development

```sh
STACK=django DEBIAN=trixie-slim docker buildx bake --load
STACK=node24 DEBIAN=trixie-slim docker buildx bake --load
tests/image.sh ghcr.io/painless-software/debian-build-django:trixie-slim-hooks
```

[bookworm]: https://www.debian.org/releases/bookworm/
[cargo-deny]: https://embarkstudios.github.io/cargo-deny/
[cargo-llvm-cov]: https://github.com/taiki-e/cargo-llvm-cov
[composer]: https://getcomposer.org/
[coverage]: https://coverage.readthedocs.io/
[debian-slim]: https://github.com/docker-library/docs/tree/master/debian#debiansuite-slim
[gettext]: https://www.gnu.org/software/gettext/
[go]: https://go.dev/
[golangci-lint]: https://golangci-lint.run/
[govulncheck]: https://go.dev/doc/tutorial/govulncheck
[just]: https://just.systems/
[lhci]: https://github.com/GoogleChrome/lighthouse-ci
[mariadb]: https://mariadb.org/
[mysql]: https://www.mysql.com/
[node]: https://nodejs.org/
[playwright]: https://playwright.dev/
[postgresql]: https://www.postgresql.org/
[prek]: https://prek.j178.dev/
[redis]: https://redis.io/
[rust]: https://www.rust-lang.org/
[sqlite]: https://www.sqlite.org/
[tox]: https://tox.wiki/
[trixie]: https://www.debian.org/releases/trixie/
[uv]: https://docs.astral.sh/uv/
[zstd]: https://facebook.github.io/zstd/
