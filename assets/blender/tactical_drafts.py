"""Draft suits to choose from, second round: three futuristic takes on each floor's armour."""

import math

import numpy as np

import tactical as T
from kit import Geo, box, lathe, plate, rad, ring, smooth, spline, tube
from knight import VOID, Form, Plate, cape, cloth, face_along, grain, lerp, rivet, strap, torn, worn
from suit import ARM, DOME, HIPS, LEG, NECK, TORSO, Suit, round_top
from tactical import BARE, block, bolts, box as _box, groove, hose, lens, mirrored, module, panel, piston, stick, sym, vents

ALL = {}


def draft(fn):
    ALL[fn.__name__] = fn
    return fn


class Armour(Suit):
    def put(self, slot, limb, side=None, **kinds):
        for each in [limb] if limb in ("Head", "Torso") else ["Right " + limb, "Left " + limb]:
            if side and not each.startswith(side):
                continue
            for kind, geo in kinds.items():
                if geo and geo.p:
                    self.parts[slot, each, kind] += geo.mirror() if each.startswith("Left") else geo

    def finish(self, model):
        for (slot, limb, kind), geo in self.parts.items():
            if geo.f:
                model.add("%s_%s" % (self.name, slot), limb, kind, geo, soft=80 if kind == "Cape" else 30, limit=60000)


class Look:
    """The colours of a suit."""

    def __init__(self, shell, second, metal, suit=(0.045, 0.045, 0.052), glass=(0.02, 0.02, 0.025), dirt=0.3, rust=0.0, seed=0):
        self.shell, self.second, self.metal = worn(shell, dirt, rust, seed), worn(second, dirt, rust, seed + 2), worn(metal, dirt, rust, seed + 5)
        self.suit, self.glass = worn(suit, 0.3, 0, seed + 7), glass


def add(*groups):
    """Adds up tuples of parts."""
    out = [Geo() for _ in groups[0]]
    for group in groups:
        out = [a + (b or Geo()) for a, b in zip(out, group)]
    return out


# Helmets --------------------------------------------------------------------------

HEAD = Form([(0.86, 0.003, 0.003, 0.05, 2), (0.83, 0.22, 0.26, 0.05, 2), (0.69, 0.47, 0.55, 0.05, 2.1), (0.42, 0.63, 0.72, 0.03, 2.3), (0.06, 0.68, 0.76, 0.01, 2.5),
             (-0.3, 0.665, 0.75, 0, 2.5), (-0.6, 0.6, 0.7, -0.01, 2.5), (-0.84, 0.56, 0.62, 0, 2.4)])
WIDE = Form([(0.84, 0.003, 0.003, 0.05, 2.2), (0.81, 0.3, 0.32, 0.05, 2.2), (0.68, 0.56, 0.6, 0.04, 2.4), (0.42, 0.7, 0.77, 0.02, 2.7), (0.06, 0.745, 0.82, 0, 3),
             (-0.3, 0.74, 0.82, 0, 3), (-0.6, 0.69, 0.78, 0, 3), (-0.84, 0.62, 0.7, 0, 2.8)])


def two(form, spots, color, **how):
    """A panel on each side of the face."""
    return panel(form, spots, color, **how) + panel(form, [(-a, y) for a, y in spots], color, **how)


def skull(form, color, low=-0.8, lift=-0.015):
    return Plate(form, (-180, 180), (form.y[-1], low), lift, 0.05, None, lambda v: 0.6 * v + 0.4 * round_top(v)).geo(44, 18, color)


def crown(form, color, edge, low, lift=0.03, ridge=0.05, wide=0.022):
    """The top half. low is a list of (angle, y) along its lower edge, from the front to the back."""
    angles, ys = [p[0] for p in low], [p[1] for p in low]
    bottom = lambda u: float(np.interp(abs(u - 0.5) * 360, angles, ys))
    top = Plate(form, (-180, 180), (form.y[-1], bottom), lift, 0.06, lambda u, v: ridge * max(0, 1 - min(abs(u - 0.5), u, 1 - u) / wide) * smooth(v * 3), round_top)
    return top.geo(72, 11, color) + top.edges("b", 0.018, edge, 72, 4)


def ear(form, shell, metal, a=90, y=0.0, size=0.2, lift=0.03):
    disc = lathe([(size, 0), (size, 0.07), (size * 0.86, 0.1), (size * 0.6, 0.1), (size * 0.55, 0.06), (0, 0.06)], 18).paint(shell)
    disc += lathe([(size * 0.4, 0.05), (size * 0.36, 0.13), (0, 0.14)], 6).paint(metal)
    return stick(disc, form, a, y, lift) + stick(disc, form, -a, y, lift)


def neck(color, low=-0.98):
    """The padded suit between the helmet and the shoulders."""
    form = Form([(-0.3, 0.6, 0.64, 0, 2.4), (-0.7, 0.58, 0.6, 0, 2.4), (-1.0, 0.72, 0.64, 0, 2.6)])
    return T.glove_suit(form, (-0.4, low), color, 6, nu=40, lift=0.0)


