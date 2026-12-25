"""
Armour from the near future: hard panels with cut corners over a ribbed suit, with
visors, vents, hoses and pistons. Works on the same Forms as knight.py.

A panel is any outline drawn on a Form. Outlines are lists of (angle, y), or of
(x, y) in studs when they go through front() or rear() first.
"""

import math

import numpy as np
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

from kit import Geo, box, hull, join, lathe, loft, mix, plate, rad, ring, smooth, spline, tube
from knight import VOID, Form, Plate, detail, face_along, fine, grain, lerp, rivet, worn
from suit import ARM, DOME, HIPS, LEG, NECK, OVER, TORSO, round_top

BARE = (0.5, 0.5, 0.52)  # metal where the paint has come off


class finish:
    """clean paints cut edges evenly in a lighter shade, instead of chipping them. 0 to 1."""
    clean = 0.0


def edge_paint(base, edge, wear, noise):
    if finish.clean:
        return mix(base, tuple(0.55 * b + 0.45 * e for b, e in zip(base, edge)), min(finish.clean * wear * 1.6, 1))
    return mix(base, edge, wear * smooth(noise / 0.4))


# Drawing on a form -----------------------------------------------------------------

def _sweep(form, y):
    angles = np.arange(-180, 362, 2.0)
    points = np.array([form.raw(a, y) for a in angles])
    return angles, points


def front(form, spots):
    """(x, y) as seen on the front, x to the character's right."""
    out = []
    for x, y in spots:
        angles, points = _sweep(form, y)
        some = (angles >= -88) & (angles <= 88)
        out.append((float(np.interp(x, points[some, 0], angles[some])), y))
    return out


def rear(form, spots):
    out = []
    for x, y in spots:
        angles, points = _sweep(form, y)
        some = (angles >= 92) & (angles <= 268)
        out.append((float(np.interp(-x, -points[some, 0], angles[some])), y))
    return out


def sym(spots):
    """The other half of an outline that starts and ends in the middle."""
    return list(spots) + [(-x, y) for x, y in reversed(spots) if abs(x) > 1e-6]


def flip(spots, about=0.0):
    return [(2 * about - x, y) for x, y in spots]


def _inset(loop, by):
    """Moves every side of a polygon inwards."""
    n, out = len(loop), []
    for i in range(n):
        p, q, r = loop[i - 1], loop[i], loop[(i + 1) % n]
        one, two = q - p, r - q
        one, two = one / max(np.linalg.norm(one), 1e-9), two / max(np.linalg.norm(two), 1e-9)
        a, b = np.array((-one[1], one[0])), np.array((-two[1], two[0]))
        middle = a + b
        out.append(q + middle * by / max(middle.dot(a), 0.35))
    return out


def _inside(point, loop):
    x, y = point
    hit = False
    for i in range(len(loop)):
        (x1, y1), (x2, y2) = loop[i - 1], loop[i]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


def panel(form, outline, color, lift=0.04, thick=0.08, chamfer=0.035, edge=BARE, wear=0.55, bulge=None, res=0.13, slope=0.8):
    """
    A solid plate with this outline, thick above lift. Its edges are cut off by
    chamfer, and paint has chipped off them. bulge(a, y) pushes the face out.
    """
    res = res / detail.k
    y0 = sum(p[1] for p in outline) / len(outline)
    angles, points = _sweep(form, y0)
    along = np.concatenate(([0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))))
    loop = [np.array((np.interp(a, angles, along), y)) for a, y in outline]
    area = sum(loop[i - 1][0] * loop[i][1] - loop[i][0] * loop[i - 1][1] for i in range(len(loop)))
    if area < 0:
        loop.reverse()
    inner = _inset(loop, chamfer)

    def split(corners, like):
        out = []
        for i in range(len(corners)):
            p, q = corners[i], corners[(i + 1) % len(corners)]
            count = max(1, math.ceil(np.linalg.norm(like[(i + 1) % len(like)] - like[i]) / res))
            out += [p + (q - p) * k / count for k in range(count)]
        return out
    rim, face = split(loop, loop), split(inner, loop)
    n = len(rim)
    grid = []
    low, high = np.min(face, axis=0), np.max(face, axis=0)
    for i in range(int((high[0] - low[0]) / res) + 1):
        for j in range(int((high[1] - low[1]) / res) + 1):
            spot = np.array((low[0] + (i + 0.5) * res, low[1] + (j + 0.5) * res))
            if _inside(spot, face) and min(np.linalg.norm(spot - p) for p in face) > res * 0.55:
                grid.append(spot)
    spots, _, triangles, came, _, _ = delaunay_2d_cdt([Vector(p) for p in face + grid], [], [list(range(n))], 1, 1e-5)

    def at(spot, high):
        a = float(np.interp(spot[0], along, angles))
        return form(a, spot[1], lift + high + (bulge(a, spot[1]) if bulge else 0))
    p, c = [], []

    def add(spot, high, worn_by):
        point = at(spot, high)
        base = color(*point) if callable(color) else color
        flag = 10 if base[0] >= 5 else 0
        shade = edge_paint((base[0] - flag, base[1], base[2]), edge, worn_by, grain(*point, 3.4, 4) + 0.12)
        p.append(point)
        c.append((shade[0] + flag, shade[1], shade[2]))
    for spot in rim:
        add(spot, -0.02, 0)
    for spot in rim:
        add(spot, thick - chamfer * slope, wear * 0.8)
    start = len(p)
    for k, spot in enumerate(spots):
        add(spot, thick, wear if any(i < n for i in came[k]) else 0)
    first = {i: k + start for k, source in enumerate(came) for i in source if i < n}
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    f += [(n + i, n + (i + 1) % n, first[(i + 1) % n], first[i]) for i in range(n)]
    f += [tuple(k + start for k in triangle) for triangle in triangles]
    return Geo(p, f, colors=c)


