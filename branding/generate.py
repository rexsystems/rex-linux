#!/usr/bin/env python3
"""Writes every Rex Linux logo and wallpaper SVG in this folder.

The wordmark outline in wordmark-path.txt is "Rex Linux" set in Bricolage
Grotesque ExtraBold (SIL Open Font License), turned into a path so the
SVGs need no font. Run: python3 branding/generate.py
"""
from pathlib import Path

HERE = Path(__file__).resolve().parent
INK, CREAM, ORANGE = "#100e0b", "#f6eddb", "#FE5218"

# The R mark on a 512 grid. Pieces overlap a little so no seam shows.
R = (
    '<polygon points="88,96 166,96 166,416 88,416 134,256"/>'
    '<path d="M160,96 H276 A96,96 0 0 1 276,288 H160 V218 H272 A26,26 0 0 0 272,166 H160 Z"/>'
    '<polygon points="217,280 301,280 386,416 302,416"/>'
)
CURSOR = (396, 380, 60, 36)


def glyph(cursor_fill, fill=ORANGE):
    x, y, w, h = CURSOR
    return f'<g fill="{fill}">{R}</g><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{cursor_fill}"/>'


def write(name, body):
    (HERE / name).write_text(body.strip() + "\n")


def logos():
    write("rex-linux-icon.svg", f'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
<title>Rex Linux</title>
<rect width="512" height="512" rx="112" fill="{INK}"/>
<g transform="translate(-16,0)">{glyph(CREAM)}</g>
</svg>''')
    for name, cur, fill in (
        ("rex-linux-glyph.svg", CREAM, ORANGE),
        ("rex-linux-glyph-light.svg", INK, ORANGE),
        ("rex-linux-glyph-white.svg", "#ffffff", "#ffffff"),
    ):
        write(name, f'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="72 80 400 352">
<title>Rex Linux</title>
{glyph(cur, fill)}
</svg>''')
    width, path = (HERE / "wordmark-path.txt").read_text().split("\n", 1)
    width = float(width)
    s, tx = 0.30, 132
    total = tx + width + 24
    for name, ink, mark in (
        ("rex-linux-wordmark.svg", CREAM, ORANGE),
        ("rex-linux-wordmark-light.svg", INK, ORANGE),
        ("rex-linux-wordmark-white.svg", "#ffffff", "#ffffff"),
    ):
        write(name, f'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="-12 -6 {total:.1f} 108">
<title>Rex Linux</title>
<g transform="translate({-88 * s:.1f},{-96 * s:.1f}) scale({s})">{glyph(ink, mark)}</g>
<path transform="translate({tx},-6)" fill="{ink}" d="{path.strip()}"/>
</svg>''')


def grid(color, opacity, step=120, w=3840, h=2160):
    lines = [f'<line x1="{x}" y1="0" x2="{x}" y2="{h}"/>' for x in range(0, w + 1, step)]
    lines += [f'<line x1="0" y1="{y}" x2="{w}" y2="{y}"/>' for y in range(0, h + 1, step)]
    return f'<g stroke="{color}" stroke-opacity="{opacity}" stroke-width="2">{"".join(lines)}</g>'


def wallpapers():
    out = HERE / "wallpapers"
    out.mkdir(exist_ok=True)
    head = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 3840 2160" width="3840" height="2160">'
    big = 'transform="translate(2140,520) scale(3.4)"'
    (out / "rex-ember.svg").write_text(f'''{head}
<defs><radialGradient id="g" cx="72%" cy="58%" r="62%"><stop offset="0" stop-color="#2b1509"/><stop offset="1" stop-color="{INK}"/></radialGradient></defs>
<rect width="3840" height="2160" fill="url(#g)"/>
{grid(CREAM, 0.035)}
<g {big}>{glyph(CREAM)}</g>
</svg>
''')
    (out / "rex-paper.svg").write_text(f'''{head}
<rect width="3840" height="2160" fill="{CREAM}"/>
{grid(INK, 0.05)}
<g {big}>{glyph(INK)}</g>
</svg>
''')
    (out / "rex-night.svg").write_text(f'''{head}
<rect width="3840" height="2160" fill="#0b0a08"/>
<g transform="translate(-260,-420) scale(7.4)" fill="none" stroke="{ORANGE}" stroke-opacity="0.55" stroke-width="1.2">{R}</g>
<g transform="translate(-156,-316) scale(7.4)" fill="none" stroke="{CREAM}" stroke-opacity="0.08" stroke-width="0.6">{R}</g>
<rect x="3264" y="1880" width="216" height="108" fill="{ORANGE}"/>
</svg>
''')


if __name__ == "__main__":
    logos()
    wallpapers()