def night_mask(c):
    """Narrow eyes under a hard brow, and a chin of plates."""
    shell = skull(HEAD, c.second)
    shell += crown(HEAD, c.shell, c.metal, [(0, 0.2), (20, 0.33), (58, 0.44), (76, 0.24), (100, 0.2), (130, -0.1), (180, -0.24)], 0.035, 0.07, 0.03)
    shell += two(HEAD, [(3, 0.19), (20, 0.32), (54, 0.45), (68, 0.33), (50, 0.23), (22, 0.12), (7, 0.02), (3, 0.06)], c.shell, lift=0.05, thick=0.1, chamfer=0.03)
    glass = two(HEAD, [(10, 0.05), (24, 0.11), (50, 0.215), (54, 0.15), (40, 0.05), (18, -0.01)], (0.72, 0.75, 0.8), lift=0.01, thick=0.03, chamfer=0.008, wear=0)
    shell += two(HEAD, [(13, -0.05), (40, 0.01), (62, 0.16), (78, 0.17), (82, -0.1), (70, -0.42), (46, -0.64), (28, -0.6), (20, -0.3)], c.shell, lift=0.03, thick=0.08, chamfer=0.035, bulge=lambda a, y: 0.05 * math.exp(-(((abs(a) - 48) / 18) ** 2) - ((y + 0.06) / 0.16) ** 2))
    shell += panel(HEAD, sym([(0, 0.05), (5, 0.02), (9, -0.16), (17, -0.34), (24, -0.62), (12, -0.78), (0, -0.8)]), c.second, 0.05, 0.08, 0.028, bulge=lambda a, y: 0.09 * smooth((-0.3 - y) / 0.25) + 0.05 * max(0, 1 - abs(a) / 9))
    main = Geo()
    for sign in (1, -1):
        for k in range(3):
            main += groove(HEAD, [(sign * (4.5 + 2 * k), -0.36 - 0.1 * k), (sign * (15 + 2.5 * k), -0.4 - 0.1 * k)], 0.215 + 0.004 * k, 0.017)
        shell += groove(HEAD, [(sign * 34, -0.12), (sign * 60, -0.04), (sign * 64, -0.3)], 0.135, 0.011)
    # plates over the top of the skull, with a low crest between them
    shell += two(HEAD, [(12, 0.5), (44, 0.56), (54, 0.7), (34, 0.78), (14, 0.74)], c.second, lift=0.035, thick=0.05, chamfer=0.025)
    shell += two(HEAD, [(82, 0.34), (124, 0.16), (132, 0.5), (96, 0.72), (74, 0.62)], c.second, lift=0.05, thick=0.06, chamfer=0.025)
    shell += ear(HEAD, c.second, c.metal, 84, -0.02, 0.15, 0.06)
    return main + neck(c.suit), shell, glass


def hood(color, lining, seed=4):
    """A deep hood, cut in panels."""
    form = Form([(1.1, 0.003, 0.003, 0.2, 2), (1.04, 0.2, 0.22, 0.18, 2), (0.84, 0.52, 0.64, 0.1, 2.1), (0.55, 0.76, 0.88, 0.05, 2.2), (0.1, 0.83, 0.93, 0.03, 2.3), (-0.4, 0.83, 0.9, 0.03, 2.4), (-0.7, 0.95, 0.9, 0.02, 2.6), (-0.98, 1.2, 0.94, 0, 3)])
    opening = lambda v: 3 + 50 * smooth((v - 0.2) / 0.22)

    def drape(u, v):
        x = abs(u - 0.5) * 2
        return 0.022 * math.sin(v * 15 + x * 5) * (0.4 + v) + 0.09 * smooth((x - 0.84) / 0.16) * (1 - 0.6 * v)
    cover = Plate(form, (opening, lambda v: 360 - opening(v)), (1.1, lambda u: -0.92 - 0.12 * (1 - abs(2 * u - 1))), 0.0, 0.05, drape, lambda v: 0.55 * v + 0.45 * round_top(v))
    main = cover.geo(46, 22, lambda *p: tuple(k * (0.75 + 0.5 * smooth((p[1] + 1) / 1.4)) for k in color(*p)), back=True)
    main += cover.edges("lr", 0.04, lining, 60)
    for u in (0.3, 0.7):
        main += cover.line([(u, 0.12), (u + (0.5 - u) * 0.1, 0.5), (u, 1.0)], 0.013, lining, 26)
    return main


def ghost_mask(c):
    """One big eye and two small ones, and a breathing mask."""
    shell = skull(HEAD, c.second)
    shell += panel(HEAD, sym([(0, 0.6), (34, 0.58), (56, 0.4), (62, 0.1), (48, -0.06), (20, -0.1), (0, -0.04)]), c.shell, 0.0, 0.07, 0.035, bulge=lambda a, y: 0.05 * max(0, 1 - abs(a) / 12))
    main, glass = Geo(), Geo()
    for a, y, size in ((-24, 0.16, 0.155), (17, 0.24, 0.085), (33, 0.1, 0.07)):
        rim, eye = lens(HEAD(a, y, 0.075), HEAD.out(a, y), size, c.metal)
        shell, glass = shell + rim, glass + eye.paint((0.13, 0.05, 0.2))
    shell += block(mirrored([(0.3, -0.12, -0.74), (0.36, -0.5, -0.66), (0.17, -0.16, -0.98), (0.2, -0.5, -0.96), (0.12, -0.66, -0.8), (0.3, -0.62, -0.62), (0.1, -0.06, -0.86)]), c.shell, 0.035)
    for k in range(4):
        main += box(0.2, 0.026, 0.05).at(0, -0.24 - 0.07 * k, -0.975).paint(VOID)
    for sign in (1, -1):
        can = lathe([(0.0, 0.2), (0.12, 0.2), (0.15, 0.17), (0.15, 0.06), (0.17, 0.05), (0.17, -0.02), (0.13, -0.05)], 16).paint(c.second)
        can += lathe([(0.1, 0.21), (0.1, 0.225), (0, 0.225)], 6).paint(c.metal)
        n = np.array((sign * 0.72, -0.18, -0.66))
        shell += face_along(can, n / np.linalg.norm(n)).at(sign * 0.33, -0.42, -0.74)
        shell += two(HEAD, [(64, 0.3), (92, 0.34), (96, -0.3), (70, -0.4), (58, -0.1)], c.shell, lift=0.0, thick=0.06, chamfer=0.028)
    return main + neck(c.suit), shell, glass


def riot_helm(c):
    """A wide dark visor between a heavy brow and a heavier jaw."""
    shell = skull(WIDE, c.second)
    shell += crown(WIDE, c.shell, c.metal, [(0, 0.44), (60, 0.44), (96, 0.3), (120, 0.0), (180, -0.16)], 0.03, 0.0)
    glass = panel(WIDE, sym([(0, 0.36), (46, 0.38), (74, 0.3), (78, 0.02), (52, -0.1), (0, -0.14)]), c.glass, 0.015, 0.03, 0.012, wear=0)
    shell += panel(WIDE, sym([(0, 0.6), (40, 0.64), (78, 0.54), (96, 0.34), (88, 0.24), (46, 0.35), (0, 0.31)]), c.shell, 0.06, 0.14, 0.05)
    shell += panel(WIDE, sym([(0, -0.1), (22, -0.1), (50, -0.05), (80, 0.06), (98, 0.02), (102, -0.4), (70, -0.66), (34, -0.82), (0, -0.84)]), c.shell, 0.04, 0.13, 0.05, bulge=lambda a, y: 0.1 * max(0, 1 - abs(a) / 38) * smooth((-0.05 - y) / 0.3))
    main = Geo()
    for sign in (1, -1):
        d, l = vents(WIDE, (sign * 12, sign * 32), -0.32, 0.25, 4, c.metal, 0.09, 0.026)
        main, shell = main + d, shell + l
        shell += bolts(WIDE, [(sign * 72, 0.42), (sign * 88, -0.2), (sign * 62, -0.5)], 0.18, 0.042, c.metal)
    for k in range(5):  # a low armoured ridge
        a = rad(-38 + 32 * k)
        shell += _box(0.26, 0.15, 0.34, top=(0.6, 0.86)).bevel(0.025).turn(x=math.degrees(a)).at(0, 0.03 + 0.86 * math.cos(a), 0.05 + 0.84 * math.sin(a)).paint(c.second if k % 2 else c.shell)
    shell += ear(WIDE, c.second, c.metal, 100, 0.1, 0.17, 0.08)
    return main + neck(c.suit), shell, glass


