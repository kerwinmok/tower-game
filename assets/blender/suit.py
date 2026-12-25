"""The parts of a suit of armour, for the drafts to pick from. See knight.py."""

import math
from collections import defaultdict

import numpy as np

from kit import Geo, box, gem, lathe, loft, plate, rad, ring, smooth, spline, tube
from knight import MATTE, VOID, Form, Plate, buckle, lerp, mail, rivet, spikes_on, strap

TORSO = Form([(1.04, 0.86, 0.5, 0, 4), (0.9, 1.02, 0.575, 0, 5), (0.5, 1.075, 0.62, 0, 6), (0, 1.075, 0.61, 0, 6), (-0.5, 1.07, 0.6, 0, 6), (-1.05, 1.08, 0.6, 0, 6)])
HIPS = Form([(-0.3, 1.09, 0.62, 0, 5), (-0.7, 1.14, 0.68, 0, 5), (-1.2, 1.24, 0.8, 0, 4.5)])
NECK = Form([(1.2, 0.64, 0.63, 0, 2.2), (1.08, 0.64, 0.63, 0, 2.3), (0.98, 0.76, 0.66, 0, 2.8), (0.84, 0.95, 0.68, 0, 3.6)])
ARM = Form([(1.1, 0.6, 0.6, 0, 5), (0, 0.6, 0.6, 0, 5.5), (-0.6, 0.585, 0.585, 0, 6), (-1.08, 0.56, 0.56, 0, 6)])
LEG = Form([(1.0, 0.6, 0.6, 0, 5.5), (0.2, 0.6, 0.6, 0, 5.5), (-0.1, 0.59, 0.6, 0, 5), (-0.4, 0.6, 0.63, 0, 4.5), (-0.75, 0.565, 0.575, 0, 5.5), (-1.02, 0.57, 0.58, 0, 6)])
DOME = Form([(1.3, 0.003, 0.003, 0, 2.4), (1.27, 0.3, 0.24, 0, 2.4), (1.14, 0.64, 0.5, 0, 2.5), (0.92, 0.86, 0.68, 0, 2.7), (0.62, 0.95, 0.76, 0, 2.8), (0.3, 0.95, 0.77, 0, 2.9), (0.0, 0.9, 0.73, 0, 3.2), (-0.4, 0.84, 0.68, 0, 3.6)])
OVER = -0.22  # DOME stands this far in from the middle of the arm
round_top = lambda v: 1 - math.cos(v * math.pi / 2)


def peak(at, width):
    return lambda u: math.exp(-(((u - at) / width) ** 2))


def sort_out(geo):
    """Splits what is painted matte from bare metal."""
    parts = []
    for is_matte in (True, False):
        faces = [face for face in geo.f if (geo.c[face[0]][0] >= MATTE / 2) == is_matte]
        index = {}
        for face in faces:
            for point in face:
                index.setdefault(point, len(index))
        colors = [(geo.c[i][0] - (MATTE if is_matte else 0), *geo.c[i][1:]) for i in index]
        parts.append(Geo([geo.p[i] for i in index], [tuple(index[i] for i in face) for face in faces], colors=colors))
    return parts


class Suit:
    """Collects the parts. Arms and legs are made for the right side and mirrored."""

    def __init__(self, name):
        self.name, self.parts = name, defaultdict(Geo)

    def put(self, slot, limb, main=None, trim=None, side=None):
        limbs = [limb] if limb in ("Head", "Torso") else ["Right " + limb, "Left " + limb]
        for each in limbs:
            if side and not each.startswith(side):
                continue
            for kind, geo in (("Main", main), ("Trim", trim)):
                if geo and geo.p:
                    self.parts[slot, each, kind] += geo.mirror() if each.startswith("Left") else geo

    def cape(self, geo):
        self.parts["Body", "Torso", "Cape"] += geo

    def finish(self, model):
        for (slot, limb, kind), geo in list(self.parts.items()):
            if kind == "Trim":
                matte, self.parts[slot, limb, kind] = sort_out(geo)
                self.parts[slot, limb, "Main"] += matte
        for (slot, limb, kind), geo in self.parts.items():
            if not geo.f:
                continue
            model.add("%s_%s" % (self.name, slot), limb, kind, geo, soft=80 if kind == "Cape" else 42, limit=9000)


