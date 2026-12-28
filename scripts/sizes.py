#!/usr/bin/env python3
"""Draws the images' download sizes from the registry as an SVG chart.

    scripts/sizes.py [registry/owner] > sizes.svg

One row per stack and Debian release, one bar per variant: the solid part is
the -slim image, the light part what the image without -slim adds. Sizes are
what a CI job downloads, the compressed layers of the amd64 image.

The chart follows the viewer's light or dark mode, also in an <img>, and has
its own background, so it stays readable where a page's theme differs.
"""

import json
import math
import sys
import urllib.request
from html import escape

STACKS = ['django', 'php', 'node22', 'node24', 'node26', 'rust', 'go']
RELEASES = ['bookworm', 'trixie']
VARIANTS = ['', '-hooks', '-browser']
MANIFESTS = ','.join([
    'application/vnd.oci.image.index.v1+json',
    'application/vnd.oci.image.manifest.v1+json',
    'application/vnd.docker.distribution.manifest.list.v2+json',
    'application/vnd.docker.distribution.manifest.v2+json',
])

WIDTH = 760
LEFT = 150
RIGHT = 90
TOP = 56
BAR = 8
BAR_GAP = 2
ROW_GAP = 10
GROUP_GAP = 12
AXIS = 28

STYLE = """
svg { --bg: #ffffff; --text-1: #191919; --text-2: #666666; --grid: #e6e6e6;
  --s1: #257de0; --s2: #f47230; --s3: #00b894;
  font-family: system-ui, -apple-system, 'Segoe UI', sans-serif; }
@media (prefers-color-scheme: dark) {
  svg { --bg: #0d1117; --text-1: #efefef; --text-2: #9c9c9c; --grid: #383838;
    --s1: #338ced; --s2: #e76624; --s3: #00a888; }
}
text { fill: var(--text-2); font-size: 11px; }
.stack { fill: var(--text-1); font-size: 12px; font-weight: 600; }
.bg { fill: var(--bg); }
.grid { stroke: var(--grid); stroke-width: 1; }
.s1 { fill: var(--s1); } .s2 { fill: var(--s2); } .s3 { fill: var(--s3); }
.full { fill-opacity: 0.35; }
"""


def get(url, token=None):
    """Returns the JSON at url, read from the registry."""
    headers = {'Accept': MANIFESTS}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=30) as response:
        return json.load(response)


def download_size(registry, repository, tag, token):
    """Returns the bytes a job downloads for the amd64 image of repository:tag."""
    manifest = get(f'https://{registry}/v2/{repository}/manifests/{tag}', token)
    if 'manifests' in manifest:
        digest = next(m['digest'] for m in manifest['manifests'] if m.get('platform', {}).get('architecture') == 'amd64')
        manifest = get(f'https://{registry}/v2/{repository}/manifests/{digest}', token)
    return sum(layer['size'] for layer in manifest['layers'])


def fetch_sizes(prefix):
    """Returns the download sizes in MB of all images, by stack, release, variant and slimness."""
    registry, owner = prefix.split('/', 1)
    sizes = {}
    for stack in STACKS:
        repository = f'{owner}/debian-build-{stack}'
        token = get(f'https://{registry}/token?scope=repository:{repository}:pull')['token']
        for release in RELEASES:
            for variant in VARIANTS:
                for slim in ('-slim', ''):
                    tag = release + slim + variant
                    sizes[stack, release, variant, slim] = download_size(registry, repository, tag, token) / 1e6
    return sizes


def render(sizes):
    """Returns the SVG chart of sizes."""
    scale_max = math.ceil(max(sizes.values()) / 100) * 100
    plot = WIDTH - LEFT - RIGHT

    def x(mb):
        return LEFT + mb / scale_max * plot

    row = len(VARIANTS) * BAR + (len(VARIANTS) - 1) * BAR_GAP
    rows = len(STACKS) * len(RELEASES)
    height = TOP + rows * (row + ROW_GAP) + (len(STACKS) - 1) * GROUP_GAP + AXIS
    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH}" height="{height}" viewBox="0 0 {WIDTH} {height}" role="img">',
        '<title>Download sizes of the debian-build images</title>',
        '<desc>Compressed size in MB of each image, -slim and not, by stack, Debian release and variant.</desc>',
        f'<style>{STYLE}</style>',
        f'<rect class="bg" width="{WIDTH}" height="{height}" rx="6"/>',
    ]

    legend_x = LEFT
    for index, name in enumerate(['plain', '-hooks', '-browser']):
        out.append(f'<rect class="s{index + 1}" x="{legend_x}" y="8" width="12" height="{BAR}" rx="2"/>')
        out.append(f'<text x="{legend_x + 17}" y="15.5">{name}</text>')
        legend_x += 80
    legend_x += 20
    out.append(f'<rect class="s1" x="{legend_x}" y="8" width="18" height="{BAR}" rx="2"/>')
    out.append(f'<rect class="s1 full" x="{legend_x + 18}" y="8" width="18" height="{BAR}" rx="2"/>')
    out.append(f'<text x="{legend_x + 41}" y="15.5">-slim / without -slim, MB to download</text>')

    plot_top = TOP - 8
    plot_bottom = height - AXIS + 4
    for mb in range(0, scale_max + 1, 100):
        out.append(f'<line class="grid" x1="{x(mb):.1f}" y1="{plot_top}" x2="{x(mb):.1f}" y2="{plot_bottom}"/>')
        out.append(f'<text x="{x(mb):.1f}" y="{plot_bottom + 15}" text-anchor="middle">{mb}</text>')

    y = TOP
    for stack in STACKS:
        for number, release in enumerate(RELEASES):
            if number == 0:
                out.append(f'<text class="stack" x="8" y="{y + row / 2 + 4:.1f}">{escape(stack)}</text>')
            out.append(f'<text x="{LEFT - 10}" y="{y + row / 2 + 4:.1f}" text-anchor="end">{release}</text>')
            for index, variant in enumerate(VARIANTS):
                slim = sizes[stack, release, variant, '-slim']
                full = sizes[stack, release, variant, '']
                bar_y = y + index * (BAR + BAR_GAP)
                name = f'{stack}:{release}[-slim]{variant}'
                out.append(f'<g><title>{escape(name)}: {slim:.0f} MB -slim, {full:.0f} MB without</title>')
                out.append(f'<rect class="s{index + 1} full" x="{LEFT}" y="{bar_y}" width="{x(full) - LEFT:.1f}" height="{BAR}" rx="2"/>')
                out.append(f'<rect class="s{index + 1}" x="{LEFT}" y="{bar_y}" width="{x(slim) - LEFT:.1f}" height="{BAR}" rx="2"/>')
                out.append(f'<text x="{x(full) + 6:.1f}" y="{bar_y + BAR - 0.5}">{slim:.0f} / {full:.0f}</text></g>')
            y += row + ROW_GAP
        y += GROUP_GAP
    out.append('</svg>')
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    sys.stdout.write(render(fetch_sizes(sys.argv[1] if len(sys.argv) > 1 else 'ghcr.io/painless-software')))