def ronin_helm(c, crest=True):
    """A sharp crown with a wide neck guard, and a half mask under a dark visor."""
    shell = skull(HEAD, c.second)
    shell += crown(HEAD, c.shell, c.metal, [(0, 0.26), (30, 0.34), (80, 0.26), (100, 0.06), (180, -0.1)], 0.05, 0.08, 0.02)
    for a in (28, 58, 90, 125, 155):
        for sign in (1, -1):
            shell += groove(HEAD, [(sign * a, 0.8), (sign * a, 0.62), (sign * a, 0.4), (sign * a, 0.24)], 0.056, 0.016, c.metal, 5)
    glass = panel(HEAD, sym([(0, 0.2), (34, 0.28), (66, 0.2), (70, 0.04), (36, 0.0), (0, -0.06)]), c.glass, 0.01, 0.03, 0.01, wear=0)
    bill = [(sx * x, y, z) for sx in (1, -1) for x, y, z in ((0.0, 0.32, -0.98), (0.36, 0.36, -0.86), (0.66, 0.34, -0.48), (0.0, 0.42, -0.76), (0.56, 0.44, -0.44))]
    shell += block(bill, c.shell, 0.025)
    guard = Form([(0.2, 0.74, 0.82, 0.02, 2.3), (-0.2, 0.92, 1.0, 0.05, 2.4), (-0.55, 1.12, 1.14, 0.08, 2.6)])
    for k in range(3):
        y = 0.14 - 0.21 * k
        shell += panel(guard, [(64 + 4 * k, y), (180, y + 0.04), (296 - 4 * k, y), (300 - 4 * k, y - 0.24), (180, y - 0.24), (60 + 4 * k, y - 0.24)], c.shell if k % 2 == 0 else c.second, 0.03 - 0.016 * k, 0.06, 0.024)
        shell += bolts(guard, [(76 + 26 * i, y - 0.06) for i in range(9)], 0.09 - 0.016 * k, 0.026, c.metal)
    shell += panel(HEAD, sym([(0, -0.08), (14, -0.12), (40, -0.02), (64, 0.0), (68, -0.3), (46, -0.6), (20, -0.76), (0, -0.78)]), c.shell, 0.03, 0.09, 0.035, bulge=lambda a, y: 0.16 * max(0, 1 - abs(a) / 26) * math.exp(-((y + 0.42) / 0.26) ** 2) + 0.04 * max(0, 1 - abs(a) / 8))
    main = Geo()
    for sign in (1, -1):
        for k in range(4):
            main += groove(HEAD, [(sign * (5 + 6.5 * k), -0.4 + 0.02 * k), (sign * (4 + 6 * k), -0.56 + 0.03 * k)], 0.25 - 0.025 * k, 0.018)
        shell += tube([HEAD(sign * a, y, 0.16) for a, y in ((22, -0.2), (40, -0.14), (56, -0.16))], 0.02, 4).paint(c.metal)
        if crest:
            blade = plate([(0.05, 0.0), (0.17, 0.0), (0.5, 0.42), (0.98, 1.0), (0.42, 0.56), (0.12, 0.24)], 0.07, 0.6).bevel(0.01)
            shell += (blade if sign > 0 else blade.mirror()).turn(x=8).at(0, 0.5, -0.86).paint(c.metal)
    shell += block(mirrored([(0.1, 0.42, -0.86), (0.13, 0.62, -0.84), (0.0, 0.74, -0.84), (0.06, 0.46, -0.98), (0.07, 0.6, -0.96)]), c.metal, 0.015)
    return main + neck(c.suit), shell, glass


def vanguard_helm(c):
    """Round and closed, with one big golden visor that narrows to the chin."""
    shell = skull(WIDE, c.second)
    shell += crown(WIDE, c.shell, c.metal, [(0, 0.4), (40, 0.42), (70, 0.34), (94, 0.0), (130, -0.3), (180, -0.36)], 0.05, 0.0)
    glass = panel(WIDE, sym([(0, 0.4), (36, 0.4), (62, 0.3), (68, 0.08), (44, -0.06), (24, -0.26), (0, -0.3)]), c.glass, 0.0, 0.05, 0.02, wear=0, bulge=lambda a, y: 0.05 * math.cos(rad(a)) * math.exp(-((y - 0.1) / 0.3) ** 2))
    shell += two(WIDE, [(0, 0.56), (40, 0.56), (72, 0.42), (80, 0.1), (68, 0.06), (62, 0.3), (36, 0.41), (0, 0.41)], c.second, lift=0.06, thick=0.09, chamfer=0.03)
    shell += two(WIDE, [(30, -0.22), (48, -0.04), (74, 0.06), (92, 0.0), (94, -0.44), (66, -0.7), (40, -0.76), (26, -0.5)], c.shell, lift=0.04, thick=0.13, chamfer=0.045)
    shell += panel(WIDE, sym([(0, -0.34), (22, -0.3), (22, -0.52), (30, -0.8), (0, -0.84)]), c.second, 0.05, 0.12, 0.035, bulge=lambda a, y: 0.06 * smooth((-0.3 - y) / 0.3))
    main = Geo()
    for sign in (1, -1):
        d, l = vents(WIDE, (sign * 40, sign * 58), -0.3, 0.165, 4, c.metal, 0.085, 0.024)
        main, shell = main + d, shell + l
        main += groove(WIDE, [(sign * 6, -0.5), (sign * 15, -0.48)], 0.22, 0.024) + groove(WIDE, [(sign * 7, -0.61), (sign * 18, -0.59)], 0.225, 0.024)
        shell += groove(WIDE, [(sign * 18, 0.62), (sign * 24, 0.76)], 0.09, 0.014)
    ridge = [(0.13, 0.6, -0.78), (0.1, 0.88, -0.5), (0.1, 0.99, 0.05), (0.13, 0.74, 0.72), (0.16, 0.84, 0.0), (0.06, 1.05, -0.05), (0.05, 0.92, -0.52), (0.05, 0.86, 0.66)]
    shell += block(mirrored(ridge), c.shell, 0.03)
    pod = _box(0.42, 0.13, 0.5, top=(0.8, 0.8)).bevel(0.03).paint(c.second) + _box(0.2, 0.06, 0.3).bevel(0.015).at(0, 0.08, 0).paint(c.metal)
    shell += stick(pod, WIDE, 98, 0.12, 0.12) + stick(pod, WIDE, -98, 0.12, 0.12)
    return main + neck(c.suit), shell, glass