# Torso ---------------------------------------------------------------------------

def under(limb, color):
    """Padding that covers the skin wherever the plates leave a gap."""
    w = 2.05 if limb == "Torso" else 1.04
    return box(w, 2.02 if limb == "Torso" else 2.0, 1.05 if limb == "Torso" else 1.04).bevel(0.05).paint(color)


def breast(metal, edge, point=0.22, globe=0.15, ridge=0.05, flutes=0, waist=-0.22, rivets=9, rivet_color=None, nu=26, nv=12):
    def bulge(u, v):
        x = u - 0.5
        out = globe * math.sin(math.pi * min(v * 0.92 + 0.12, 1)) ** 0.8 * math.exp(-((x / 0.36) ** 2))
        out += ridge * max(0, 1 - abs(x) / 0.075)
        if flutes:  # rays that spread from the waist to the shoulders
            fan = math.atan2(x * 1.9, 1.15 - v)
            out += 0.022 * smooth((0.95 - v) / 0.4) * math.cos(fan * flutes) * smooth(abs(x) / 0.06)
        return out
    front = Plate(TORSO, (-84, 84), (lambda u: 0.98 - 0.2 * peak(0.5, 0.17)(u) - 0.24 * (2 * u - 1) ** 6, lambda u: waist - point * peak(0.5, 0.13)(u)), 0.035, 0.06, bulge)
    trim = front.geo(nu, nv, metal) + front.edges("tb", 0.034, edge, 32) + front.edges("lr", 0.028, edge, 30)
    if rivets:
        trim += front.row(0.09, rivets, 0.03, rivet_color or edge, 0.14, 0.86)
    return front, trim


def back(metal, edge, ridge=0.05, waist=-0.22):
    def bulge(u, v):
        x = abs(u - 0.5)
        return 0.07 * math.exp(-(((x - 0.2) / 0.13) ** 2) - ((v - 0.32) / 0.25) ** 2) - ridge * max(0, 1 - x / 0.06)
    rear = Plate(TORSO, (96, 264), (0.96, waist), 0.03, 0.05, bulge)
    return rear, rear.geo(20, 8, metal) + rear.edges("tb", 0.03, edge, 24)


def plackart(metal, edge, top=0.16, rise=0.34, low=-0.28, point=0.08, globe=0.09, flutes=0):
    """The second plate over the belly, drawn up to a point."""
    piece = Plate(TORSO, (-80, 80), (lambda u: top - 0.3 + rise * peak(0.5, 0.2)(u), lambda u: low - point * peak(0.5, 0.12)(u)), 0.075, 0.06,
                  lambda u, v: globe * math.exp(-(((u - 0.5) / 0.34) ** 2)) * (1 - 0.75 * v) + 0.045 * max(0, 1 - abs(u - 0.5) / 0.07) + (0.016 * math.cos((u - 0.5) * math.pi * 2 * flutes) if flutes else 0))
    return piece, piece.geo(48 if flutes else 24, 5, metal) + piece.edges("tb", 0.03, edge, 30)


def gorget(metal, edge, lames=2, collar=0.0):
    trim = Geo()
    for k in range(lames):
        ringed = Plate(NECK, (-180, 180), (1.17 - 0.13 * k + collar * (k == 0), 1.0 - 0.13 * k), 0.02 + 0.02 * (lames - 1 - k), 0.05)
        trim += ringed.geo(30, 2, metal) + ringed.edges("t" if k == 0 else "b", 0.03, edge, 34)
        if k == 0:
            trim += ringed.edges("b", 0.02, edge, 34) + ringed.row(0.55, 12, 0.024, edge, 0.04, 0.96)
    return trim


