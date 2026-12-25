"""The Lantern set: a demon shogun in red lacquer and gold, with embers inside."""

import math

from kit import Geo, box, bump, gem, join, lathe, loft, mix, plate, rad, ring, rope, sheet, smooth, spike, spline, tube

GLOW = (1.0, 0.45, 0.12)
RED, DEEP, BLACK = (0.62, 0.1, 0.09), (0.36, 0.05, 0.06), (0.05, 0.035, 0.045)
GOLD, OLD_GOLD, BONE = (1.0, 0.74, 0.3), (0.72, 0.46, 0.16), (0.95, 0.86, 0.66)
CORD = (0.86, 0.6, 0.26)
HOT, WARM = (1, 1, 1), (0.75, 0.45, 0.3)


def around(angle, radius, y, z=0.0):
    """angle is from the back of the head: 0 behind, 180 at the face."""
    return (radius * math.sin(rad(angle)), y, z + radius * math.cos(rad(angle)))


def hat(model):
    main, trim, glow = Geo(), Geo(), Geo()

    # The bowl, with 16 raised ribs.
    rings = []
    for y, r in ((0.2, 0.78), (0.38, 0.79), (0.56, 0.75), (0.74, 0.64), (0.88, 0.47), (0.97, 0.27), (1.0, 0.1)):
        rings.append([(r * (1.035 if i % 2 else 0.985) * math.sin(2 * math.pi * i / 32), y, 0.02 + r * (1.035 if i % 2 else 0.985) * math.cos(2 * math.pi * i / 32)) for i in range(32)])
    main += loft(rings, color=RED).shade(lambda x, y, z: 0.72 + 0.4 * smooth(y))
    trim += lathe([(0.2, 0.96), (0.2, 1.0), (0.13, 1.03), (0.15, 1.08), (0.08, 1.13), (0.0, 1.2)], 12, GOLD).at(z=0.02)
    trim += loft([ring(0.8, 0.8, 0.17, 32, 2, z=0.02), ring(0.85, 0.85, 0.2, 32, 2, z=0.02), ring(0.85, 0.85, 0.27, 32, 2, z=0.02), ring(0.8, 0.8, 0.3, 32, 2, z=0.02)], color=GOLD)

    # The neck guard: four plates that flare out, each edged with gold and cord.
    for k in range(4):
        top, low = 0.2 - 0.2 * k, 0.2 - 0.2 * k - 0.25
        inner, reach = 0.76 + 0.1 * k, 128 - 7 * k

        def lame(u, v, top=top, low=low, inner=inner, reach=reach):
            angle = -reach + 2 * reach * u
            lift = 0.05 * (abs(angle) / 128) ** 2
            return around(angle, inner + 0.17 * v ** 1.3, top + (low - top) * v + lift, 0.02)
        main += sheet(lame, 26, 2, 0.035, color=lambda u, v: mix(RED, DEEP, 0.25 + 0.6 * (1 - v)), inside=BLACK)
        trim += tube([lame(i / 26, 1) for i in range(27)], 0.028, 5, color=GOLD)
        if k:
            for i in range(9):
                x, y, z = lame((i + 0.5) / 9, 0.12)
                angle = -reach + 2 * reach * (i + 0.5) / 9
                trim += box(0.05, 0.12, 0.04, color=CORD).turn(x=-30).turn(y=angle).at(x, y + 0.02, z)

    # Turned-back wings at the temples.
    wing = [(-0.02, -0.2), (0.2, -0.24), (0.36, -0.08), (0.37, 0.14), (0.22, 0.27), (-0.02, 0.2)]
    for grow, depth, color, target in ((1.0, 0.05, GOLD, "trim"), (0.8, 0.075, RED, "main")):
        flap = plate([(0.16 + (x - 0.16) * grow, y * grow) for x, y in wing], depth, color=color).turn(y=-28).at(0.72, 0.2, -0.46).both()
        if target == "trim":
            trim += flap
        else:
            main += flap
    glow += lathe([(0, -0.05), (0.07, -0.05), (0.07, 0.05), (0, 0.05)], 8, HOT).turn(x=90).turn(y=-28).at(0.88, 0.22, -0.56).both()

    # The peak over the eyes.
    def peak(u, v):
        angle = 180 - 72 + 144 * u
        dip = 0.04 * v + 0.03 * v * bump(angle - 180, 40)
        return around(angle, 0.78 + 0.28 * v * (0.55 + 0.45 * math.sin(math.pi * u)), 0.27 - dip, 0.02)
    main += sheet(peak, 18, 2, 0.04, color=DEEP, inside=BLACK)
    trim += tube([peak(i / 18, 1) for i in range(19)], 0.03, 5, color=GOLD)

    # The horns: one great crescent.
    curve = [(0.04, 0.4, -0.86), (0.4, 0.5, -0.98), (0.86, 0.92, -0.98), (1.1, 1.5, -0.88), (1.06, 2.1, -0.72), (0.8, 2.62, -0.56)]
    horn = tube(spline(curve, 20), lambda t: (0.03 + 0.16 * math.sin(math.pi * min(t * 0.72 + 0.2, 1)) ** 1.2 * (1 - t ** 6), 0.055 * (1 - 0.75 * t)), 6, up=(0, 0, 1), color=GOLD)
    trim += horn.shade(lambda x, y, z: 0.78 + 0.22 * smooth((y - 0.4) / 1.6)).both()
    # The sun between them.
    trim += lathe([(0, -0.06), (0.2, -0.06), (0.24, 0), (0.2, 0.06), (0, 0.06)], 16, GOLD).turn(x=90).at(0, 0.55, -0.98)
    for i in range(9):
        a = rad(-100 + 25 * i)
        trim += spike((0.2 * math.sin(a), 0.55 + 0.2 * math.cos(a), -0.98), ((0.36 + 0.05 * (i % 2)) * math.sin(a), 0.55 + (0.36 + 0.05 * (i % 2)) * math.cos(a), -1.0), 0.05, 4, GOLD)
    glow += lathe([(0, 0), (0.14, 0), (0.1, 0.05), (0, 0.08)], 12, HOT).turn(x=-90).at(0, 0.55, -1.03)

    # The mask: a shadowed face, burning eyes and a snarl.
    main += sheet(lambda u, v: around(180 - 80 + 160 * u, 0.64, 0.28 - 0.42 * v), 12, 1, color=BLACK)

    def mask(u, v):
        angle, y = -80 + 160 * u, 0.0 - 0.66 * v
        r = 0.675 + 0.17 * bump(angle, 11) * bump(v - 0.16, 0.2) + 0.09 * bump(abs(angle) - 36, 15) * bump(v - 0.27, 0.17)
        r += 0.1 * bump(angle, 30) * smooth((v - 0.72) / 0.28) - 0.1 * bump(v - 0.6, 0.085) * bump(angle / 36, 0.95)
        rise = 0.1 * smooth((abs(angle) - 26) / 45) * (1 - v)
        return around(180 + angle, r, y + rise)

    def mask_paint(u, v):
        angle = -80 + 160 * u
        mouth = bump(v - 0.6, 0.075) * (1 if abs(angle) < 42 else 0)
        crease = 0.4 * bump(abs(angle) - 19, 6) * bump(v - 0.36, 0.14)
        return mix(mix(RED, DEEP, 0.55 * v + crease), BLACK, min(mouth * 1.3, 1))
    main += sheet(mask, 32, 16, color=mask_paint)
    trim += tube([mask(i / 32, 0) for i in range(33)], 0.022, 4, color=GOLD)
    trim += tube([mask(i / 24, 1) for i in range(25)], 0.03, 4, color=GOLD)
    for x, down, size in ((0.1, 1, 0.13), (0.24, 1, 0.21), (0.17, -1, 0.17)):
        y = -0.35 if down > 0 else -0.46
        z = -math.sqrt(0.72 ** 2 - x ** 2)
        trim += spike((x, y, z), (x * 0.95, y - down * size, z - 0.05), 0.045, 5, BONE).both()
    for start, end in (((0.09, -0.2, -0.8), (0.52, -0.3, -0.66)), ((0.1, -0.25, -0.79), (0.42, -0.46, -0.72))):
        middle = ((start[0] + end[0]) / 2, (start[1] + end[1]) / 2 + 0.07, (start[2] + end[2]) / 2 - 0.05)
        trim += tube(spline([start, middle, end], 8), lambda t: 0.035 * (1 - t), 5, color=BONE).both()
    trim += tube(spline([(0.07, 0.08, -0.74), (0.28, 0.17, -0.7), (0.54, 0.34, -0.5)], 8), lambda t: (0.055 * math.sin(math.pi * (0.15 + 0.8 * t)), 0.04), 5, color=GOLD).both()
    glow += plate([(-0.13, -0.035), (0.0, -0.055), (0.14, 0.06), (0.02, 0.04)], 0.05, color=HOT).scale(1.15).turn(y=-22).at(0.27, 0.055, -0.655).both()
    glow += sheet(lambda u, v: around(180 - 30 + 60 * u, 0.645, -0.355 - 0.1 * v), 10, 1, color=WARM)

    model.add("Lantern_Hat", "Head", "Main", main)
    model.add("Lantern_Hat", "Head", "Trim", trim)
    model.add("Lantern_Hat", "Head", "Glow", glow)