def fiend_helm(c, glow=(0.42, 0.03, 0.02)):
    """A machine with a demon's face: slanted eyes, a barred jaw and steel horns."""
    shell = skull(WIDE, c.second)
    shell += crown(WIDE, c.shell, c.metal, [(0, 0.34), (30, 0.44), (70, 0.4), (96, 0.1), (180, -0.2)], 0.03, 0.06, 0.02)
    shell += two(WIDE, [(3, 0.16), (16, 0.24), (40, 0.44), (66, 0.52), (76, 0.34), (54, 0.24), (26, 0.06), (6, -0.02)], c.shell, lift=0.06, thick=0.16, chamfer=0.05)
    glass = two(WIDE, [(12, 0.01), (28, 0.09), (56, 0.25), (62, 0.14), (40, 0.0), (20, -0.07)], glow, lift=0.02, thick=0.03, chamfer=0.01, wear=0)
    shell += two(WIDE, [(24, -0.14), (46, -0.04), (76, 0.12), (94, 0.1), (96, -0.34), (78, -0.6), (52, -0.52), (36, -0.3)], c.shell, lift=0.05, thick=0.14, chamfer=0.045, bulge=lambda a, y: 0.06 * math.exp(-(((abs(a) - 52) / 16) ** 2) - ((y + 0.12) / 0.14) ** 2))
    shell += panel(WIDE, sym([(0, 0.02), (6, -0.02), (13, -0.2), (0, -0.26)]), c.shell, 0.09, 0.12, 0.03)
    jaw = lambda a, y: 0.17 * max(0, 1 - abs(a) / 58)
    shell += panel(WIDE, sym([(0, -0.62), (26, -0.56), (50, -0.6), (66, -0.72), (36, -0.9), (0, -0.96)]), c.shell, 0.05, 0.13, 0.04, bulge=jaw)
    main = panel(WIDE, sym([(0, -0.28), (34, -0.3), (44, -0.6), (0, -0.66)]), VOID, 0.0, 0.05, 0.01, wear=0, bulge=jaw)
    for k in range(7):  # teeth: steel bars
        a = -30 + 10 * k
        shell += tube([WIDE(a, y, 0.09 + jaw(a, y)) for y in (-0.24, -0.4, -0.6)], 0.036, 6).paint(c.metal)
    for sign in (1, -1):
        tusk = [WIDE(sign * 38, -0.6, 0.24), WIDE(sign * 42, -0.42, 0.36), WIDE(sign * 38, -0.18, 0.38)]
        shell += tube(spline(tusk, 8), lambda t: 0.08 * (1 - t) ** 0.8, 6).paint(c.metal)
        horn = [(sign * 0.4, 0.58, -0.5), (sign * 0.66, 0.86, -0.62), (sign * 0.86, 1.24, -0.5), (sign * 0.84, 1.62, -0.24)]
        shell += tube(spline(horn, 16), lambda t: (0.17 * (1 - t) ** 0.8, 0.12 * (1 - t) ** 0.8), 5, square=True).paint(c.metal)
        for k in range(3):
            p, q = spline(horn, 16)[2 + 3 * k], spline(horn, 16)[3 + 3 * k]
            shell += tube([p, p + (q - p) * 0.6], 0.185 - 0.03 * k, 6).paint(c.second)
        shell += bolts(WIDE, [(sign * 60, 0.42), (sign * 84, -0.1), (sign * 78, -0.42)], 0.2, 0.044, c.metal)
    shell += ear(WIDE, c.second, c.metal, 104, 0.0, 0.2, 0.06)
    return main + neck(c.suit), shell, glass


def titan_helm(c):
    """A low heavy dome with a slit all the way across, a lamp, and hoses to the back."""
    shell = skull(WIDE, c.second)
    shell += crown(WIDE, c.shell, c.metal, [(0, 0.3), (60, 0.34), (96, 0.3), (124, 0.0), (180, -0.2)], 0.06, 0.0)
    glass = panel(WIDE, sym([(0, 0.2), (50, 0.24), (86, 0.26), (88, 0.08), (50, 0.02), (16, -0.04), (0, -0.04)]), c.glass, 0.0, 0.04, 0.014, wear=0)
    shell += panel(WIDE, sym([(0, 0.5), (34, 0.52), (76, 0.5), (104, 0.4), (98, 0.24), (52, 0.22), (0, 0.17)]), c.shell, 0.09, 0.14, 0.05)
    shell += two(WIDE, [(16, -0.02), (50, 0.05), (90, 0.1), (104, 0.06), (104, -0.44), (72, -0.7), (44, -0.7), (24, -0.4)], c.shell, lift=0.05, thick=0.14, chamfer=0.05)
    shell += block(mirrored([(0.18, 0.02, -0.86), (0.28, -0.4, -0.84), (0.12, -0.02, -1.02), (0.2, -0.36, -1.1), (0.16, -0.62, -1.02), (0.27, -0.7, -0.8), (0.1, -0.76, -0.82)]), c.second, 0.035)
    main = Geo()
    for k in range(4):
        main += box(0.24 - 0.02 * k, 0.03, 0.06).at(0, -0.28 - 0.085 * k, -1.09 + 0.012 * k).paint(VOID)
    for sign in (1, -1):
        main += hose([(sign * 0.24, -0.5, -0.92), (sign * 0.58, -0.62, -0.92), (sign * 0.92, -0.56, -0.42), (sign * 0.84, -0.6, 0.3), (sign * 0.5, -0.74, 0.76)], 0.085, worn((0.06, 0.06, 0.065), 0.3), 24)
        shell += bolts(WIDE, [(sign * 30, 0.36), (sign * 64, 0.36), (sign * 92, -0.1), (sign * 70, -0.44)], 0.225, 0.045, c.metal)
    rim, eye = lens((0.72, 0.6, -0.46), (0.1, 0, -1), 0.13, c.metal, 0.8)  # the lamp
    shell += rim + _box(0.3, 0.3, 0.36, top=(0.8, 0.9)).bevel(0.03).at(0.72, 0.6, -0.26).paint(c.second)
    glass += eye.paint((0.75, 0.72, 0.62))
    for k in range(3):
        shell += groove(WIDE, [(-40 + 34 * k, 0.56), (-40 + 34 * k, 0.72)], 0.09, 0.016)
    return main + neck(c.suit), shell, glass