def groove(form, spots, lift, r=0.012, color=VOID, n=0):
    """A dark line cut into a panel."""
    path = []
    for i in range(len(spots) - 1):
        (a1, y1), (a2, y2) = spots[i], spots[i + 1]
        count = n or max(2, int((abs(a2 - a1) / 12 + abs(y2 - y1) / 0.14) * detail.k))
        path += [form(lerp(a1, a2, k / count), lerp(y1, y2, k / count), lift) for k in range(count)]
    path.append(form(*spots[-1], lift))
    return tube(path, r, 4).paint(color)


def bolts(form, spots, lift, size=0.032, color=BARE):
    out = Geo()
    for a, y in spots:
        out += rivet(form(a, y, lift), form.out(a, y), size)
    return out.paint(color)


def vents(form, a, y, lift, count, color, tall=0.05, r=0.02):
    """Slots across, one under another, from a[0] to a[1]."""
    dark, light = Geo(), Geo()
    for k in range(count):
        at = y - k * tall
        dark += tube([form(lerp(a[0], a[1], i / 5), at, lift) for i in range(6)], (r * 0.9, r), 4).paint(VOID)
        light += tube([form(lerp(a[0], a[1], i / 5), at - tall * 0.42, lift + 0.008) for i in range(6)], r * 0.62, 4).paint(color)
    return dark, light


# Parts that are not panels -----------------------------------------------------------

def hose(path, r, color, n=26, ribs=True, sides=7):
    path = spline(path, n * 2 if ribs else n)
    count = len(path)
    out = tube(path, (lambda t: r * (1.0 if round(t * (count - 1)) % 2 else 0.8)) if ribs else r, sides)
    return out.paint(color)


def piston(one, two, r, shell, rod=(0.62, 0.62, 0.64)):
    one, two = np.array(one, float), np.array(two, float)
    middle = one + (two - one) * 0.56
    out = tube([one, middle], r, 9).paint(shell) + tube([middle - (two - one) * 0.02, middle + (two - one) * 0.03], r * 1.18, 9).paint(shell)
    out += tube([middle, two], r * 0.55, 8).paint(rod)
    for end in (one, two):
        out += lathe([(0, -r), (r * 0.9, -r * 0.6), (r * 1.15, 0), (r * 0.9, r * 0.6), (0, r)], 8).at(*end).paint(shell)
    return out


def lens(point, normal, size, rim, deep=0.5):
    """A round glass eye in a metal ring: (ring, glass)."""
    ring_ = lathe([(size * 1.05, -size * 0.4), (size * 1.3, -size * 0.3), (size * 1.3, size * deep), (size * 1.12, size * (deep + 0.14)), (size * 0.95, size * (deep + 0.04)), (size * 0.95, size * 0.2)], 14)
    glass = lathe([(size * 0.97, size * 0.1), (size * 0.8, size * 0.32), (size * 0.45, size * 0.46), (0, size * 0.5)], 14)
    return face_along(ring_, normal).at(*point).paint(rim), face_along(glass, normal).at(*point)


def module(w, h, d, color, edge=0.025, top=(0.9, 0.86)):
    """A small box of electronics, its back against y = 0 and facing up."""
    return box(w, d, h, top=top).bevel(edge, 2).at(0, d / 2, 0).paint(color)


def stick(geo, form, a, y, lift):
    """Puts something that faces up on a form, with its own z pointing down it."""
    point, n = form(a, y, lift), form.out(a, y)
    down = np.array((0, -1, 0)) - n * -n[1]
    down /= np.linalg.norm(down)
    side = np.cross(n, down)
    return geo.map(lambda x, h, z: point + side * x + n * h + down * z)


def glove_suit(form, y, color, ribs=17, a=(-180, 180), lift=-0.05, deep=0.018, nu=30, nv=None):
    """The padded suit that shows between the plates."""
    if detail.k < 1:  # fewer, wider ribs, each only a ridge
        ribs = max(3, round(ribs * 0.62))
        nv = ribs * 2 / detail.k
    nv = nv or ribs * 4
    skin = Plate(form, a, y, lift, 0.03, lambda u, v: deep * min(1, 1.8 * abs(math.sin(v * math.pi * ribs))) + 0.01 * abs(math.cos(u * math.pi * 12)))
    return skin.geo(nu, nv, color, inset=0.01)


def block(points, color, bevel=0.03, edge=BARE, wear=0.5):
    """An angular solid around some points, with cut edges the paint has come off."""
    solid = hull(points)
    out = solid.bevel(bevel, 1, 20)
    corners = np.array(solid.p)

    def shade(x, y, z):
        base = color(x, y, z) if callable(color) else color
        flag = 10 if base[0] >= 5 else 0
        near = np.min(np.linalg.norm(corners - np.array((x, y, z)), axis=1))
        c = edge_paint((base[0] - flag, base[1], base[2]), edge, wear * (1 if near < bevel * 2.4 else 0.35), grain(x, y, z, 3.4, 4) + 0.1)
        return (c[0] + flag, c[1], c[2])
    return out.paint(shade)