def faulds(metal, edge, count=4, top=-0.4, step=0.17, split=0, rivets=14, flare=1.0, scallop=0.0, sides=4):
    """The skirt of hoops under the breastplate."""
    trim = Geo()
    for k in range(count):
        low = lambda u, k=k: top - step * (k + 1) - 0.06 - scallop * abs(math.sin(u * math.pi * 6))
        hoop = Plate(HIPS, (-180 + split / 2, 180 - split / 2) if split else (-180, 180), (top - step * k + 0.03, low), 0.03 + 0.012 * (count - k), 0.045, lambda u, v: 0.03 * v * flare)
        trim += hoop.geo(34, 2, metal) + hoop.edges("b", 0.022, edge, 40, sides)
        if rivets:
            trim += hoop.row(0.3, rivets, 0.022, edge, 0.03, 0.97)
    return trim


def belt(leather, metal, y=-0.4, tall=0.13, studs=0, big=True, lift=0.13):
    main, trim = strap(TORSO, y, tall, leather, metal, lift=lift, buckles=(), studs=studs)
    band = Plate(TORSO, (-180, 180), (y, y - 0.01), lift + 0.05)
    if big:
        trim += buckle(band.at(0.5, 0.5), (0, 0, -1), tall * 0.95, metal)
    main += plate([(-0.06, 0), (0.06, 0), (0.055, -0.46), (0, -0.53), (-0.055, -0.46)], 0.04, color=(1, 1, 1)).turn(z=5).at(0.2, y - 0.04, -0.82).paint(leather)
    return main, trim


def pouch(leather, metal, angle, y=-0.6, size=1.0):
    main = box(0.3 * size, 0.3 * size, 0.18, top=(0.86, 0.8)).bevel(0.04, 2).paint(leather)
    main += box(0.32 * size, 0.13 * size, 0.2).bevel(0.03).at(0, 0.09 * size, 0.0).paint(lambda *p: tuple(c * 0.75 for c in leather(*p)))
    trim = rivet((0, 0.03 * size, -0.1), (0, 0, -1), 0.035).paint(metal)
    spot = HIPS(angle, y, 0.13)
    return main.turn(y=-angle).at(*spot), trim.turn(y=-angle).at(*spot)


def dagger(grip, metal, x=0.62, y=-0.5, z=-0.86, tilt=24):
    main = tube([(0, 0.06, 0), (0, 0.34, 0)], lambda t: 0.042 + 0.012 * math.sin(t * math.pi * 5), 6).paint(grip)
    main += plate([(-0.07, 0), (0.07, 0), (0.06, -0.62), (0, -0.76), (-0.06, -0.62)], 0.08, 0.7).bevel(0.012).paint(grip)
    trim = box(0.3, 0.045, 0.06).bevel(0.012).at(0, 0.03, 0).paint(metal) + gem(0.065, 0.12, 6).at(0, 0.38, 0).paint(metal)
    trim += box(0.16, 0.07, 0.1).at(0, -0.04, 0).paint(metal) + gem(0.05, 0.1, 6).at(0, -0.76, 0).paint(metal)
    return main.turn(z=tilt).at(x, y, z), trim.turn(z=tilt).at(x, y, z)


def side_straps(leather, metal, ys=(0.35, 0.02)):
    main, trim = Geo(), Geo()
    for y in ys:
        for sign in (-1, 1):
            m, t = strap(TORSO, y, 0.1, leather, metal, a=(sign * 90 - 26, sign * 90 + 26), lift=0.07, buckles=(sign * 72,), n=6)
            main, trim = main + m, trim + t
    return main, trim


# Arms ----------------------------------------------------------------------------

def over(geo):
    return geo.at(OVER, 0, 0)