def diver_helm(c):
    """A pressure dome: thick glass behind bars, bolted into the suit."""
    dome = Form([(0.86, 0.003, 0.003, 0, 2), (0.82, 0.32, 0.32, 0, 2), (0.66, 0.6, 0.6, 0, 2), (0.36, 0.8, 0.8, 0, 2), (0.0, 0.86, 0.86, 0, 2), (-0.36, 0.84, 0.84, 0, 2.1), (-0.7, 0.86, 0.86, 0, 2.3), (-0.95, 0.96, 0.92, 0, 2.6)])
    whole = Plate(dome, (-180, 180), (0.86, -0.95), 0.0, 0.05, None, lambda v: 0.6 * v + 0.4 * round_top(v))
    shell = whole.geo(48, 20, c.shell)
    main, middle, r = Geo(), np.array((0, 0.02, -0.8)), 0.56
    loop = lambda size, z, n=28: [(size * math.cos(rad(i * 360 / n)), 0.02 + size * 0.86 * math.sin(rad(i * 360 / n)), z) for i in range(n)]
    shell += tube(loop(r, -0.86), (0.13, 0.13), 8, closed=True, up=(0, 0, 1)).paint(c.metal) + tube(loop(r, -0.97), 0.06, 6, closed=True, up=(0, 0, 1)).paint(c.second)
    glass = lathe([(r * 0.98, 0), (r * 0.8, 0.1), (r * 0.45, 0.17), (0, 0.19)], 24).turn(x=-90).scale(1, 0.86, 1).at(0, 0.02, -0.86).paint(c.glass)
    for i in range(12):
        x, y, z = loop(r, -0.985, 12)[i]
        shell += rivet((x, y, z), (0, 0, -1), 0.05).paint(c.metal)
    for x in (-0.3, -0.1, 0.1, 0.3):
        h = 0.86 * math.sqrt(max(r * r - x * x, 0))
        shell += tube(spline([(x, 0.02 + h, -0.96), (x, 0.02 + h * 0.5, -1.13), (x, 0.02 - h * 0.5, -1.13), (x, 0.02 - h, -0.96)], 10), 0.032, 6).paint(c.metal)
    shell += tube(spline([(-r, 0.02, -0.96), (-0.3, 0.02, -1.15), (0.3, 0.02, -1.15), (r, 0.02, -0.96)], 10), 0.032, 6).paint(c.metal)
    for a in (55, 90, 125, 180, 235, 270, 305):
        shell += tube([dome(a, y, 0.02) for y in (0.8, 0.6, 0.3, 0.0, -0.4, -0.7)], (0.05, 0.03), 4, square=True).paint(c.second)
        shell += bolts(dome, [(a, 0.5), (a, 0.1), (a, -0.3)], 0.055, 0.034, c.metal)
    cap = lathe([(0.2, 0), (0.2, 0.09), (0.15, 0.12), (0.15, 0.2), (0, 0.22)], 12).at(0, 0.84, 0).paint(c.metal)
    shell += cap
    for sign in (1, -1):
        rim, eye = lens(dome(sign * 88, 0.12, 0.02), dome.out(sign * 88, 0.12), 0.2, c.metal)
        shell, glass = shell + rim, glass + eye.paint(c.glass)
        main += hose([(sign * 0.3, 0.52, 0.72), (sign * 0.5, 0.34, 1.05), (sign * 0.62, -0.3, 1.16), (sign * 0.6, -0.9, 0.98)], 0.1, worn((0.055, 0.055, 0.06), 0.3), 20)
    return main, shell, glass


def warden_helm(c):
    """Tall and narrow: a single slit that splits in two over the eyes."""
    shell = skull(HEAD, VOID)
    shell += crown(HEAD, c.shell, c.metal, [(0, 0.34), (18, 0.36), (58, 0.42), (90, 0.1), (130, -0.3), (180, -0.42)], 0.05, 0.12, 0.024)
    glass = two(HEAD, [(0, -0.12), (4, -0.06), (22, 0.12), (56, 0.28), (60, 0.17), (28, -0.01), (9, -0.2), (6, -0.62), (0, -0.62)], c.glass, lift=0.0, thick=0.04, chamfer=0.01, wear=0)
    shell += two(HEAD, [(0, 0.0), (20, 0.18), (52, 0.35), (62, 0.42), (40, 0.5), (0, 0.5)], c.shell, lift=0.06, thick=0.1, chamfer=0.035, bulge=lambda a, y: 0.07 * max(0, 1 - abs(a) / 9))
    keel = lambda a, y: 0.13 * max(0, 1 - abs(a) / 46) * smooth((0.1 - y) / 0.4)
    shell += two(HEAD, [(8, -0.28), (26, -0.08), (58, 0.1), (84, 0.16), (92, -0.2), (72, -0.6), (40, -0.86), (8, -0.94)], c.shell, lift=0.05, thick=0.1, chamfer=0.04, bulge=keel)
    main = Geo()
    for sign in (1, -1):
        shell += two(HEAD, [(40, -0.1), (62, 0.0), (74, -0.2), (60, -0.5), (44, -0.56)], c.second, lift=0.13, thick=0.05, chamfer=0.02, bulge=keel) if sign > 0 else Geo()
        for k in range(4):
            main += groove(HEAD, [(sign * 14, -0.36 - 0.11 * k), (sign * 30, -0.3 - 0.11 * k)], 0.165 + keel(20, -0.4), 0.018)
    shell += two(HEAD, [(70, 0.5), (116, 0.3), (126, 0.62), (92, 0.82)], c.second, lift=0.07, thick=0.06, chamfer=0.025)
    shell += ear(HEAD, c.second, c.metal, 88, 0.0, 0.15, 0.06)
    return main + neck(c.suit), shell, glass