def mirrored(points):
    return list(points) + [(-x, y, z) for x, y, z in points]


# Torso ---------------------------------------------------------------------------

def bodysuit(color):
    return box(2.03, 2.01, 1.03).bevel(0.012).paint(color) + glove_suit(TORSO, (0.97, -1.0), color, 15, nu=44)


def chest_segments(shell, second, abs_=3, lift=0.05, thick=0.12, notch=0.0):
    """Two chest plates, a breastbone, collarbones and rows of plates down the belly."""
    out = Geo()
    F = lambda pts: front(TORSO, pts)
    pec = [(0.1, 0.66), (0.42, 0.72), (0.86, 0.62), (0.98, 0.4), (0.92, 0.16), (0.6, 0.02), (0.2, 0.06), (0.1, 0.18)]
    globe = lambda a, y: 0.1 * math.exp(-(((abs(a) - 26) / 22) ** 2) - ((y - 0.32) / 0.3) ** 2)
    for side in (1, -1):
        out += panel(TORSO, F([(side * x, y) for x, y in pec]), shell, lift, thick, 0.045, bulge=globe)
        out += panel(TORSO, F([(side * x, y) for x, y in ((0.16, 0.94), (0.5, 0.96), (0.72, 0.9), (0.84, 0.72), (0.44, 0.79), (0.14, 0.73))]), second, lift, thick * 0.8, 0.03)
        for x1, y1, x2, y2 in ((0.24, 0.5, 0.8, 0.44),):
            a, b = F([(side * x1, y1), (side * x2, y2)])
            out += groove(TORSO, [a, b], lift + thick + 0.1 * 0.9, 0.012)
        out += panel(TORSO, [(side * a, y) for a, y in ((50, -0.06), (62, 0.1), (100, 0.2), (112, -0.1), (104, -0.36), (56, -0.34))], second, lift, thick * 0.7, 0.03)
        for k in range(abs_):
            top = -0.03 - 0.205 * k
            shape = [(0.035, top), (0.34 - 0.02 * k, top + 0.03), (0.52 - 0.05 * k, top - 0.02), (0.5 - 0.05 * k, top - 0.17), (0.3 - 0.02 * k, top - 0.185), (0.035, top - 0.18)]
            out += panel(TORSO, F([(side * x, y) for x, y in shape]), shell, lift, thick * 0.62, 0.028, bulge=lambda a, y: 0.03 * math.exp(-(((abs(a) - 14) / 12) ** 2)))
    out += panel(TORSO, F(sym([(0, 0.7), (0.065, 0.66), (0.075, 0.14), (0, 0.04)])), second, lift, thick * 0.75, 0.02)
    return out


def chest_carapace(shell, second, metal, lift=0.08, thick=0.17, core=True):
    """One thick breastplate in three pieces, with a heavy plate over the belly."""
    out, dark = Geo(), Geo()
    F = lambda pts: front(TORSO, pts)
    out += panel(TORSO, F(sym([(0, 0.86), (0.3, 0.92), (0.44, 0.74), (0.4, 0.3), (0.22, 0.08), (0, 0.06)])), shell, lift + 0.05, thick, 0.055, bulge=lambda a, y: 0.09 * smooth((y + 0.05) / 0.5) * (1 - abs(a) / 90))
    for side in (1, -1):
        G = lambda pts: F([(side * x, y) for x, y in pts])
        out += panel(TORSO, G([(0.5, 0.9), (0.84, 0.88), (1.0, 0.6), (1.0, 0.22), (0.72, 0.02), (0.3, 0.0), (0.46, 0.24)]), shell, lift, thick, 0.05, bulge=lambda a, y: 0.07 * math.exp(-((y - 0.4) / 0.3) ** 2))
        out += groove(TORSO, G([(0.58, 0.66), (0.86, 0.6), (0.9, 0.34)]), lift + thick + 0.055, 0.013)
        out += bolts(TORSO, G([(0.62, 0.78), (0.9, 0.24), (0.52, 0.12)]), lift + thick + 0.02, 0.034, metal)
        out += panel(TORSO, [(side * a, y) for a, y in ((58, 0.16), (100, 0.3), (118, 0.2), (112, -0.34), (60, -0.4), (52, -0.1))], second, lift - 0.02, thick * 0.7, 0.035)
        d, l = vents(TORSO, (side * 66, side * 96), 0.02, lift + thick * 0.7 - 0.015, 4, metal, 0.075, 0.022)
        out, dark = out + l, dark + d
    out += panel(TORSO, F(sym([(0, 0.0), (0.26, 0.02), (0.6, -0.06), (0.56, -0.32), (0.34, -0.44), (0, -0.46)])), second, lift - 0.01, thick * 0.85, 0.045)
    out += panel(TORSO, F(sym([(0, -0.08), (0.24, -0.06), (0.28, -0.28), (0.16, -0.36), (0, -0.36)])), shell, lift + thick * 0.8, 0.05, 0.022)
    if core:
        out += panel(TORSO, F(sym([(0, 0.72), (0.14, 0.7), (0.2, 0.52), (0.1, 0.36), (0, 0.34)])), second, lift + thick + 0.12, 0.05, 0.022)
        dark += groove(TORSO, F([(-0.09, 0.6), (0.09, 0.6)]), lift + thick + 0.2, 0.013) + groove(TORSO, F([(-0.07, 0.5), (0.07, 0.5)]), lift + thick + 0.19, 0.013)
    return dark + out


