#!/usr/bin/env python3
"""Tube house 2D drawings (SVG) from the same data as gen_house_tube_glb.py.
Writes plan.svg, elevations.svg (front/back/left/right) and section.svg (long. section A-A) to out_dir
(default assets/3d/house/2d). 1 m = 50 px. Usage: python3 scripts/gen_house_tube_2d.py [out_dir]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_house_tube_glb as B  # noqa: E402  (imports trimesh/numpy, no build)

S = 50
H, T, TI, XW, ZF, ZB, ZY = B.H, B.T, B.TI, B.XW, B.ZF, B.ZB, B.ZY
IX = XW - T
WALL, GLASS, DOOR, TXT, DIM = "#2b2b2b", "#7fc4e8", "#8a5a2b", "#444", "#c0392b"
FY, SLAB = B.FY, 0.2


def dh(x0, x1, y, label):
    """Horizontal dimension line with end ticks, label above."""
    return (f'<g stroke="{DIM}" stroke-width="1"><line x1="{x0:.1f}" x2="{x1:.1f}" y1="{y}" y2="{y}"/>'
            f'<line x1="{x0:.1f}" x2="{x0:.1f}" y1="{y - 4}" y2="{y + 4}"/><line x1="{x1:.1f}" x2="{x1:.1f}" y1="{y - 4}" y2="{y + 4}"/></g>'
            f'<text x="{(x0 + x1) / 2:.1f}" y="{y - 5}" text-anchor="middle" fill="{DIM}" font-size="10">{label}</text>')


def dv(x, y0, y1, label):
    """Vertical dimension line, label rotated beside it."""
    cy = (y0 + y1) / 2
    return (f'<g stroke="{DIM}" stroke-width="1"><line x1="{x}" x2="{x}" y1="{y0:.1f}" y2="{y1:.1f}"/>'
            f'<line x1="{x - 4}" x2="{x + 4}" y1="{y0:.1f}" y2="{y0:.1f}"/><line x1="{x - 4}" x2="{x + 4}" y1="{y1:.1f}" y2="{y1:.1f}"/></g>'
            f'<text x="{x - 5}" y="{cy:.1f}" text-anchor="middle" fill="{DIM}" font-size="10" transform="rotate(-90 {x - 5} {cy:.1f})">{label}</text>')

ROOMS = [  # name, x0, x1, z0, z1, fill
    ("Living", -IX, IX, 5.5, ZF - T, "#f1e3cc"), ("Kitchen / dining", -IX, IX, 2.0, 5.5, "#e6eef2"),
    ("Bed 1", -IX, 0.9, -1.5, 2.0, "#efe6f2"), ("Bed 2", -IX, 0.9, -5.0, -1.5, "#efe6f2"),
    ("WC", -IX, 0.9, ZY, -5.0, "#dcecf0"), ("Corridor", 0.9, IX, ZY, 2.0, "#f3efe6"),
    ("Drying yard", -IX, IX, ZB + T, ZY, "#dfe3df"),
]
# interior walls: axis, fixed, a0, a1, openings (center, width)
PARTS = [("x", 2.0, -IX, IX, [(1.35, 0.9)]), ("z", 0.9, ZY, 2.0, [(0.5, .8), (-3.0, .8), (-6.2, .8)]),
         ("x", -1.5, -IX, 0.9, []), ("x", -5.0, -IX, 0.9, []), ("x", ZY, -IX, IX, [(1.35, 0.9)])]


def px(x, z):  # plan: front (+Z) at the bottom
    return (x + XW) * S + 40, (ZF - z) * S + 40


def seg(axis, fixed, a0, a1, t, op, color=WALL):
    """Wall rect(s) along `axis` (x: runs in X at z=fixed), skipping openings (c, w)."""
    out, cur = [], a0
    for c, w in sorted(op) + [(a1 + 1, 0)]:
        l = min(c - w / 2, a1)
        if l > cur:
            out.append((cur, l))
        cur = c + w / 2
    r = ""
    for u0, u1 in out:
        (x0, z0), (x1, z1) = (px(u0, fixed + t / 2), px(u1, fixed - t / 2)) if axis == "x" else (px(fixed - t / 2, u1), px(fixed + t / 2, u0))
        r += f'<rect x="{x0:.1f}" y="{z0:.1f}" width="{x1 - x0:.1f}" height="{z1 - z0:.1f}" fill="{color}"/>'
    return r


def opening(axis, fixed, t, c, w, color):
    if axis == "x":
        (x0, y0), (x1, y1) = px(c - w / 2, fixed + t / 2), px(c + w / 2, fixed - t / 2)
    else:
        (x0, y0), (x1, y1) = px(fixed - t / 2, c + w / 2), px(fixed + t / 2, c - w / 2)
    return f'<rect x="{x0:.1f}" y="{y0:.1f}" width="{x1 - x0:.1f}" height="{y1 - y0:.1f}" fill="{color}"/>'


def plan():
    W, Hh = int(4 * S + 150), int((ZF - ZB) * S + 130)
    s = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{Hh}" viewBox="0 0 {W} {Hh}" font-family="Inter,Arial" font-size="12"><rect width="100%" height="100%" fill="#fff"/>'
    for n, x0, x1, z0, z1, f in ROOMS:
        (a, b), (c, d) = px(x0, z1), px(x1, z0)
        s += f'<rect x="{a:.1f}" y="{b:.1f}" width="{c - a:.1f}" height="{d - b:.1f}" fill="{f}"/>'
        cx, cy = (a + c) / 2, (b + d) / 2
        rot = f' transform="rotate(-90 {cx:.1f} {cy:.1f})"' if x1 - x0 < 1.5 else ""  # narrow room: vertical label
        s += f'<text x="{cx:.1f}" y="{cy:.1f}" text-anchor="middle" fill="{TXT}"{rot}>{n}</text>'
        s += f'<text x="{cx:.1f}" y="{cy + 14:.1f}" text-anchor="middle" fill="#888" font-size="10"{rot}>{x1 - x0:.1f} x {z1 - z0:.1f} m</text>'
    ex = [("x", ZF - T / 2, -XW, XW, B.FRONT, True), ("x", ZB + T / 2, -XW, XW, B.BACK, False),
          ("z", -XW + T / 2, ZB, ZF, B.LEFT, False), ("z", XW - T / 2, ZB, ZF, B.RIGHT, False)]
    for ax, fx, a0, a1, ops, _ in ex:
        s += seg(ax, fx, a0, a1, T, [(c, w) for c, w, *_ in ops])
        for c, w, sill, oh in ops:
            s += opening(ax, fx, T, c, w, DOOR if sill == 0 else GLASS)
    for ax, fx, a0, a1, ops in PARTS:
        s += seg(ax, fx, a0, a1, TI, ops)
        for c, w in ops:
            s += opening(ax, fx, TI, c, w, DOOR)
    # dimension chains: right side (Z, outer faces), bottom (X) -- front (+Z) is at the top
    (a, b), (c, d) = px(-XW, ZF), px(XW, ZB)
    zs = [ZF, 5.5, 2.0, -1.5, -5.0, ZY, ZB]
    for z0, z1 in zip(zs, zs[1:]):
        s += dv(c + 30, px(0, z0)[1], px(0, z1)[1], f"{z0 - z1:.1f}")
    s += dv(c + 60, b, d, f"{ZF - ZB:.1f} m")
    xs = [-XW, 0.9, XW]
    for x0, x1 in zip(xs, xs[1:]):
        s += dh(px(x0, 0)[0], px(x1, 0)[0], d + 30, f"{x1 - x0:.1f}")
    s += dh(a, c, d + 58, f"{2 * XW:.1f} m")
    s += f'<text x="{(a + c) / 2}" y="24" text-anchor="middle" fill="{TXT}">FRONT (+Z)</text>'
    s += f'<text x="{(a + c) / 2}" y="{d + 90}" text-anchor="middle" fill="{TXT}" font-size="11">Plan, dimensions between outer faces / axes (m)</text></svg>'
    return s


def elev(title, ops, width, flip, door_sill0=True):
    """One elevation: wall width `width`, height H; openings (center, w, sill, oh); flip mirrors X."""
    OX = 60  # left margin for the height dimension
    W, Hh = int(width * S + OX + 40), int(H * S + 90)
    g = lambda c: (width / 2 + (-c if flip else c)) * S + OX  # noqa: E731
    base = Hh - 55
    s = f'<g><text x="{OX}" y="16" fill="{TXT}" font-size="13">{title}</text>'
    s += f'<rect x="{OX}" y="{base - H * S}" width="{width * S}" height="{H * S}" fill="#eee4d4" stroke="{WALL}" stroke-width="2"/>'
    for c, w, sill, oh in ops:
        x0, yt = g(c) - w * S / 2, base - (sill + oh) * S
        s += f'<rect x="{x0:.1f}" y="{yt:.1f}" width="{w * S:.1f}" height="{oh * S:.1f}" fill="{DOOR if sill == 0 else GLASS}" stroke="{WALL}"/>'
        s += f'<text x="{g(c):.1f}" y="{yt - 3:.1f}" text-anchor="middle" fill="#666" font-size="9">{w:.1f}x{oh:.1f}</text>'
    s += f'<line x1="0" x2="{W}" y1="{base}" y2="{base}" stroke="{WALL}" stroke-width="3"/>'
    s += dv(OX - 14, base - H * S, base, f"{H:.2f} m")
    s += dh(OX, OX + width * S, base + 28, f"{width:.1f} m") + "</g>"
    return s, W, Hh


def elevations():
    L = ZF - ZB
    views = [("Front (+Z)", B.FRONT, 4, False), ("Back (-Z)", B.BACK, 4, True),
             ("Left (-X)", B.LEFT, L, False), ("Right (+X)", B.RIGHT, L, True)]
    y, body, maxw = 0, "", 0
    for t, ops, w, flip in views:
        g, gw, gh = elev(t, ops, w, flip)
        body += f'<g transform="translate(0,{y})">{g}</g>'
        y += gh + 10
        maxw = max(maxw, gw)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{maxw}" height="{y}" viewBox="0 0 {maxw} {y}" font-family="Inter,Arial"><rect width="100%" height="100%" fill="#fff"/>{body}</svg>'


def section():
    """Longitudinal section A-A: cut plane x=0, looking +X (front +Z on the right)."""
    OX, L = 80, ZF - ZB
    W, Hh = int(L * S + OX + 40), int((H + SLAB + FY) * S + 150)
    base = Hh - 100  # top of the floor (FFL)
    X = lambda z: (z - ZB) * S + OX  # noqa: E731
    Y = lambda h: base - h * S  # noqa: E731
    def r(z0, z1, h0, h1, fill, extra=""):
        return f'<rect x="{X(z0):.1f}" y="{Y(h1):.1f}" width="{(z1 - z0) * S:.1f}" height="{(h1 - h0) * S:.1f}" fill="{fill}" {extra}/>'
    s = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{Hh}" viewBox="0 0 {W} {Hh}" font-family="Inter,Arial" font-size="11"><rect width="100%" height="100%" fill="#fff"/>'
    s += f'<text x="{OX}" y="18" fill="{TXT}" font-size="13">Section A-A (cut x = 0, looking +X)</text>'
    s += r(ZB, ZF, -FY, 0, "#b9b9b5")                                            # foundation / floor slab
    s += r(ZB + T, ZF - T, 0, H, "#eee4d4")                                      # far wall (x = +2)
    for c, w, sill, oh in B.RIGHT:                                               # its windows, unless hidden by the corridor wall
        if not ZY - 0.1 <= c <= 2.1:
            s += r(c - w / 2, c + w / 2, sill, sill + oh, GLASS, 'stroke="#2b2b2b"')
    s += r(ZY, 2.0, 0, H, "#e0d6c4")                                             # corridor wall (x = 0.9) seen beyond the cut
    for c in (0.5, -3.0, -6.2):
        s += r(c - 0.4, c + 0.4, 0, 2.1, DOOR)
    s += r(ZF - T, ZF, 0, H, WALL)                                               # front wall (solid at x = 0)
    bk = B.BACK[0]                                                               # back wall, window cut at x = 0
    s += r(ZB, ZB + T, 0, bk[2], WALL) + r(ZB, ZB + T, bk[2] + bk[3], H, WALL) + r(ZB, ZB + T, bk[2], bk[2] + bk[3], GLASS)
    for z in (2.0, -1.5, -5.0, ZY):                                              # cross partitions, all cut at x = 0
        s += r(z - TI / 2, z + TI / 2, 0, H, WALL)
    s += r(ZY - TI / 2, ZF, H, H + SLAB, WALL)                                   # roof slab; the drying yard stays open
    for n, z0, z1 in [("Living", 5.5, ZF - T), ("Kitchen / dining", 2.0, 5.5), ("Bed 1", -1.5, 2.0),
                      ("Bed 2", -5.0, -1.5), ("WC", ZY, -5.0), ("Drying yard (open)", ZB + T, ZY)]:
        s += f'<text x="{X((z0 + z1) / 2):.1f}" y="{Y(2.5):.1f}" text-anchor="middle" fill="{TXT}">{n}</text>'
    s += f'<line x1="0" x2="{W}" y1="{Y(0)}" y2="{Y(0)}" stroke="{WALL}" stroke-width="1" stroke-dasharray="4 3"/>'
    s += f'<text x="4" y="{Y(0) - 3}" fill="{TXT}" font-size="9">FFL</text>'
    s += dv(OX - 14, Y(0), Y(H), f"{H:.2f} m") + dv(OX - 34, Y(-FY), Y(0), f"{FY:.2f}") + dv(OX - 54, Y(H), Y(H + SLAB), f"{SLAB:.2f}")
    zs = [ZB, ZY, -5.0, -1.5, 2.0, 5.5, ZF]
    for z0, z1 in zip(zs, zs[1:]):
        s += dh(X(z0), X(z1), base + 40, f"{z1 - z0:.1f}")
    s += dh(X(ZB), X(ZF), base + 70, f"{L:.1f} m")
    return s + "</svg>"


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/3d/house/2d"
    out.mkdir(parents=True, exist_ok=True)
    (out / "plan.svg").write_text(plan())
    (out / "elevations.svg").write_text(elevations())
    (out / "section.svg").write_text(section())
    print("wrote", out)