def pauldron(metal, edge, lames=3, size=1.0, ridge=0.0, flange=0.0, rivets=9, ribs=0, reach=(-14, 194), low=0.62, step=0.2, spikes=(), spike_size=(0.07, 0.34), plain=False, nu=20):
    """A shoulder: one big plate with narrower ones under it, down the arm."""
    trim = Geo()

    def bulge(u, v):
        out = ridge * max(0, 1 - abs(u - 0.5) / 0.09) * smooth(v * 2)
        if ribs:
            out += 0.02 * math.cos(u * math.pi * 2 * ribs) * smooth(v * 2)
        return out
    for k in range(lames, 0, -1):
        lame = Plate(DOME, (reach[0] + 10 + 4 * k, reach[1] - 10 - 4 * k), (low - step * (k - 1) + 0.08, lambda u, k=k: low - step * k - 0.03 - 0.05 * peak(0.5, 0.2)(u)),
                     0.03 + 0.014 * (lames - k), 0.045, lambda u, v: 0.03 * v + bulge(u, 1) * 0.6)
        trim += lame.geo(nu, 2, metal) + lame.edges("b", 0.024, edge, 26)
        if rivets:
            trim += lame.rivets([(0.07, 0.4), (0.93, 0.4)], 0.03, edge)
    main = Plate(DOME, reach, (1.295, lambda u: low - 0.07 * peak(0.5, 0.22)(u)), 0.075, 0.06, bulge, round_top)
    trim += main.geo(nu + 4, 9, metal) + main.edges("b", 0.034, edge, 32)
    if not plain:  # a raised line inside the edge
        trim += main.line([(i / 24, 0.83) for i in range(25)], 0.014, edge, 24, is_smooth=False)
    if rivets:
        trim += main.row(0.92, rivets, 0.028, edge, 0.06, 0.94)
    for u, v in spikes:
        trim += spikes_on(main, [(u, v)], spike_size[0], spike_size[1], edge)
    trim = trim.scale(1 + (size - 1) * 0.8, size, size) if size != 1 else trim
    trim = over(trim)
    if flange:  # the upright guard that keeps a blade off the neck
        path = lambda u: rad(lerp(-62, 62, u))
        points = Plate(Form([(0, 1, 1, 0, 2), (1, 1, 1, 0, 2)]), (0, 1), (0, 1))
        points.at = lambda u, v, push=0: np.array((-0.14 + push - 0.1 * v - 0.05 * math.sin(u * math.pi), 1.12 + flange * v * (0.35 + 0.65 * math.sin(u * math.pi)) - 0.26 * (2 * u - 1) ** 2, 0.6 * math.sin(path(u))))
        trim += points.geo(12, 3, metal, back=True) + points.edges("t", 0.028, edge, 18)
    return main, trim


def mail_sleeve(color, y=(0.45, -0.12)):
    return mail(ARM, (-180, 180), y, 64, 11, color, 0.0)


def couter(metal, edge, y=0.02, size=1.0, wing=True, point=0.0):
    """The elbow."""
    trim = lathe([(0, 0.2 + point), (0.07, 0.19), (0.17, 0.14), (0.25, 0.05), (0.28, -0.02), (0.26, -0.05)], 14).scale(1, 1, 1.15).turn(z=-90).at(0.6, 0, 0).paint(metal)
    trim += tube([(0.61, 0.28 * math.cos(rad(i * 24)), 0.32 * math.sin(rad(i * 24))) for i in range(15)], 0.026, 4, closed=True, up=(1, 0, 0)).paint(edge)
    if wing:  # the fan behind it
        spots = [(0.3, -0.05), (0.42, -0.26), (0.55, -0.2), (0.62, 0.0), (0.55, 0.2), (0.42, 0.26), (0.3, 0.05)]
        fan = plate([(-x, y) for x, y in spots], 0.05, 0.9).bevel(0.012).paint(metal)
        for a in (-24, 0, 24):
            fan += tube([(-0.28 * math.cos(rad(a)), 0.28 * math.sin(rad(a)), -0.03), (-0.56 * math.cos(rad(a)), 0.5 * math.sin(rad(a)), -0.03)], 0.016, 4).paint(edge)
        trim += fan.turn(y=-90).at(0.6, 0, 0.02)
    return trim.scale(1, size, size).at(0, y, 0)


