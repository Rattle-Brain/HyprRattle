#!/usr/bin/env python3
"""Procedural brutalist wallpaper for the CONCRETE profile.

Emits an SVG (concrete facade, hard sunlight, board-formed texture) and
renders it to PNG with rsvg-convert.  Deterministic for a given seed.

usage: generate.py [--seed N] [--width W] [--height H] [--out DIR]
"""
import argparse
import random
import subprocess
import sys
from pathlib import Path

P = {
    "sky_top": "#1b2327", "sky_bot": "#11171a", "haze": "#1f282c",
    "far": "#1a2125", "face": "#2e373b", "face_lit": "#353f43",
    "fin": "#384246", "fin_lit": "#4a555a", "recess": "#13191c",
    "sill": "#3d474b", "slab_top": "#566266", "slab_under": "#161c1f",
    "teal": "#43a092", "cyan": "#72aebf", "oxide": "#d08770",
    "ink": "#3e4b50",
}


def build_svg(W, H, seed):
    rnd = random.Random(seed)
    s = W / 2560.0  # scale factor; geometry authored at 2560x1440
    o = []
    a = o.append
    a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 2560 1440">')
    a("""<defs>
  <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{sky_top}"/><stop offset="1" stop-color="{sky_bot}"/>
  </linearGradient>
  <linearGradient id="fog" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0.55" stop-color="{haze}" stop-opacity="0"/>
    <stop offset="1" stop-color="{haze}" stop-opacity="0.85"/>
  </linearGradient>
  <linearGradient id="sun" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#9fb4ba" stop-opacity="0.07"/>
    <stop offset="0.5" stop-color="#9fb4ba" stop-opacity="0"/>
  </linearGradient>
  <radialGradient id="glowT" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{teal}" stop-opacity="0.55"/>
    <stop offset="1" stop-color="{teal}" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="glowO" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{oxide}" stop-opacity="0.45"/>
    <stop offset="1" stop-color="{oxide}" stop-opacity="0"/>
  </radialGradient>
  <filter id="grain" x="0" y="0" width="100%" height="100%">
    <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="{seed}"/>
    <feColorMatrix type="matrix" values="0 0 0 0 0.5  0 0 0 0 0.55  0 0 0 0 0.57  0 0 0 1.4 -0.55"/>
  </filter>
  <filter id="stain" x="0" y="0" width="100%" height="100%">
    <feTurbulence type="fractalNoise" baseFrequency="0.0035 0.012" numOctaves="4" seed="{seed2}"/>
    <feColorMatrix type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.07  0 0 0 0 0.08  0 0 0 1.6 -0.62"/>
  </filter>
  <filter id="blur6"><feGaussianBlur stdDeviation="6"/></filter>
  <clipPath id="bldg"><path id="bldgpath" d="BLDG"/></clipPath>
</defs>""".format(seed=seed, seed2=seed + 7, **P))

    # ── sky + distant towers ──────────────────────────────────────────
    a('<rect width="2560" height="1440" fill="url(#sky)"/>')
    x = -40
    while x < 2560:
        w = rnd.randint(110, 260)
        h = rnd.randint(380, 820)
        a(f'<rect x="{x}" y="{1440-h}" width="{w}" height="{h}" fill="{P["far"]}"/>')
        for _ in range(rnd.randint(0, 3)):
            wx = x + rnd.randint(10, max(11, w - 20))
            wy = 1440 - h + rnd.randint(30, h - 60)
            a(f'<rect x="{wx}" y="{wy}" width="6" height="4" fill="#2c3a3e"/>')
        x += w + rnd.randint(-20, 40)
    a('<rect width="2560" height="1440" fill="url(#fog)" opacity="0.6"/>')

    bldg_parts = []

    # ── main tower (right) ───────────────────────────────────────────
    TX, TY, TW = 1180, 150, 1150
    bay_w, bay_h = 128, 156
    cols = TW // bay_w
    TW = cols * bay_w
    a(f'<rect x="{TX}" y="{TY}" width="{TW}" height="{1440-TY}" fill="{P["face"]}"/>')
    bldg_parts.append(f"M{TX} {TY}h{TW}V1440H{TX}Z")
    # roof parapet
    a(f'<rect x="{TX-24}" y="{TY-38}" width="{TW+48}" height="38" fill="{P["fin_lit"]}"/>')
    a(f'<rect x="{TX-24}" y="{TY}" width="{TW+48}" height="16" fill="{P["slab_under"]}"/>')
    bldg_parts.append(f"M{TX-24} {TY-38}h{TW+48}v54H{TX-24}Z")

    lit = set()
    rows = (1440 - TY) // bay_h + 1
    for _ in range(3):
        lit.add((rnd.randrange(cols), rnd.randrange(1, rows - 2)))
    lit_list = sorted(lit)
    oxide_bay = lit_list[0] if lit_list else None

    for r in range(rows):
        y = TY + 16 + r * bay_h
        slab = r % 3 == 2
        for c in range(cols):
            x = TX + c * bay_w
            # fin frame
            a(f'<rect x="{x}" y="{y}" width="{bay_w}" height="{bay_h}" fill="{P["fin"]}"/>')
            a(f'<rect x="{x}" y="{y}" width="10" height="{bay_h}" fill="{P["fin_lit"]}"/>')
            # recess
            rx, ry, rw, rh = x + 18, y + 22, bay_w - 36, bay_h - 52
            if (c, r) in lit:
                col = P["oxide"] if (c, r) == oxide_bay else P["teal"]
                a(f'<rect x="{rx}" y="{ry}" width="{rw}" height="{rh}" fill="{col}" opacity="0.32"/>')
                g = "glowO" if (c, r) == oxide_bay else "glowT"
                a(f'<rect x="{rx-90}" y="{ry-90}" width="{rw+180}" height="{rh+180}" fill="url(#{g})"/>')
            else:
                a(f'<rect x="{rx}" y="{ry}" width="{rw}" height="{rh}" fill="{P["recess"]}"/>')
                # mullion
                a(f'<rect x="{rx + rw//2 - 2}" y="{ry}" width="4" height="{rh}" fill="#1a2124"/>')
            # hard sun shadow: top + left band, diagonal edge
            if (c, r) not in lit: a(f'<path d="M{rx} {ry}h{rw}v18h{-rw+34}l-34 {rh-18}Z" fill="#0c1113" opacity="0.65"/>')
            # sill
            a(f'<rect x="{rx-6}" y="{ry+rh}" width="{rw+12}" height="9" fill="{P["sill"]}"/>')
            a(f'<rect x="{rx-6}" y="{ry+rh+9}" width="{rw+12}" height="6" fill="#151b1e" opacity="0.8"/>')
        if slab:
            sy = y + bay_h - 8
            a(f'<rect x="{TX-70}" y="{sy}" width="{TW+140}" height="16" fill="{P["slab_top"]}"/>')
            a(f'<rect x="{TX-70}" y="{sy+16}" width="{TW+140}" height="22" fill="{P["face"]}"/>')
            a(f'<rect x="{TX-70}" y="{sy+38}" width="{TW+140}" height="34" fill="{P["slab_under"]}" opacity="0.9"/>')
            bldg_parts.append(f"M{TX-70} {sy}h{TW+140}v72H{TX-70}Z")

    # shadow cast by tower on its own left edge (sun from upper-left: none) and
    # right side darker face for depth
    a(f'<path d="M{TX+TW} {TY}l70 46V1440h-70Z" fill="#191f22"/>')
    bldg_parts.append(f"M{TX+TW} {TY}l70 46V1440h-70Z")

    # ── low podium block (left/centre) ───────────────────────────────
    PX, PY, PW = 520, 900, 700
    a(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{1440-PY}" fill="{P["face_lit"]}"/>')
    a(f'<rect x="{PX-30}" y="{PY-26}" width="{PW+30}" height="26" fill="{P["slab_top"]}"/>')
    bldg_parts.append(f"M{PX-30} {PY-26}h{PW+30}V1440H{PX-30}Z")
    for i, yy in enumerate(range(PY + 70, 1400, 120)):
        a(f'<rect x="{PX+40}" y="{yy}" width="{PW-80}" height="34" fill="{P["recess"]}"/>')
        a(f'<rect x="{PX+40}" y="{yy}" width="{PW-80}" height="10" fill="#0c1113" opacity="0.7"/>')
        a(f'<rect x="{PX+34}" y="{yy+34}" width="{PW-68}" height="7" fill="{P["sill"]}"/>')
    # tower casts a diagonal shadow over the podium's right part
    a(f'<path d="M{PX+PW} {PY-26}V1440H{PX+PW-260}Z" fill="#0b1012" opacity="0.55"/>')

    # stair-stepped plinth far left
    for i in range(4):
        sx = 120 + i * 90
        sy = 1250 - i * 40
        a(f'<rect x="{sx}" y="{sy}" width="{520 - i*90 + 30}" height="{1440-sy}" fill="{P["face"]}"/>')
        a(f'<rect x="{sx}" y="{sy}" width="{520 - i*90 + 30}" height="8" fill="{P["slab_top"]}"/>')
        bldg_parts.append(f"M{sx} {sy}h{520 - i*90 + 30}V1440H{sx}Z")

    # off-screen neighbour casts a hard diagonal shadow over the tower
    a(f'<path d="M{TX-80} 1440L{TX-80} 1180L{TX+TW+80} 380V1440Z" fill="#070b0d" opacity="0.5" clip-path="url(#bldg)"/>')
    # sunlit wash upper-left of the tower
    a(f'<path d="M{TX-80} {TY-40}H{TX+TW+80}V380L{TX-80} 1180Z" fill="#a9bcc2" opacity="0.045" clip-path="url(#bldg)"/>')

    # ── texture overlays (clipped to masonry) ────────────────────────
    a('<g clip-path="url(#bldg)">')
    for yy in range(TY - 38, 1440, 22):  # board-form lines
        a(f'<rect x="0" y="{yy}" width="2560" height="1" fill="#000" opacity="0.10"/>')
    a('<rect width="2560" height="1440" filter="url(#stain)"/>')
    a('<rect width="2560" height="1440" fill="url(#sun)"/>')
    a("</g>")

    # ── atmosphere ───────────────────────────────────────────────────
    a('<rect width="2560" height="1440" fill="url(#fog)" opacity="0.55"/>')
    a('<rect width="2560" height="1440" filter="url(#grain)" opacity="0.16"/>')
    # vignette
    a('<radialGradient id="vig" cx="0.45" cy="0.4" r="0.85"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient>')
    a('<rect width="2560" height="1440" fill="url(#vig)"/>')

    # ── stencil marks ────────────────────────────────────────────────
    font = "font-family=\"JetBrains Mono, monospace\" letter-spacing=\"6\""
    a(f'<rect x="2340" y="1300" width="140" height="3" fill="{P["teal"]}" opacity="0.7"/>')
    a(f'<text x="2480" y="1340" text-anchor="end" {font} font-size="22" fill="{P["ink"]}">STRUCTURE 07 / CAST IN SITU</text>')
    a(f'<text x="2480" y="1372" text-anchor="end" {font} font-size="16" fill="#2f3a3e">LVL -02 — LOAD BEARING — DO NOT DRILL</text>')

    a("</svg>")
    svg = "\n".join(o)
    return svg.replace("BLDG", "".join(bldg_parts))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=1971)
    ap.add_argument("--width", type=int, default=2560)
    ap.add_argument("--height", type=int, default=1440)
    ap.add_argument("--out", default=str(Path(__file__).resolve().parent))
    a = ap.parse_args()
    out = Path(a.out)
    svg = out / "concrete.svg"
    png = out / "concrete.png"
    svg.write_text(build_svg(a.width, a.height, a.seed))
    subprocess.run(["rsvg-convert", "-w", str(a.width), "-h", str(a.height),
                    "-o", str(png), str(svg)], check=True)
    print(png)


if __name__ == "__main__":
    sys.exit(main())