def chest_chevrons(shell, second, metal, bands=4, lift=0.07, thick=0.13):
    """A keeled breastplate over bands that point down, like the plates of a samurai."""
    F = lambda pts: front(TORSO, pts)
    keel = lambda a, y: 0.15 * max(0, 1 - abs(a) / 40) * smooth((y + 0.2) / 0.5)
    out = Geo()
    for side in (1, -1):
        G = lambda pts: F([(side * x, y) for x, y in pts])
        out += panel(TORSO, G([(0.02, 0.8), (0.34, 0.92), (0.82, 0.9), (1.0, 0.62), (0.98, 0.3), (0.5, 0.2), (0.02, 0.02)]), shell, lift, thick, 0.05, bulge=keel)
        out += panel(TORSO, G([(0.12, 0.64), (0.36, 0.76), (0.76, 0.72), (0.82, 0.52), (0.42, 0.44), (0.12, 0.3)]), second, lift + thick - 0.02, 0.05, 0.022, bulge=keel)
        out += bolts(TORSO, G([(0.9, 0.42), (0.86, 0.8)]), lift + thick + 0.01, 0.036, metal)
    for k in range(bands):
        top = 0.1 - 0.15 * k
        dip = 0.16
        shape = [(-104, top + 0.08), (-60, top + 0.1), (0, top - dip), (60, top + 0.1), (104, top + 0.08), (104, top - 0.08), (60, top - 0.07), (0, top - dip - 0.18), (-60, top - 0.07), (-104, top - 0.08)]
        out += panel(TORSO, shape, shell if k % 2 else second, lift - 0.02 + 0.012 * (bands - k), thick * 0.55, 0.026)
    return out


def back_spine(shell, second, metal, lift=0.05, thick=0.1):
    R = lambda pts: rear(TORSO, pts)
    out = Geo()
    for k in range(7):
        y = 0.82 - 0.235 * k
        out += panel(TORSO, R(sym([(0, y + 0.09), (0.12, y + 0.05), (0.1, y - 0.09), (0, y - 0.12)])), second, lift + 0.02, thick, 0.025)
    for side in (1, -1):
        G = lambda pts: R([(side * x, y) for x, y in pts])
        out += panel(TORSO, G([(0.18, 0.9), (0.7, 0.92), (0.96, 0.62), (0.84, 0.22), (0.44, 0.04), (0.18, 0.12)]), shell, lift, thick, 0.045, bulge=lambda a, y: 0.05 * math.exp(-((y - 0.5) / 0.3) ** 2))
        out += panel(TORSO, G([(0.18, 0.02), (0.46, -0.06), (0.86, 0.12), (0.84, -0.22), (0.5, -0.38), (0.18, -0.32)]), second, lift, thick * 0.75, 0.035)
        out += groove(TORSO, G([(0.3, 0.72), (0.66, 0.7), (0.78, 0.4)]), lift + thick + 0.045, 0.012)
        out += bolts(TORSO, G([(0.28, 0.24), (0.7, 0.82)]), lift + thick, 0.03, metal)
    return out


def backpack(shell, second, metal, cans=True, tall=1.2, wide=1.15):
    """A power unit with cooling slots, and a canister on each side."""
    w, t = wide / 2, tall
    out = block(mirrored([(w, 0.82, 0.62), (w, 0.82 - t, 0.62), (w * 0.82, 0.7, 1.06), (w * 0.9, 0.9 - t, 1.0), (w * 0.7, 0.92, 0.66), (w * 0.66, 0.68 - t, 0.66)]), shell, 0.05)
    out += block(mirrored([(w * 0.5, 0.66, 0.98), (w * 0.42, 0.6, 1.17), (w * 0.5, -0.05, 0.98), (w * 0.42, 0.0, 1.15)]), second, 0.03)
    dark = Geo()
    for k in range(5):
        y = 0.52 - 0.105 * k
        dark += box(w * 0.62, 0.045, 0.05).at(0, y, 1.165).paint(VOID)
        out += box(w * 0.66, 0.022, 0.04).at(0, y - 0.045, 1.175).paint(metal)
    if cans:
        for x in (w + 0.13, -w - 0.13):
            out += lathe([(0, 0.62), (0.1, 0.6), (0.15, 0.52), (0.15, 0.4), (0.17, 0.39), (0.17, 0.33), (0.15, 0.32), (0.15, -0.16), (0.17, -0.17), (0.17, -0.23), (0.15, -0.24), (0.1, -0.36), (0, -0.38)], 14).at(x, 0.04, 0.84).paint(second)
            out += hose([(x, 0.62, 0.84), (x * 0.9, 0.86, 0.86), (x * 0.6, 0.84, 0.86)], 0.045, metal, 10)
    return dark + out