def body(model):
    main, trim, glow = Geo(), Geo(), Geo()

    # Five bands of plates around the chest, held by rows of cord.
    for k in range(5):
        top = 0.66 - 0.33 * k
        w, d = 1.06 - 0.012 * k, 0.57 - 0.004 * k
        band = loft([ring(w, d, top, 32, 6), ring(w + 0.03, d + 0.03, top - 0.05, 32, 6), ring(w + 0.075, d + 0.075, top - 0.33, 32, 6), ring(w + 0.02, d + 0.02, top - 0.36, 32, 6)], color=RED)
        main += band.shade(lambda x, y, z, top=top: 0.66 + 0.42 * smooth((top - y) / 0.33))
        if k:
            for i in range(7):
                for side in (-1, 1):
                    trim += box(0.055, 0.15, 0.035, color=CORD).turn(x=side * -8).at(-0.78 + 0.26 * i, top - 0.03, side * (d + 0.045))
    trim += tube(ring(1.13, 0.645, -1.0, 36, 6), 0.035, 4, up=(0, 1, 0), closed=True, color=GOLD)

    # The breastplate, with a gold edge and a burning crest.
    main += loft([ring(1.09, 0.6, 0.52, 32, 6), ring(1.12, 0.65, 0.6, 32, 6), ring(1.03, 0.63, 0.86, 32, 5), ring(0.82, 0.55, 1.03, 32, 4)], color=RED).shade(lambda x, y, z: 0.85 + 0.25 * bump(x, 0.5))
    trim += tube(ring(1.13, 0.665, 0.57, 36, 6), 0.03, 4, up=(0, 1, 0), closed=True, color=GOLD)
    main += loft([ring(0.6, 0.52, 0.98, 24, 3), ring(0.72, 0.62, 1.16, 24, 3), ring(0.66, 0.56, 1.17, 24, 3), ring(0.55, 0.46, 1.0, 24, 3)], caps=(False, False), color=DEEP)
    trim += tube(ring(0.7, 0.6, 1.17, 28, 3), 0.028, 4, up=(0, 1, 0), closed=True, color=GOLD)

    def crest(geo):
        return geo.turn(x=90).turn(x=6).at(0, 0.26, -0.7)
    trim += crest(lathe([(0.24, -0.05), (0.33, -0.05), (0.36, 0), (0.33, 0.05), (0.24, 0.05), (0.24, -0.05)], 24, GOLD))
    main += crest(lathe([(0, -0.02), (0.26, -0.02), (0.26, 0.02), (0, 0.02)], 20, BLACK))
    flame = [(0, -0.2), (0.12, -0.15), (0.16, -0.03), (0.1, 0.07), (0.11, 0.17), (0.03, 0.12), (0.0, 0.24), (-0.06, 0.1), (-0.12, 0.14), (-0.13, 0.02), (-0.16, -0.05), (-0.1, -0.16)]
    glow += plate(flame, 0.06, color=HOT).paint(lambda x, y, z: mix(HOT, WARM, smooth((y + 0.1) / 0.3))).turn(x=6).at(0, 0.24, -0.735)
    for i in range(4):
        a = rad(45 + 90 * i)
        trim += tube([(0.34 * math.cos(a), 0.26 + 0.34 * math.sin(a), -0.7), (0.52 * math.cos(a), 0.26 + 0.44 * math.sin(a), -0.69)], lambda t: 0.05 * (1 - 0.8 * t), 4, color=GOLD)

    # A sacred rope for a belt, knotted in front, with two tassels.
    trim += rope(ring(1.2, 0.72, -0.72, 64, 5), 0.125, 17, 5, closed=True, color=CORD)
    for x, tilt in ((-0.17, 26), (0.17, -26)):
        trim += tube([(0, 0, 0), (x * 1.5, 0.1, -0.05), (x * 2.3, 0.0, -0.05), (x * 1.6, -0.13, -0.03), (0, 0, 0)], 0.055, 5, color=CORD).at(0, -0.7, -0.88)
        trim += tube(spline([(x * 0.2, -0.75, -0.88), (x * 0.9, -1.05, -0.9), (x, -1.25, -0.86)], 6), 0.045, 5, color=CORD)
        trim += lathe([(0, 0.06), (0.07, 0.03), (0.055, -0.02), (0.1, -0.08), (0.12, -0.36), (0, -0.35)], 8, CORD).at(x, -1.26, -0.86)
    trim += lathe([(0, -0.1), (0.1, -0.06), (0.13, 0), (0.1, 0.06), (0, 0.1)], 10, GOLD).turn(x=90).at(0, -0.7, -0.92)
    glow += gem(0.06, 0.1, 6, HOT).turn(x=90).at(0, -0.7, -1.02)

    # Short plates below the belt.
    for angle in range(0, 360, 45):
        a = rad(angle)
        x, z = 1.0 * math.sin(a), 0.62 * math.cos(a)
        if angle in (90, 270):
            x *= 1.12
        width = 0.62 if angle % 90 == 0 else 0.46
        piece = box(width * 1.08, 0.36, 0.05, top=(0.9, 1), color=RED).bevel(0.02)
        main += piece.shade(lambda px, py, pz: 0.8 + 0.5 * smooth(0.5 - py * 2)).turn(x=-20).turn(y=angle).at(x * 1.08, -1.0, z * 1.12)
        trim += box(width * 1.12, 0.05, 0.075, color=GOLD).at(0, -0.17, 0).turn(x=-20).turn(y=angle).at(x * 1.08, -1.0, z * 1.12)
    model.add("Lantern_Body", "Torso", "Main", main)
    model.add("Lantern_Body", "Torso", "Trim", trim)
    model.add("Lantern_Body", "Torso", "Glow", glow)

    # The cape, torn and burnt at the bottom.
    def cape(u, v):
        x = (u - 0.5) * (1.9 + 0.75 * v)
        tear = 0.0
        if v > 0.93:
            tear = 0.32 * abs(math.sin(u * 23.0)) * abs(math.sin(u * 9.0 + 1))
        fold = 0.075 * math.sin(u * math.pi * 7) * (0.35 + 0.65 * v)
        return (x, 0.98 - 3.15 * v + tear, 0.72 + 0.34 * smooth(v * 1.4) + fold - 0.16 * (2 * u - 1) ** 2 * (1 - v))

    def cape_paint(u, v):
        fold = 0.78 + 0.3 * (0.5 - 0.5 * math.sin(u * math.pi * 7))
        color = mix(RED, DEEP, 0.35 + 0.45 * v)
        if v > 0.72:
            color = mix(color, BLACK, smooth((v - 0.72) / 0.25) * 0.85)
        return tuple(c * fold for c in color)
    model.add("Lantern_Body", "Torso", "Cape", sheet(cape, 28, 14, 0.03, color=cape_paint, inside=DEEP),
              bones=[("A", [(0, 0.98 - 3.15 * i / 5, 0.72 + 0.34 * smooth(i / 5 * 1.4)) for i in range(6)], lambda x, y, z: 1)], soft=80)

    # Shoulder guards on the arms: six rows that tip outwards.
    main, trim = Geo(), Geo()
    for k in range(5):
        top = 1.08 - 0.27 * k

        def guard(u, v, top=top, k=k):
            z = (u - 0.5) * (1.34 + 0.05 * k)
            return (0.62 + 0.035 * k + 0.1 * v + 0.16 * (1 - (2 * u - 1) ** 2), top - 0.31 * v, z)
        main += sheet(guard, 10, 2, -0.045, color=lambda u, v: tuple(c * (0.68 + 0.42 * v) for c in RED), inside=BLACK)
        trim += tube([guard(i / 10, 1) for i in range(11)], 0.027, 4, color=GOLD)
        if k:
            for i in range(6):
                x, y, z = guard((i + 0.5) / 6, 0.1)
                trim += box(0.035, 0.14, 0.055, color=CORD).at(x + 0.02, y + 0.02, z)

    def top_plate(u, v):
        z = (u - 0.5) * 1.42
        return (0.34 + 0.32 * v + 0.12 * (1 - (2 * u - 1) ** 2), 1.2 - 0.16 * v ** 2, z)
    trim += sheet(top_plate, 10, 3, 0.05, color=GOLD, inside=OLD_GOLD)
    tip = lambda geo: geo.turn(z=9).at(0.04, -0.02, 0)
    sleeve = loft([ring(0.42, 0.42, 1.12, 20, 4), ring(0.56, 0.56, 1.0, 20, 7), ring(0.565, 0.565, 0.4, 20, 8), ring(0.565, 0.565, -0.1, 20, 8)], color=DEEP)
    main = sleeve.shade(lambda x, y, z: 0.6 + 0.12 * math.sin(y * 22)).turn(z=-9) + main
    model.add_both("Lantern_Body", "Arm", "Main", tip(main))
    model.add_both("Lantern_Body", "Arm", "Trim", tip(trim))