# Whole suits -------------------------------------------------------------------------

def limbs(s, c, shoulder, arm=None, leg=None, both=True, gear="launcher", thigh="holster", flare=0.06, fancy=False, heavy=0.0, knee=None, pads=None):
    s.put("Body", "Arm", Main=T.sleeve(c.suit), Shell=T.bicep(c.shell, c.second) + (shoulder or Geo()))
    m, t = T.fist(c.shell, worn((0.05, 0.05, 0.055), 0.3), c.metal)
    s.put("Gloves", "Arm", Main=m, Shell=t + T.forearm(c.shell, c.second, c.metal, gear=gear, flare=flare) + T.elbow(c.shell, c.metal) + (arm or Geo()))
    m, t = T.boot(c.shell, c.second, worn((0.05, 0.05, 0.055), 0.3), c.metal, heavy=heavy)
    s.put("Legs", "Leg", Main=T.leggings(c.suit) + m, Shell=t + T.thigh(c.shell, c.second, c.metal, gear=thigh) + T.knee(c.shell, c.second, c.metal, **(knee or {})) + T.shin(c.shell, c.second, c.metal, vents_=fancy) + (leg or Geo()))


def torso(s, *groups):
    main, shell = add(*[(g if isinstance(g, tuple) else (None, g)) for g in groups])
    s.put("Body", "Torso", Main=main, Shell=shell)


def head(s, parts, extra=None):
    main, shell, glass = parts
    s.put("Hat", "Head", Main=main + (extra or Geo()), Shell=shell, Visor=glass)


def coat(color, lining, length=3.0, wide=(1.7, 2.3), tear=0.12, seed=2, back=0.72, split=True):
    """A heavy cloak in two tails, cut straight."""
    whole = cape(color, lining, length=length, wide=wide, folds=5, tear=tear, seed=seed, back=back)
    return whole


# Floor 1: the alleys -------------------------------------------------------------------

@draft
def alley2_a(model):
    """Nightwatch: black plates over a ribbed suit, narrow pale eyes, a long cloak."""
    s = Armour("Alley")
    c = Look((0.085, 0.085, 0.1), (0.165, 0.165, 0.19), (0.4, 0.4, 0.44), seed=1)
    head(s, night_mask(c))
    clasp = Geo()
    for sign in (1, -1):
        clasp += block([(sign * x, y, z) for x, y, z in ((0.5, 1.04, -0.5), (0.86, 1.0, -0.46), (0.9, 0.86, -0.62), (0.56, 0.88, -0.68), (0.52, 1.12, 0.3), (0.94, 1.04, 0.3), (0.6, 1.02, -0.7))], c.second, 0.025)
    torso(s, (T.bodysuit(c.suit), None), T.chest_segments(c.shell, c.second), T.back_spine(c.shell, c.second, c.metal), T.collar(c.shell, c.second, 1.2, 34), T.hips(c.shell, c.second, c.metal, belt=(0.09, 0.075, 0.06), pouches=(-66, -48, -30, 30, 48, 66)), clasp)
    s.cape(coat((0.075, 0.068, 0.09), (0.06, 0.045, 0.085), 3.35, (1.95, 2.9), 0.1))
    limbs(s, c, T.shoulder_blades(c.shell, c.second, c.metal), gear="launcher", thigh="mags")
    s.finish(model)


@draft
def alley2_b(model):
    """Ghost: a hooded infiltrator with three lenses and a sword on the back."""
    s = Armour("Alley")
    c = Look((0.16, 0.16, 0.18), (0.095, 0.095, 0.11), (0.45, 0.44, 0.46), seed=11)
    dye, lining = worn((0.17, 0.125, 0.235), 0.45, 0, 4), worn((0.1, 0.075, 0.14), 0.4)
    head(s, ghost_mask(c), hood(dye, lining))
    straps, clips = Geo(), Geo()
    for a, b in (((-0.62, 0.98), (0.5, -0.5)), ((0.62, 0.98), (-0.5, -0.5))):  # a harness across the chest
        path = [TORSO(*T.front(TORSO, [(lerp(a[0], b[0], t / 9), lerp(a[1], b[1], t / 9))])[0], 0.27) for t in range(10)]
        straps += tube(path, (0.085, 0.022), 4, up=(0, 0, 1), square=True).paint(worn((0.1, 0.085, 0.075), 0.4))
        clips += block([tuple(path[k] + np.array((dx, dy, dz))) for k in (3,) for dx in (-0.1, 0.1) for dy in (-0.08, 0.08) for dz in (0.03, -0.05)], c.metal, 0.02)
    hub = lathe([(0.2, 0), (0.2, 0.06), (0.14, 0.09), (0.1, 0.09), (0.09, 0.06), (0, 0.06)], 6).turn(x=-90).at(0, 0.24, -0.88).paint(c.metal)
    blade = plate([(-0.07, 1.0), (0.07, 1.0), (0.075, -1.35), (-0.075, -1.5)], 0.12, 0.7).bevel(0.012).paint(c.second) + box(0.34, 0.07, 0.2).bevel(0.02).at(0, 1.04, 0).paint(c.metal)
    blade += tube([(0, 1.08, 0), (0, 1.72, 0)], lambda t: 0.07 + 0.012 * math.sin(t * 50), 7).paint(worn((0.12, 0.09, 0.16), 0.3)) + box(0.17, 0.1, 0.17).bevel(0.02).at(0, 1.76, 0).paint(c.metal)
    sash = cloth(lambda u, v: (0.36 + (u - 0.5) * lerp(0.42, 0.56, v), -0.72 - (1.5 - torn(u, 3, 0.35)) * v, -0.9 - 0.1 * v + 0.03 * math.sin(u * 9)), 12, 14, lambda u, v: tuple(k * (0.8 + 0.25 * math.sin(u * 9)) * (1 - 0.4 * v) for k in (0.17, 0.125, 0.235)), (0.08, 0.06, 0.11))
    torso(s, (T.bodysuit(c.suit) + straps + sash, clips + hub), T.chest_segments(c.shell, c.second, abs_=2, thick=0.1), T.back_spine(c.shell, c.second, c.metal), T.hips(c.shell, c.second, c.metal, tassets=False, pouches=(-70, -46, -24, 62)), (None, blade.turn(z=38).at(0, 0.1, 0.92)))
    limbs(s, c, None, gear="blade", thigh="holster")
    s.put("Body", "Arm", side="Right", Shell=T.shoulder_blades(c.shell, c.second, c.metal, 4))
    wrap = T.glove_suit(ARM, (1.02, 0.55), dye, 5, lift=0.03)
    s.put("Body", "Arm", side="Left", Main=wrap, Shell=T.shoulder_blades(c.second, c.shell, c.metal, 1))
    s.finish(model)