def vambrace(metal, edge, leather, buckle_metal, y=(0.0, -0.52), ridge=0.04, flutes=0):
    guard = Plate(ARM, (-88, 268), y, 0.02, 0.04, lambda u, v: ridge * max(0, 1 - abs(u - 0.5) / 0.05) + (0.012 * math.cos(u * math.pi * 2 * flutes) if flutes else 0))
    main, trim = Geo(), guard.geo(30, 3, metal) + guard.edges("tb", 0.024, edge, 30)
    for spot in (0.25, 0.7):
        m, t = strap(ARM, lerp(y[0], y[1], spot), 0.07, leather, buckle_metal, lift=0.045, buckles=(8,), n=20)
        main, trim = main + m, trim + t
    return main, trim


def gauntlet(metal, edge, leather, flare=0.09, point=0.14, rivets=10, claw=0.0, knuckle=0.0):
    cuff = Form([(0.2, 0.6 + flare * 1.25, 0.6 + flare * 1.25, 0, 5), (-0.22, 0.6 + flare, 0.6 + flare, 0, 5), (-0.5, 0.605, 0.605, 0, 5), (-0.66, 0.6, 0.6, 0, 6)])
    bell = Plate(cuff, (-180, 180), (lambda u: -0.24 + point * peak(0.75, 0.09)(u), -0.62), 0.01, 0.045, lambda u, v: 0.03 * max(0, 1 - abs(u - 0.75) / 0.05))
    trim = bell.geo(34, 4, metal) + bell.edges("tb", 0.026, edge, 40)
    if rivets:
        trim += bell.row(0.8, rivets, 0.022, edge, 0.03, 0.97)
    main = loft([ring(0.53, 0.53, -0.58, 20, 6), ring(0.565, 0.565, -0.72, 20, 6), ring(0.56, 0.56, -0.98, 20, 6), ring(0.5, 0.5, -1.05, 20, 5)]).paint(leather)
    hand = Form([(-0.5, 0.6, 0.6, 0, 6), (-1.1, 0.59, 0.59, 0, 6)])
    for k in range(3):  # over the back of the hand
        lame = Plate(hand, (22, 158), (-0.6 - 0.12 * k, -0.76 - 0.12 * k), 0.012 + 0.012 * (3 - k), 0.035, lambda u, v: 0.02 * max(0, 1 - abs(u - 0.5) / 0.12))
        trim += lame.geo(12, 1, metal) + lame.edges("b", 0.014, edge, 14, 4)
    for i in range(4):  # fingers, folded into a fist
        x = -0.4 + 0.265 * i
        for y, z, turn, tall, wide in ((-0.7, -0.585, 9, 0.13, 0.25), (-0.8, -0.615, 4, 0.12, 0.225), (-0.9, -0.61, -10, 0.12, 0.235), (-0.99, -0.565, -38, 0.12, 0.22), (-1.05, -0.47, -72, 0.13, 0.2)):
            trim += box(wide, tall, 0.06, top=(0.9, 0.8)).bevel(0.02).turn(x=turn).at(x, y, z).paint(metal)
        if knuckle or rivets:
            trim += rivet((x, -0.7, -0.63), (0, 0.15, -1), 0.024 + knuckle * 0.5).paint(edge)
        if knuckle:
            trim += tube([(x, -0.7, -0.62), (x, -0.71, -0.65 - knuckle)], lambda t: 0.055 * (1 - t), 5).paint(edge)
        if claw:
            trim += tube(spline([(x, -1.02, -0.5), (x, -1.08, -0.62), (x, -1.06 - claw * 0.5, -0.62 - claw)], 5), lambda t: (0.075 * (1 - t), 0.05 * (1 - t)), 5).paint(edge)
    for x, y, turn, size in ((-0.42, -0.78, -34, 0.2), (-0.27, -0.88, -58, 0.19), (-0.11, -0.93, -74, 0.17)):  # the thumb, across them
        trim += box(0.17, size, 0.08, top=(0.92, 0.9)).bevel(0.024).turn(z=-turn).at(x, y, -0.69).paint(metal)
    return main, trim