def collar(shell, second, high=1.18, gap=26, lift=0.05, thick=0.09, flare=0.0):
    """A stiff collar that stands up around the neck, open in front."""
    grow = lambda a, y: flare * smooth((y - 0.98) / 0.3)
    out = Geo()
    for side in (1, -1):
        out += panel(NECK, [(side * a, y) for a, y in ((gap, 0.93), (gap + 10, high - 0.04), (70, high), (120, high + 0.05), (177, high + 0.08), (177, 0.9), (90, 0.86))], shell, lift, thick, 0.03, bulge=grow)
        out += groove(NECK, [(side * (gap + 16), 1.02), (side * 90, 1.0), (side * 165, 1.05)], lift + thick + 0.004 + flare * 0.1, 0.011)
    out += panel(NECK, [(-gap + 5, 0.92), (-gap + 2, 1.04), (gap - 2, 1.04), (gap - 5, 0.92)], second, lift - 0.02, thick * 0.8, 0.02)
    return out


def hips(shell, second, metal, tassets=True, long=0.5, belt=(0.05, 0.05, 0.055), pouches=(-62, -40, 40, 62)):
    """The belt with its buckle and pouches, and plates that hang from it."""
    main, trim = Geo(), Geo()
    band = Plate(TORSO, (-180, 180), (-0.62, -0.8), 0.09, 0.07)
    main += band.geo(40, 1, worn(belt, 0.3))
    trim += panel(TORSO, front(TORSO, sym([(0, -0.58), (0.17, -0.6), (0.23, -0.71), (0.17, -0.82), (0, -0.84)])), metal, 0.11, 0.09, 0.028)
    trim += groove(TORSO, front(TORSO, [(-0.12, -0.71), (0.12, -0.71)]), 0.21, 0.012)
    for a in pouches:
        pouch = module(0.27, 0.27, 0.17, worn(tuple(c * 1.5 for c in belt), 0.4), 0.035)
        pouch += module(0.29, 0.1, 0.2, worn(tuple(c * 1.1 for c in belt), 0.4), 0.02).at(0, 0, -0.09)
        main += stick(pouch, TORSO, a, -0.74, 0.12)
        trim += stick(rivet((0, 0.21, -0.07), (0, 1, 0), 0.025), TORSO, a, -0.74, 0.12).paint(metal)
    if tassets:
        for side in (1, -1):
            trim += panel(HIPS, [(side * a, y) for a, y in ((14, -0.84), (62, -0.8), (66, -0.98 - long * 0.5), (44, -0.88 - long), (18, -1.0 - long * 0.5))], shell, 0.05, 0.08, 0.035, bulge=lambda a, y: 0.16 * smooth((-0.8 - y) / 0.6))
            trim += panel(HIPS, [(side * a, y) for a, y in ((70, -0.8), (118, -0.8), (112, -0.86 - long), (82, -0.92 - long))], second, 0.06, 0.08, 0.035, bulge=lambda a, y: 0.2 * smooth((-0.8 - y) / 0.6))
        trim += panel(HIPS, sym([(0, -0.86), (11, -0.88), (9, -1.06 - long * 0.4), (0, -1.16 - long * 0.4)]), second, 0.07, 0.07, 0.025, bulge=lambda a, y: 0.12 * smooth((-0.8 - y) / 0.6))
    return main, trim


# Arms ----------------------------------------------------------------------------

def over(geo):
    return geo.at(OVER, 0, 0)


def shoulder_blades(shell, second, metal, layers=3, size=1.0):
    """Narrow plates that overlap down the arm, each cut to a point."""
    out = Geo()
    for k in range(layers, 0, -1):
        top, low = 0.86 - 0.25 * k, 0.52 - 0.25 * k
        out += panel(DOME, [(0, top + 0.1), (88, top + 0.16), (176, top + 0.1), (170, low + 0.12), (120, low + 0.04), (92, low - 0.07), (62, low + 0.04), (8, low + 0.12)], second if k % 2 else shell, 0.02 + 0.025 * (layers - k), 0.07, 0.028)
    cap = Plate(DOME, (-16, 196), (1.297, lambda u: 0.66 - 0.2 * max(0, 1 - abs(u - 0.5) / 0.3)), 0.075, 0.08, lambda u, v: 0.075 * max(0, 1 - abs(u - 0.5) / 0.09) * smooth(v * 3) - 0.03 * smooth(abs(u - 0.5) * 3), round_top)
    out += cap.geo(26, 10, shell) + cap.edges("b", 0.02, metal, 30, 4)
    out += panel(DOME, [(36, 0.86), (90, 0.94), (144, 0.86), (134, 0.7), (90, 0.6), (46, 0.7)], second, 0.13, 0.05, 0.022)
    out += bolts(DOME, [(20, 0.8), (160, 0.8)], 0.17, 0.034, metal)
    return over(out.scale(size) if size != 1 else out)