@draft
def alley2_c(model):
    """Riot Breaker: heavy police plate, a shield on one arm."""
    s = Armour("Alley")
    c = Look((0.2, 0.205, 0.235), (0.1, 0.1, 0.115), (0.5, 0.5, 0.53), glass=(0.028, 0.022, 0.04), seed=21, dirt=0.4)
    head(s, riot_helm(c))
    torso(s, (T.bodysuit(c.suit), None), T.chest_carapace(c.shell, c.second, c.metal), T.back_spine(c.shell, c.second, c.metal), T.backpack(c.second, c.shell, c.metal, False, 1.0, 0.95), T.collar(c.shell, c.second, 1.2, 40, 0.1, 0.13, 0.12), T.hips(c.shell, c.second, c.metal, long=0.5, pouches=(-60, -38, 38, 60)))
    limbs(s, c, T.shoulder_block(c.shell, c.second, c.metal), gear="vents", thigh="mags", heavy=0.03, knee={"size": 1.12})
    s.put("Gloves", "Arm", side="Left", Shell=T.forearm(c.shell, c.second, c.metal, gear="shield"))
    s.finish(model)


# Floor 2: the lanterns ------------------------------------------------------------------

@draft
def lantern2_a(model):
    """Ronin: a samurai's lines in modern plate."""
    s = Armour("Lantern")
    c = Look((0.3, 0.05, 0.045), (0.085, 0.078, 0.08), (0.52, 0.4, 0.22), glass=(0.03, 0.02, 0.02), seed=31, dirt=0.4)
    cord = worn((0.13, 0.1, 0.095), 0.3)
    head(s, ronin_helm(c))
    flaps = Geo()
    for a in (-52, 0, 52, 104, -104, 156, -156):  # the skirt
        for k in range(3):
            y = -0.8 - 0.24 * k
            flaps += panel(HIPS, [(a - 23, y), (a + 23, y), (a + 22, y - 0.25), (a, y - 0.31), (a - 22, y - 0.25)], c.shell if k % 2 == 0 else c.second, 0.05 + 0.02 * k, 0.06, 0.025, bulge=lambda q, h: 0.22 * smooth((-0.8 - h) / 0.8))
            flaps += bolts(HIPS, [(a - 14, y - 0.07), (a + 14, y - 0.07)], 0.12 + 0.02 * k + 0.22 * smooth((0.07 - 0.0 + 0.24 * k) / 0.8), 0.026, c.metal)
    torso(s, (T.bodysuit(c.suit), None), T.chest_chevrons(c.shell, c.second, c.metal), T.back_spine(c.shell, c.second, c.metal), T.collar(c.second, c.shell, 1.16, 44), T.hips(c.shell, c.second, c.metal, tassets=False, belt=(0.12, 0.03, 0.03), pouches=()), flaps)
    limbs(s, c, T.shoulder_sode(c.shell, c.second, c.metal, cords=cord), gear="blade", thigh=None)
    s.finish(model)


@draft
def lantern2_b(model):
    """Crimson Vanguard: a soldier's heavy suit with a golden visor and a power unit."""
    s = Armour("Lantern")
    c = Look((0.33, 0.06, 0.05), (0.1, 0.095, 0.1), (0.5, 0.45, 0.38), glass=(0.6, 0.3, 0.055), seed=41, dirt=0.35)
    head(s, vanguard_helm(c))
    torso(s, (T.bodysuit(c.suit), None), T.chest_carapace(c.shell, c.second, c.metal), T.back_spine(c.shell, c.second, c.metal), T.backpack(c.shell, c.second, c.metal), T.collar(c.second, c.shell, 1.1, 40, 0.06, 0.1), T.hips(c.shell, c.second, c.metal, pouches=(-58, 58)))
    limbs(s, c, T.shoulder_block(c.shell, c.second, c.metal, 1.02), gear="launcher", thigh="mags", fancy=True, heavy=0.03, knee={"size": 1.1})
    s.finish(model)


@draft
def lantern2_c(model):
    """Oni Unit: a war machine with a demon's face."""
    s = Armour("Lantern")
    c = Look((0.125, 0.105, 0.105), (0.27, 0.045, 0.04), (0.5, 0.42, 0.31), seed=51, dirt=0.4, rust=0.12)
    head(s, fiend_helm(c))
    spikes = Geo()
    for x, y, z, tx, ty, tz in ((0.5, 1.2, -0.28, 0.72, 1.62, -0.42), (0.5, 1.2, 0.28, 0.72, 1.62, 0.42), (0.78, 0.98, 0, 1.24, 1.2, 0)):
        p, q = np.array((x, y, z)), np.array((tx, ty, tz))
        spikes += tube([p, p + (q - p) * 0.25, q], lambda t: 0.13 * (1 - t) ** 0.8, 6).paint(c.metal) + tube([p, p + (q - p) * 0.2], 0.15, 8).paint(c.second)
    cables = Geo()
    for sign in (1, -1):
        cables += hose([(sign * 0.5, 0.0, -0.84), (sign * 0.8, -0.26, -0.86), (sign * 1.16, -0.2, -0.3), (sign * 1.14, 0.1, 0.4), (sign * 0.7, 0.3, 0.86)], 0.075, worn((0.05, 0.045, 0.05), 0.3), 26)
    torso(s, (T.bodysuit(c.suit) + cables, None), T.chest_carapace(c.shell, c.second, c.metal, core=False), T.back_spine(c.shell, c.second, c.metal), T.backpack(c.shell, c.second, c.metal, True, 1.1), T.collar(c.shell, c.second, 1.22, 46, 0.12, 0.14, 0.16), T.hips(c.shell, c.second, c.metal, long=0.62, pouches=()))
    limbs(s, c, T.shoulder_block(c.shell, c.second, c.metal, 1.12) + spikes, gear="vents", thigh=None, fancy=True, flare=0.1, heavy=0.04, knee={"size": 1.18, "point": 0.14})
    s.finish(model)