def gloves(model):
    main, trim, glow = Geo(), Geo(), Geo()
    main += loft([ring(0.56, 0.56, 0.12, 24, 5), ring(0.64, 0.64, 0.08, 24, 5), ring(0.6, 0.6, -0.25, 24, 5), ring(0.56, 0.56, -0.66, 24, 5)], color=RED).shade(lambda x, y, z: 0.7 + 0.4 * smooth(y + 0.8))
    # Steel strips down the forearm.
    for angle in range(0, 360, 45):
        a = rad(angle)
        reach = 0.6 if angle % 90 == 0 else 0.72
        trim += box(0.15, 0.62, 0.05, top=(1.2, 1), color=OLD_GOLD).bevel(0.015).turn(y=angle).at(reach * math.sin(a), -0.27, reach * math.cos(a))
    for y, size in ((0.1, 0.66), (-0.64, 0.6)):
        trim += tube(ring(size, size, y, 28, 5), 0.045, 5, up=(0, 1, 0), closed=True, color=GOLD)
    # The fist.
    main += loft([ring(0.55, 0.55, -0.62, 24, 5), ring(0.62, 0.6, -0.74, 24, 5), ring(0.61, 0.6, -0.95, 24, 5), ring(0.54, 0.54, -1.05, 24, 5)], color=BLACK)
    for i in range(4):
        x = -0.42 + 0.28 * i
        trim += box(0.24, 0.26, 0.12, top=(0.92, 0.7), color=GOLD).bevel(0.03).at(x, -0.88, -0.62)
        trim += lathe([(0.12, 0.0), (0.1, -0.06), (0.0, -0.2)], 6, GOLD).at(x, -1.04, -0.34)
    # Flames that rise from the wrist along the outside.
    tongue = [(-0.17, 0), (0.17, 0), (0.24, 0.24), (0.15, 0.46), (0.22, 0.66), (0.06, 0.6), (0.0, 0.98), (-0.1, 0.62), (-0.09, 0.42), (-0.22, 0.26)]
    for turn, size, lean in ((90, 1.12, 24), (40, 0.86, 30), (140, 0.86, 30), (178, 0.62, 34)):
        a = rad(turn)
        flame = plate([(x * size, y * size) for x, y in tongue], 0.07, color=GOLD).bevel(0.025)
        trim += flame.shade(lambda x, y, z: 0.7 + 0.4 * smooth(y)).turn(x=lean).turn(y=turn).at(0.62 * math.sin(a), -0.62, 0.62 * math.cos(a))
        core = plate([(x * size * 0.5, 0.12 + y * size * 0.62) for x, y in tongue], 0.1, color=HOT).paint(lambda x, y, z: mix(HOT, WARM, smooth(y * 1.5)))
        glow += core.turn(x=lean).turn(y=turn).at(0.62 * math.sin(a), -0.62, 0.62 * math.cos(a))
    glow += tube(ring(0.63, 0.63, -0.69, 24, 5), 0.028, 4, up=(0, 1, 0), closed=True, color=HOT)
    model.add_both("Lantern_Gloves", "Arm", "Main", main)
    model.add_both("Lantern_Gloves", "Arm", "Trim", trim)
    model.add_both("Lantern_Gloves", "Arm", "Glow", glow)