def shoulder_block(shell, second, metal, size=1.0, rim=True, mark=None):
    """One big angular guard that stands clear of the arm."""
    top, low = 1.36, 0.3
    points = []
    for z in (-1, 1):
        points += [(-0.36, top - 0.1, 0.42 * z), (0.2, top, 0.4 * z), (0.66, top - 0.22, 0.46 * z), (0.92, 0.82, 0.62 * z), (0.86, low, 0.6 * z), (0.62, low - 0.08, 0.52 * z), (-0.36, 0.86, 0.74 * z), (0.16, 0.72, 0.8 * z), (0.5, low + 0.12, 0.76 * z)]
    out = block(points, shell, 0.055)
    if rim:  # a second plate on the outer face
        face = [(0.8, 1.1, 0.4), (0.99, 0.84, 0.5), (0.95, 0.42, 0.46), (0.9, 0.34, 0.2), (0.86, 1.06, 0.2)]
        out += block([p for x, y, z in face for p in ((x, y, z), (x, y, -z))], second, 0.03)
        for z in (-0.3, 0.3):
            out += rivet((0.98, 0.48, z), (1, 0, 0), 0.04).paint(metal)
    for z in (-0.77, 0.77):
        out += rivet((0.22, 0.98, z * 0.94), (0.2, 0.3, z), 0.05).paint(metal)
    dark = Geo()
    for k in range(3):
        dark += box(0.03, 0.035, 0.5).at(1.0 - 0.012 * k, 0.8 - 0.09 * k, 0).paint(VOID)
    if mark:
        out += mark
    return (dark + out).scale(size).at(OVER * 0.4, 0, 0)


def shoulder_sode(shell, second, metal, count=4, wide=0.62, step=0.3, cords=None):
    """Flat plates laced one under another that hang over the outer side of the arm."""
    out = Geo()
    for k in range(count):
        y = 1.12 - step * k
        x = 0.5 + 0.13 * k ** 0.8
        w = wide + 0.035 * k
        tilt = -14 + 3 * k
        shape = [(-w, step * 0.55), (w, step * 0.55), (w + 0.02, -step * 0.42), (w * 0.72, -step * 0.68), (-w * 0.72, -step * 0.68), (-w - 0.02, -step * 0.42)]
        piece = plate(shape, 0.09, 0.93).bevel(0.016).paint(shell if k % 2 == 0 else second)
        piece += plate([(-w * 0.8, 0.035), (w * 0.8, 0.035), (w * 0.8, -0.01), (-w * 0.8, -0.01)], 0.03).at(0, -step * 0.3, -0.055).paint(metal)
        for sx in (-0.72, 0.72):
            piece += rivet((sx * w, step * 0.2, -0.05), (0, 0, -1), 0.032).paint(metal)
        if cords:
            for sx in (-0.4, 0, 0.4):
                for d in (-0.035, 0.035):
                    piece += tube([(sx * w + d, step * 0.62, -0.055), (sx * w + d, step * 0.12, -0.062)], 0.022, 4).paint(cords)
        out += piece.turn(y=-90).turn(z=tilt).at(x, y, 0)
    cap = Plate(DOME, (-12, 192), (1.297, 0.78), 0.05, 0.07, None, round_top)
    return over(cap.geo(22, 7, shell) + cap.edges("b", 0.022, metal, 26, 4)) + out


def sleeve(color):
    return box(1.03, 1.91, 1.03).bevel(0.012).at(0, 0.05, 0).paint(color) + glove_suit(ARM, (0.85, -0.6), color, 13)


def bicep(shell, second, lift=0.0, thick=0.09):
    out = panel(ARM, [(28, 0.5), (152, 0.5), (146, 0.16), (110, 0.08), (70, 0.08), (34, 0.16)], shell, lift, thick, 0.035)
    return out + panel(ARM, [(-60, 0.4), (14, 0.44), (18, 0.16), (-20, 0.08), (-60, 0.14)], second, lift, thick * 0.7, 0.028)


def forearm(shell, second, metal, lift=0.02, thick=0.12, gear="launcher", flare=0.06):
    """Three plates around the forearm, and something useful on the outer one."""
    grow = lambda a, y: flare * smooth((y + 0.5) / 0.55)
    out = panel(ARM, [(34, 0.0), (90, 0.1), (146, 0.0), (140, -0.5), (116, -0.62), (64, -0.62), (40, -0.5)], shell, lift + 0.02, thick, 0.045, bulge=grow)
    out += panel(ARM, [(-48, -0.04), (26, -0.02), (32, -0.5), (0, -0.6), (-44, -0.56)], second, lift, thick * 0.75, 0.035, bulge=grow)
    out += panel(ARM, [(154, -0.02), (228, -0.04), (224, -0.56), (180, -0.6), (148, -0.5)], second, lift, thick * 0.75, 0.035, bulge=grow)
    out += panel(ARM, [(236, -0.1), (304, -0.1), (304, -0.56), (236, -0.56)], shell, lift - 0.01, thick * 0.6, 0.03, bulge=grow)
    dark = Geo()
    if gear == "launcher":
        unit = module(0.34, 0.5, 0.14, second, 0.03) + module(0.18, 0.3, 0.08, shell, 0.02).at(0, 0.13, -0.05)
        unit += tube([(-0.09, 0.09, 0.2), (-0.09, 0.09, 0.34)], 0.045, 8).paint(metal) + tube([(0.09, 0.09, 0.2), (0.09, 0.09, 0.34)], 0.045, 8).paint(metal)
        out += stick(unit, ARM, 90, -0.26, lift + thick + 0.04)
    elif gear == "vents":
        for k in range(5):  # the plate leans out further up, so each slot sits on it by itself
            y = -0.12 - 0.075 * k
            d, l = vents(ARM, (68, 112), y, lift + thick + 0.03 + grow(90, y), 1, metal, 0.075, 0.024)
            dark, out = dark + d, out + l
    elif gear == "blade":
        for z in (-0.13, 0.13):
            out += plate([(0, 0.1), (0.13, 0.0), (0.16, -0.62), (0.05, -0.92), (0, -0.6)], 0.045, 0.5).bevel(0.008).paint(metal).at(0.76, 0.02, z)
        out += stick(module(0.5, 0.4, 0.13, second, 0.03), ARM, 90, -0.2, lift + thick + 0.03)
    elif gear == "shield":
        slab = plate([(-0.44, 0.5), (0.44, 0.5), (0.56, 0.28), (0.52, -0.42), (0.26, -0.72), (-0.26, -0.72), (-0.52, -0.42), (-0.56, 0.28)], 0.12, 0.9).bevel(0.025).paint(shell)
        slab += plate([(-0.26, 0.34), (0.26, 0.34), (0.34, 0.1), (0.3, -0.3), (0.14, -0.48), (-0.14, -0.48), (-0.3, -0.3), (-0.34, 0.1)], 0.07, 0.88).bevel(0.016).at(0, 0, -0.08).paint(second)
        for x, y in ((-0.42, 0.34), (0.42, 0.34), (-0.4, -0.38), (0.4, -0.38)):
            slab += rivet((x, y, -0.06), (0, 0, -1), 0.04).paint(metal)
        out += slab.turn(y=-90).at(0.88, -0.1, 0)
    out += bolts(ARM, [(48, -0.06), (132, -0.06)], lift + thick + 0.07, 0.03, metal)
    return dark + out