# Floor 3: the railway -------------------------------------------------------------------

@draft
def railbreaker2_a(model):
    """Titan: a tank of a soldier in worn olive steel."""
    s = Armour("Railbreaker")
    c = Look((0.2, 0.235, 0.19), (0.115, 0.125, 0.12), (0.47, 0.45, 0.42), glass=(0.52, 0.24, 0.04), seed=61, dirt=0.45, rust=0.25)
    head(s, titan_helm(c))
    torso(s, (T.bodysuit(c.suit), None), T.chest_carapace(c.shell, c.second, c.metal), T.back_spine(c.shell, c.second, c.metal), T.backpack(c.shell, c.second, c.metal, True, 1.3, 1.25), T.collar(c.shell, c.second, 1.12, 50, 0.12, 0.14, 0.1), T.hips(c.shell, c.second, c.metal, pouches=(-64, -40, 40, 64)))
    limbs(s, c, T.shoulder_block(c.shell, c.second, c.metal, 1.1), gear="launcher", thigh="mags", fancy=True, flare=0.1, heavy=0.05, knee={"size": 1.2})
    s.finish(model)


@draft
def railbreaker2_b(model):
    """Pressure Rig: a worker's exosuit with pistons and a barred dome."""
    s = Armour("Railbreaker")
    c = Look((0.37, 0.235, 0.07), (0.14, 0.14, 0.145), (0.46, 0.43, 0.4), glass=(0.05, 0.075, 0.075), seed=71, dirt=0.5, rust=0.55)
    head(s, diver_helm(c))
    yoke = Form([(1.2, 0.98, 0.94, 0, 2.6), (1.0, 1.12, 0.98, 0, 3), (0.72, 1.16, 0.86, 0, 4)])
    band = Plate(yoke, (-180, 180), (1.16, 0.78), 0.0, 0.1)
    ringed = band.geo(48, 3, c.shell) + band.edges("tb", 0.05, c.metal, 48, 6) + band.row(0.5, 16, 0.055, c.metal, 0.0, 0.94)
    gauge = lathe([(0.2, 0), (0.2, 0.08), (0.16, 0.1), (0.15, 0.06), (0, 0.06)], 16).turn(x=-90).at(0.0, 0.42, -0.86)
    needle = tube([(0, 0.42, -0.94), (0.07, 0.51, -0.94)], 0.012, 4).paint((0.4, 0.05, 0.03)) + lathe([(0.15, 0), (0, 0.005)], 16).turn(x=-90).at(0, 0.42, -0.925).paint((0.62, 0.6, 0.52))
    hoses = Geo()
    for sign in (1, -1):
        hoses += hose([(sign * 0.72, 0.3, -0.84), (sign * 0.62, -0.1, -0.98), (sign * 0.86, -0.4, -0.86), (sign * 1.14, -0.4, -0.2), (sign * 1.0, -0.2, 0.6)], 0.09, worn((0.055, 0.055, 0.06), 0.3), 26)
    torso(s, (T.bodysuit(c.suit) + hoses, None), T.chest_carapace(c.shell, c.second, c.metal, core=False), (needle, gauge.paint(c.metal) + ringed), T.back_spine(c.shell, c.second, c.metal), T.backpack(c.second, c.shell, c.metal, True, 1.4, 1.4), T.hips(c.shell, c.second, c.metal, long=0.42, pouches=(-52, 52)))
    arm, leg = Geo(), Geo()
    for z in (-0.3, 0.3):
        arm += piston((0.92, 0.42, z), (0.9, -0.46, z), 0.085, c.second)
        leg += piston((0.82, 0.7, z), (0.82, -0.62, z), 0.09, c.second)
    leg += block([(0.62, y, z) for y in (0.86, 0.6) for z in (-0.44, 0.44)] + [(0.86, y, z) for y in (0.8, 0.66) for z in (-0.4, 0.4)], c.shell, 0.03) + block([(0.62, y, z) for y in (-0.56, -0.76) for z in (-0.44, 0.44)] + [(0.88, y, z) for y in (-0.6, -0.72) for z in (-0.4, 0.4)], c.shell, 0.03)
    limbs(s, c, T.shoulder_block(c.shell, c.second, c.metal, 1.06), arm=arm, leg=leg, gear=None, thigh=None, fancy=True, flare=0.14, heavy=0.06, knee={"size": 1.15})
    s.finish(model)


@draft
def railbreaker2_c(model):
    """Iron Warden: gunmetal and copper, a split visor and half a cloak."""
    s = Armour("Railbreaker")
    c = Look((0.15, 0.18, 0.205), (0.085, 0.095, 0.11), (0.5, 0.31, 0.19), glass=(0.3, 0.42, 0.43), seed=81, dirt=0.4, rust=0.08)
    head(s, warden_helm(c))
    half = cape((0.06, 0.095, 0.105), (0.04, 0.05, 0.055), length=3.1, wide=(1.25, 1.75), folds=4, tear=0.3, seed=8, back=0.74)
    torso(s, (T.bodysuit(c.suit), None), T.chest_chevrons(c.shell, c.second, c.metal, 3), T.back_spine(c.shell, c.second, c.metal), T.collar(c.shell, c.second, 1.26, 30, 0.07, 0.11, 0.08), T.hips(c.shell, c.second, c.metal, long=0.7, pouches=(-56, 56)))
    s.cape(half.at(-0.42, 0, 0))
    limbs(s, c, None, gear="blade", thigh="holster", fancy=True, knee={"point": 0.12})
    s.put("Body", "Arm", side="Right", Shell=T.shoulder_block(c.shell, c.second, c.metal, 1.08))
    s.put("Body", "Arm", side="Left", Shell=T.shoulder_blades(c.shell, c.second, c.metal, 4, 1.04))
    s.finish(model)