def legs(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # Thigh plates, split at the side.
    for k in range(3):
        top = 0.86 - 0.3 * k

        def thigh(u, v, top=top, k=k):
            angle = rad(-28 + 150 * u)  # from the front round to the outside
            r = 0.6 + 0.04 * k + 0.08 * v
            c, s = math.cos(angle), math.sin(angle)
            r *= (abs(c) ** 4 + abs(s) ** 4) ** -0.25
            return (r * s, top - 0.34 * v, -r * c)
        main += sheet(thigh, 12, 2, -0.04, color=lambda u, v: tuple(c * (0.68 + 0.42 * v) for c in RED), inside=BLACK)
        trim += tube([thigh(i / 12, 1) for i in range(13)], 0.026, 4, color=GOLD)
        if k:
            for i in range(6):
                x, y, z = thigh((i + 0.5) / 6, 0.08)
                trim += box(0.05, 0.13, 0.05, color=CORD).turn(y=28 - 150 * (i + 0.5) / 6).at(x, y + 0.02, z)
    # Shins and split-toed boots.
    main += loft([ring(0.55, 0.55, 0.04, 24, 5), ring(0.62, 0.62, 0.0, 24, 5), ring(0.6, 0.62, -0.3, 24, 5), ring(0.56, 0.57, -0.66, 24, 8), ring(0.56, 0.57, -0.78, 24, 8)], color=DEEP).shade(lambda x, y, z: 0.75 + 0.5 * smooth(y + 0.8))
    main += loft([ring(0.565, 0.565, -0.7, 24, 8), ring(0.6, 0.69, -0.8, 24, 7, z=-0.09), ring(0.62, 0.78, -0.93, 24, 6, z=-0.16), ring(0.61, 0.79, -1.02, 24, 6, z=-0.17)], color=BLACK)
    for x, w in ((-0.2, 0.36), (0.24, 0.28)):
        trim += box(w, 0.2, 0.34, top=(0.8, 0.55), shift=(0, 0.06), color=GOLD).bevel(0.045, 2).at(x, -0.9, -0.84)
    # The shin guard, with a ridge down the middle.
    for x, w in ((0, 0.4), (0.33, 0.26), (-0.33, 0.26)):
        tall = 0.92 if x == 0 else 0.7
        outline = [(-w / 2, -tall / 2), (w / 2, -tall / 2), (w / 2, tall / 2 - 0.1), (0, tall / 2 + 0.06), (-w / 2, tall / 2 - 0.1)]
        trim += plate(outline, 0.12, 0.72, GOLD if x == 0 else OLD_GOLD).bevel(0.02).turn(y=-x * 85).at(x * 1.05, -0.27, -0.66 + abs(x) * 0.28)
    # A horned knee.
    trim += lathe([(0, 0.17), (0.16, 0.12), (0.24, 0.0), (0.24, -0.05)], 10, GOLD).turn(x=-90).at(0, 0.28, -0.64)
    for side in (-1, 1):
        trim += tube(spline([(side * 0.12, 0.34, -0.72), (side * 0.3, 0.5, -0.84), (side * 0.27, 0.8, -0.88)], 8), lambda t: 0.065 * (1 - t), 5, color=GOLD)
    glow += gem(0.1, 0.13, 8, HOT).turn(x=90).at(0, 0.28, -0.81)
    glow += plate([(-0.03, -0.32), (0.03, -0.32), (0.035, 0.2), (0, 0.3), (-0.035, 0.2)], 0.05, color=HOT).at(0, -0.3, -0.735)
    for y in (-0.02, -0.68):
        trim += tube(ring(0.61 if y > -0.1 else 0.58, 0.62 if y > -0.1 else 0.59, y, 28, 5), 0.04, 5, up=(0, 1, 0), closed=True, color=GOLD)
    model.add_both("Lantern_Legs", "Leg", "Main", main)
    model.add_both("Lantern_Legs", "Leg", "Trim", trim)
    model.add_both("Lantern_Legs", "Leg", "Glow", glow)


def make(model):
    hat(model)
    body(model)
    gloves(model)
    legs(model)