def elbow(shell, metal, y=0.08):
    out = block([(0.58, y + 0.16, 0.2), (0.58, y + 0.16, -0.2), (0.6, y - 0.18, 0.17), (0.6, y - 0.18, -0.17), (0.74, y + 0.05, 0.13), (0.74, y + 0.05, -0.13), (0.72, y - 0.1, 0.08), (0.72, y - 0.1, -0.08)], shell, 0.028)
    return out + rivet((0.73, y - 0.02, 0), (1, 0, 0), 0.055).paint(metal)


def fist(shell, dark, metal, knuckles=True):
    main = loft([ring(0.53, 0.53, -0.56, 20, 6), ring(0.565, 0.565, -0.72, 20, 6), ring(0.56, 0.56, -0.98, 20, 6), ring(0.5, 0.5, -1.05, 20, 5)]).paint(dark)
    trim = Geo()
    hand = Form([(-0.5, 0.6, 0.6, 0, 6), (-1.1, 0.59, 0.59, 0, 6)])
    trim += panel(hand, [(36, -0.64), (144, -0.64), (136, -0.96), (110, -1.04), (70, -1.04), (44, -0.96)], shell, -0.02, 0.07, 0.028)
    cuff = Plate(Form([(-0.5, 0.64, 0.64, 0, 6), (-0.72, 0.62, 0.62, 0, 6)]), (-180, 180), (-0.56, -0.68), 0.0, 0.05)
    trim += cuff.geo(36, 1, metal)
    for i in range(4):
        x = -0.4 + 0.265 * i
        for index, (y, z, turn, tall, wide) in enumerate(((-0.7, -0.575, 9, 0.13, 0.24), (-0.8, -0.605, 4, 0.12, 0.22), (-0.9, -0.6, -10, 0.12, 0.225), (-0.99, -0.555, -38, 0.12, 0.21), (-1.05, -0.46, -72, 0.13, 0.19))):
            piece = box(wide, tall, 0.06, top=(0.9, 0.8)).bevel(0.016).turn(x=turn).at(x, y, z)
            if index in (0, 2, 3):
                trim += piece.paint(shell)
            else:
                main += piece.paint(dark)
        if knuckles:
            trim += box(0.2, 0.13, 0.09, top=(0.7, 0.6)).bevel(0.02).turn(x=-80).at(x, -0.69, -0.63).paint(metal)
    for x, y, turn, size in ((-0.42, -0.78, -34, 0.2), (-0.27, -0.88, -58, 0.19), (-0.11, -0.93, -74, 0.17)):
        trim += box(0.17, size, 0.08, top=(0.92, 0.9)).bevel(0.02).turn(z=-turn).at(x, y, -0.68).paint(shell)
    return main, trim


# Legs ----------------------------------------------------------------------------

def leggings(color):
    return box(1.03, 1.97, 1.03).bevel(0.012).at(0, 0.02, 0).paint(color) + glove_suit(LEG, (0.98, -0.75), color, 16)


def thigh(shell, second, metal, lift=0.0, thick=0.11, gear="holster"):
    out = panel(LEG, [(-34, 0.84), (28, 0.9), (38, 0.6), (30, 0.36), (0, 0.28), (-30, 0.36), (-40, 0.6)], shell, lift, thick, 0.04)
    out += panel(LEG, [(46, 0.9), (122, 0.9), (128, 0.56), (112, 0.3), (66, 0.26), (48, 0.4)], second, lift, thick * 0.9, 0.04)
    out += groove(LEG, [(-22, 0.72), (18, 0.76), (24, 0.52)], lift + thick + 0.004, 0.012)
    out += panel(LEG, [(140, 0.74), (212, 0.74), (208, 0.34), (144, 0.34)], shell, lift - 0.01, thick * 0.6, 0.03)
    if gear == "holster":
        unit = module(0.3, 0.44, 0.13, worn((0.045, 0.045, 0.05), 0.3), 0.03) + module(0.18, 0.2, 0.2, worn((0.09, 0.09, 0.1), 0.3), 0.03).at(0, 0, -0.28)
        out += stick(unit, LEG, 88, 0.52, lift + thick)
    elif gear == "mags":
        for a in (68, 90, 112):
            out += stick(module(0.17, 0.4, 0.13, metal, 0.022, (0.86, 0.94)), LEG, a, 0.56, lift + thick * 0.8)
    return out