# Legs ----------------------------------------------------------------------------

def cuisse(metal, edge, lames=3, top=0.96, ridge=0.03, reach=(-62, 128), rivets=True, flutes=0, tall=0.3):
    trim = Geo()
    for k in range(lames):
        piece = Plate(LEG, reach, (top - (tall - 0.03) * k, lambda u, k=k: top - tall - (tall - 0.03) * k - 0.06 * peak(0.34, 0.16)(u)), 0.05 + 0.014 * (lames - k), 0.045,
                      lambda u, v: ridge * max(0, 1 - abs(u - 0.33) / 0.07) + 0.03 * v + (0.012 * math.cos(u * math.pi * 2 * flutes) if flutes else 0))
        trim += piece.geo(18 if not flutes else 30, 2, metal) + piece.edges("b", 0.024, edge, 22) + piece.edges("lr", 0.018, edge, 12, 4)
        if rivets:
            trim += piece.rivets([(0.06, 0.3), (0.94, 0.3), (0.63, 0.3)], 0.027, edge)
    return trim


def poleyn(metal, edge, y=0.12, wing=True, point=0.05, size=1.0):
    """The knee."""
    trim = lathe([(0, 0.18 + point), (0.06, 0.165), (0.17, 0.12), (0.26, 0.03), (0.29, -0.05), (0.27, -0.08)], 16).scale(1.1, 1, 1).turn(x=-90).at(0, 0, -0.62).paint(metal)
    trim += tube([(0.31 * math.cos(rad(i * 22.5)), 0.28 * math.sin(rad(i * 22.5)), -0.6) for i in range(16)], 0.024, 4, closed=True, up=(0, 0, 1)).paint(edge)
    for sign in (1, -1):
        band = Plate(LEG, (-72, 72), (y * 0 + sign * 0.31, sign * 0.13), 0.035, 0.04)
        trim += band.geo(14, 1, metal) + band.edges("t", 0.02, edge, 16)
    if wing:  # on the outer side, swept back
        outline = [(0, -0.09), (0.12, -0.26), (0.3, -0.24), (0.42, 0.0), (0.3, 0.24), (0.12, 0.26), (0, 0.09)]
        fan = plate(outline, 0.05, 0.92).bevel(0.012).paint(metal)
        for a in (-28, 0, 28):
            fan += tube([(0.03, 0.02 * a / 28, -0.03), (0.34 * math.cos(rad(a)), 0.38 * math.sin(rad(a)), -0.03)], 0.015, 4).paint(edge)
        trim += fan.map(lambda x, y, z: (0.655 - z, y, -0.4 + x * 1.05))
    return trim.scale(1, size, size).at(0, y, 0)


def greave(metal, edge, leather, buckle_metal, ridge=0.05, flutes=0):
    front = Plate(LEG, (-100, 100), (lambda u: -0.05 + 0.05 * peak(0.5, 0.14)(u), -0.74), 0.028, 0.045,
                  lambda u, v: ridge * max(0, 1 - abs(u - 0.5) / 0.06) + 0.05 * math.sin(math.pi * v) * peak(0.5, 0.3)(u) + (0.012 * math.cos(u * math.pi * 2 * flutes) if flutes else 0))
    calf = Plate(LEG, (102, 258), (-0.06, -0.74), 0.02, 0.04, lambda u, v: 0.07 * math.sin(math.pi * min(v * 1.2, 1)))
    trim = front.geo(22 if not flutes else 34, 6, metal) + front.edges("tblr", 0.024, edge, 26) + calf.geo(12, 5, metal) + calf.edges("tb", 0.022, edge, 14)
    main = Geo()
    for y in (-0.2, -0.56):
        m, t = strap(LEG, y, 0.075, leather, buckle_metal, a=(84, 276), lift=0.07, buckles=(98,), n=12)
        main, trim = main + m, trim + t
    return front, main, trim