def knee(shell, second, metal, y=0.1, size=1.0, point=0.0):
    out = block([(sx * x, yy, z) for sx in (-1, 1) for x, yy, z in ((0.34, 0.22, -0.58), (0.4, 0.0, -0.58), (0.28, -0.26, -0.58), (0.2, 0.24 + point, -0.8), (0.24, 0.02, -0.88), (0.13, -0.22, -0.8))], shell, 0.04)
    out += block([(sx * x, yy, z) for sx in (-1, 1) for x, yy, z in ((0.13, 0.13, -0.8), (0.15, 0.0, -0.88), (0.08, -0.13, -0.8), (0.1, 0.1, -0.9), (0.1, -0.02, -0.93), (0.05, -0.1, -0.88))], second, 0.02)
    for x in (-0.31, 0.31):
        out += rivet((x, 0.02, -0.72), (x * 2, 0, -1), 0.036).paint(metal)
    out = out.scale(size, size, 1).at(0, y, 0)
    return out + panel(LEG, [(58, y + 0.16), (122, y + 0.16), (112, y - 0.18), (68, y - 0.18)], second, -0.01, 0.08, 0.03) + bolts(LEG, [(90, y)], 0.075, 0.07, metal)


def shin(shell, second, metal, lift=0.02, thick=0.12, ridge=0.07, vents_=False):
    keel = lambda a, y: ridge * max(0, 1 - abs(a) / 16)
    out = panel(LEG, [(-38, -0.12), (-16, -0.06), (16, -0.06), (38, -0.12), (42, -0.42), (28, -0.74), (0, -0.8), (-28, -0.74), (-42, -0.42)], shell, lift, thick, 0.04, bulge=keel)
    for a, sign in ((0, 1), (0, -1)):
        out += panel(LEG, [(a + sign * p, y) for p, y in ((50, -0.14), (118, -0.12), (126, -0.44), (112, -0.76), (44, -0.78), (54, -0.44))], second, lift, thick * 0.8, 0.035)
        out += groove(LEG, [(sign * 66, -0.28), (sign * 106, -0.28), (sign * 98, -0.6)], lift + thick * 0.8 + 0.004, 0.012)
    out += panel(LEG, [(136, -0.1), (180, -0.04), (224, -0.1), (220, -0.62), (180, -0.72), (140, -0.62)], shell, lift, thick * 0.75, 0.035, bulge=lambda a, y: 0.06 * math.exp(-((y + 0.25) / 0.2) ** 2))
    dark = Geo()
    if vents_:
        d, l = vents(LEG, (156, 204), -0.2, lift + thick * 0.75 + 0.05, 4, metal, 0.08, 0.022)
        dark, out = d, out + l
    out += bolts(LEG, [(-32, -0.2), (32, -0.2)], lift + thick, 0.03, metal)
    return dark + out


def boot(shell, second, dark, metal, toe=0.95, heavy=0.0):
    """A thick sole, a boxy upper and a plate over the toes."""
    h = heavy
    main = loft([ring(0.56, 0.57, -0.66, 20, 6), ring(0.57, 0.6, -0.86, 20, 6, z=-0.03), ring(0.57, 0.62, -1.0, 20, 5, z=-0.06)]).paint(dark)
    sole = []
    for y, grow in ((-1.06, 0.0), (-0.93, 0.03)):
        sole += [(0.5 + grow + h, y, 0.62 + grow), (0.58 + grow + h, y, 0.3), (0.6 + grow + h, y, -0.5), (0.4 + grow + h, y, -toe - grow), (0.0, y, -toe - 0.06 - grow)]
    trim = block(mirrored(sole), second, 0.025)
    for k in range(5):  # tread
        main += box(1.24 + 2 * h, 0.05, 0.05).at(0, -1.0, 0.4 - 0.26 * k).paint(VOID)
    cap = [(0.55 + h, -0.94, -0.42), (0.38 + h, -0.94, -toe + 0.03), (0.5 + h, -0.7, -0.44), (0.32 + h, -0.78, -toe + 0.12), (0.42, -0.62, -0.5), (0.0, -0.94, -toe - 0.03), (0.0, -0.76, -toe + 0.08)]
    trim += block(mirrored(cap), shell, 0.035)
    bridge = [(0.4, -0.6, -0.58), (0.34, -0.7, -0.78), (0.36, -0.52, -0.62), (0.26, -0.62, -0.74)]
    trim += block(mirrored(bridge), second, 0.02)
    trim += block([(sx * x, y, z) for sx in (-1, 1) for x, y, z in ((0.56 + h, -0.94, 0.62), (0.5 + h, -0.66, 0.64), (0.56 + h, -0.94, 0.24), (0.58 + h, -0.72, 0.3), (0.4, -0.94, 0.72 + h), (0.36, -0.68, 0.7))], shell, 0.03)
    for x in (-0.6 - h, 0.6 + h):
        trim += rivet((x, -0.8, -0.06), (x, 0, 0), 0.07, 8).paint(metal)
    return main, trim