def sabaton(metal, edge, leather, lames=4, toe=0.9, sharp=0.35, spur=False):
    """Shoes of narrow plates. sharp is how pointed the toe is."""
    main = loft([ring(0.565, 0.57, -0.68, 20, 6), ring(0.57, 0.6, -0.86, 20, 6, z=-0.03), ring(0.58, 0.68, -1.0, 20, 5, z=-0.1), ring(0.56, 0.66, -1.04, 20, 5, z=-0.1)]).paint(leather)
    trim = Geo()

    def arch(t, z, push=0.0):
        far = smooth((-z - 0.45) / (toe - 0.45))
        w = lerp(0.61, 0.5 - 0.3 * sharp, far ** 1.6) + push
        h = lerp(0.44, 0.2, far ** 0.8) + push + 0.04 * max(0, 1 - abs(t - 0.5) / 0.1)
        a = math.pi * t
        c, s = math.cos(a), math.sin(a)
        r = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3)
        return (w * r * c, -1.03 + h * r * s, z)
    for k in range(lames):
        z0, z1 = -0.4 - (toe - 0.4) * k / lames, -0.4 - (toe - 0.4) * (k + 1) / lames - 0.05
        grow = 0.035 - 0.006 * k + 0.012
        lame = Plate(None, (0, 1), (0, 1))
        lame.at = lambda u, v, push=0, z0=z0, z1=z1, grow=grow: np.array(arch(u, lerp(z0, z1, v), grow + 0.016 * v + push))
        trim += lame.geo(14, 1, metal) + lame.edges("b", 0.012, metal, 14, 4)
    cap = Plate(None, (0, 1), (0, 1))  # the toe, closing to a point low down

    def toe_cap(u, v, push=0):
        x, y, z = arch(u, -toe - 0.03, 0.028 + push)
        k = math.cos(v * math.pi / 2) ** (0.55 + 0.5 * sharp)
        return np.array((x * k, -1.03 + (y + 1.03) * (0.12 + 0.88 * k), z - (0.2 + 0.34 * sharp) * math.sin(v * math.pi / 2)))
    cap.at = toe_cap
    trim += cap.geo(14, 5, metal) + cap.edges("t", 0.02, edge, 16, 4)
    heel = Plate(LEG, (110, 250), (-0.72, -1.03), 0.03, 0.04)
    trim += heel.geo(10, 2, metal) + heel.edges("t", 0.02, edge, 12)
    if spur:
        trim += tube([(0.3, -0.86, 0.6), (0, -0.86, 0.72), (-0.3, -0.86, 0.6)], 0.03, 4).paint(edge)
        for i in range(6):
            a = rad(60 * i)
            trim += tube([(0, -0.86, 0.86), (0, -0.86 + 0.13 * math.cos(a), 0.86 + 0.13 * math.sin(a))], lambda t: 0.035 * (1 - t), 4).paint(edge)
        trim += tube([(0, -0.86, 0.7), (0, -0.86, 0.86)], 0.028, 5).paint(edge)
    return main, trim


# Helmets --------------------------------------------------------------------------

def void(form, y=(0.5, -0.6), lift=-0.05):
    """The dark behind an eye slit."""
    return Plate(form, (-100, 100), y, lift, 0.02).geo(16, 4, VOID)


def aventail(color, w=0.86, low=-0.92, reach=360):
    """Mail that hangs from the helmet over the neck."""
    drape = Form([(-0.2, 0.71, 0.72, 0.02, 2.3), (-0.5, 0.74, 0.74, 0.02, 2.5), (-0.75, w, 0.78, 0.01, 2.8), (-1.1, w + 0.22, 0.84, 0, 3)])
    return mail(drape, (-reach / 2, reach / 2), (-0.3, low), 88, 14, color, 0.0)


def holes(piece, spots, size=0.022):
    """Breathing holes: small dark dots."""
    out = Geo()
    for u, v in spots:
        out += rivet(piece.at(u, v, -size * 0.25), piece.out(u, v), size)
    return out.paint(VOID)
