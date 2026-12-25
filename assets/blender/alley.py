"""The Alley set: a street reaper. Hood, torn coat, claws, and eyes in the dark."""

import math

from kit import Geo, box, bump, gem, hull, join, lathe, loft, mix, plate, rad, ring, sheet, smooth, spike, spline, tube

GLOW = (0.72, 0.4, 1.0)
CLOTH, DARK, BLACK = (0.34, 0.27, 0.49), (0.18, 0.145, 0.27), (0.035, 0.03, 0.05)
STEEL, GUN, BONE = (0.66, 0.6, 0.8), (0.3, 0.27, 0.38), (0.85, 0.8, 0.9)
WRAP = (0.62, 0.56, 0.7)
SCARF = (0.52, 0.22, 0.8)
HOT, WARM = (1, 1, 1), (0.62, 0.62, 0.62)


def around(angle, radius, y, z=0.0):
    return (radius * math.sin(rad(angle)), y, z + radius * math.cos(rad(angle)))


def hat(model):
    main, trim, glow = Geo(), Geo(), Geo()

    # The hood: arches from one side of the face to the other, closing behind in a point.
    def hood(u, v):
        t = rad(-134 + 268 * u)
        close = max(0, (v - 0.4) / 0.6)
        size = (1 + 0.1 * math.sin(math.pi * min(v * 1.6, 1))) * math.sqrt(max(1 - close ** 2.4, 0))
        peak = bump(t, 0.42) * (1 - v) ** 1.5
        crease = 1 + 0.035 * math.sin(t * 5 + v * 7) * math.sin(math.pi * v)
        x = 0.76 * size * math.sin(t) * crease
        y = 0.12 + 0.84 * size * math.cos(t) * crease + 0.1 * peak
        z = -0.72 + 1.5 * v - 0.3 * peak - 0.12 * math.cos(t) * (1 - v)
        return (x, y + 0.42 * close ** 2, z + 0.34 * close ** 3)

    def hood_paint(u, v):
        fold = 0.85 + 0.25 * math.sin((u - 0.5) * 24 + v * 7)
        return tuple(c * fold for c in mix(CLOTH, DARK, 0.55 * abs(2 * u - 1) + 0.2 * v))
    main += sheet(hood, 24, 12, 0.07, color=hood_paint, inside=BLACK)
    trim += tube([hood(i / 24, 0) for i in range(25)], 0.045, 5, color=GUN)
    glow += tube([tuple(np_add(hood(i / 24, 0.09), 0.012)) for i in range(25)], 0.016, 3, color=WARM)

    main += sheet(lambda u, v: around(-112 + 224 * u, 0.67 + 0.1 * v, 0.35 - 1.0 * v), 16, 2, -0.03, color=DARK, inside=BLACK)

    # Nothing in there but a mask and two eyes.
    main += sheet(lambda u, v: around(180 - 88 + 176 * u, 0.64, 0.52 - 1.05 * v), 14, 2, color=BLACK)
    main += lathe([(0, 0.7), (0.4, 0.68), (0.58, 0.6), (0.64, 0.46), (0.64, 0.38), (0, 0.38)], 18, BLACK)
    eye = [(-0.17, 0.0), (-0.04, -0.06), (0.12, 0.0), (0.2, 0.13), (0.02, 0.055)]
    glow += plate(eye, 0.05, color=HOT).turn(y=-22).at(0.27, 0.1, -0.645).both()
    glow += plate([(-0.05, 0), (0, -0.012), (0.26, 0.17), (0.0, 0.03)], 0.03, color=WARM).turn(y=-34).at(0.42, 0.16, -0.58)

    def mask(u, v):
        angle = -72 + 144 * u
        r = 0.68 + 0.14 * bump(angle, 13) * (1 - v) + 0.13 * bump(angle, 26) * smooth((v - 0.55) / 0.45) + 0.05 * bump(abs(angle) - 40, 12) * (1 - v)
        y = 0.02 - 0.56 * v + 0.12 * smooth((abs(angle) - 24) / 40) * (1 - v) - 0.1 * bump(angle, 24) * v
        return around(180 + angle, r, y)
    trim += sheet(mask, 20, 8, color=lambda u, v: mix(GUN, BLACK, 0.75 * bump(v - 0.55, 0.16) + 0.35 * v))
    for i in range(9):  # a grin too wide for a face
        angle = -48 + 12 * i
        y = -0.3 + 0.13 * (abs(angle) / 48) ** 1.6
        r = 0.745 + 0.06 * bump(angle, 26)
        x, _, z = around(180 + angle, r, 0)
        for side in (1, -1):
            trim += spike((x, y + side * 0.075, z), (x * 1.01, y - side * 0.03, z * 1.03), 0.045, 4, BONE)
    glow += tube([around(180 - 54 + 108 * i / 14, 0.735 + 0.06 * bump(-54 + 108 * i / 14, 26), -0.3 + 0.13 * (abs(-54 + 108 * i / 14) / 48) ** 1.6) for i in range(15)], (0.045, 0.02), 4, up=(0, 1, 0), color=WARM)

    # One horn, through the hood.
    horn = tube(spline([(0.4, 0.5, -0.66), (0.62, 0.86, -0.82), (0.66, 1.28, -0.7), (0.5, 1.62, -0.44)], 14), lambda t: 0.13 * (1 - t) ** 0.8 * (1 + 0.1 * math.sin(t * 50)), 7, color=BONE)
    trim += horn.shade(lambda x, y, z: 0.35 + 0.65 * smooth((y - 0.5) / 1.0))
    glow += tube([(0.4 + 0.15 * math.cos(a), 0.52 + 0.09 * math.sin(a), -0.7 + 0.05 * math.sin(a)) for a in [2 * math.pi * i / 10 for i in range(10)]], 0.022, 4, closed=True, color=HOT)

    model.add("Alley_Hat", "Head", "Main", main)
    model.add("Alley_Hat", "Head", "Trim", trim)
    model.add("Alley_Hat", "Head", "Glow", glow)


def np_add(point, up):
    x, y, z = point
    length = math.sqrt(x * x + (y - 0.12) ** 2) or 1
    return (x + x / length * up, y + (y - 0.12) / length * up, z)


def body(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # A vest, with the coat open over it.
    main += loft([ring(1.03, 0.54, -1.03, 32, 8), ring(1.04, 0.55, 0.6, 32, 8), ring(0.9, 0.5, 1.03, 32, 5)], color=DARK).shade(lambda x, y, z: 0.7 + 0.3 * math.sin(y * 20) ** 2)

    def coat(u, v):
        angle = -156 + 312 * u  # from the front left, round the back
        a = rad(angle)
        c, s = math.cos(a), math.sin(a)
        r = (abs(s / 1.12) ** 7 + abs(c / 0.64) ** 7) ** (-1 / 7)
        r += 0.02 * math.sin(angle * 0.12) * v
        return (r * s, 1.0 - 1.72 * v, r * c)
    main += sheet(coat, 34, 5, 0.05, color=lambda u, v: tuple(c * (0.85 + 0.22 * math.sin(u * 40)) for c in CLOTH), inside=BLACK)
    for u in (0, 1):
        trim += tube([coat(u, i / 5) for i in range(6)], 0.035, 4, color=GUN)
        side = -1 if u == 0 else 1
        lapel = hull([(0.42 * side, 1.02, -0.62), (0.78 * side, 1.04, -0.5), (0.86 * side, 0.55, -0.72), (0.5 * side, 0.1, -0.7), (0.45 * side, 0.12, -0.66), (0.8 * side, 0.9, -0.58), (0.62 * side, 0.6, -0.76)], CLOTH)
        main += lapel

    def collar(u, v):
        angle = -140 + 280 * u
        a = rad(angle)
        return ((0.72 + 0.16 * v) * math.sin(a), 0.92 + 0.3 * v, 0.02 + (0.62 + 0.14 * v) * math.cos(a))
    main += sheet(collar, 20, 2, 0.05, color=CLOTH, inside=BLACK)

    # Two straps that cross, and what hangs from them.
    for side in (-1, 1):
        for z, tip in ((-0.7, 1), (0.71, -1)):
            path = [(side * (0.8 - 1.5 * t), 0.92 - 1.62 * t, z - 0.03 * tip * math.sin(math.pi * t)) for t in [i / 6 for i in range(7)]]
            trim += tube(path, (0.085, 0.03), 4, up=(0, 0, 1), square=True, color=(0.2, 0.15, 0.24))
    trim += lathe([(0, -0.05), (0.2, -0.05), (0.24, 0), (0.2, 0.05), (0, 0.05)], 12, GUN).turn(x=90).at(0, 0.06, -0.67)
    glow += gem(0.13, 0.16, 6, HOT).turn(x=90).at(0, 0.06, -0.7)
    for i in range(3):  # throwing knives
        trim += plate([(-0.035, 0.16), (0.035, 0.16), (0.045, -0.02), (0, -0.2), (-0.045, -0.02)], 0.035, color=STEEL).turn(z=-20).at(-0.27 - 0.16 * i, -0.24 - 0.17 * i, -0.78)

    # Belts.
    for y, tilt, size in ((-0.74, 5, 0.075), (-0.86, -6, 0.06)):
        belt = tube(ring(1.13, 0.67, 0, 32, 7), (0.03, size), 4, up=(0, 1, 0), closed=True, square=True, color=(0.2, 0.15, 0.24))
        trim += belt.turn(z=tilt).at(0, y, 0)
    trim += box(0.34, 0.26, 0.08, color=STEEL).bevel(0.03).at(0, -0.77, -0.7)
    trim += box(0.24, 0.34, 0.2, color=GUN).bevel(0.03).at(0.78, -0.92, -0.62)
    trim += box(0.24, 0.3, 0.2, color=GUN).bevel(0.03).at(-0.74, -0.86, -0.62)

    # The mark on the back: three cuts through a broken ring.
    glow += tube([(0.42 * math.cos(a), 0.32 + 0.42 * math.sin(a), 0.7) for a in [rad(-60 + 300 * i / 22) for i in range(23)]], lambda t: 0.035 * math.sin(math.pi * (0.1 + 0.85 * t)), 4, color=HOT)
    for i in range(3):
        x = -0.2 + 0.2 * i
        glow += plate([(-0.07, 0.34), (0.03, 0.12), (0.06, -0.3), (-0.03, -0.05)], 0.05, color=HOT).at(x, 0.32, 0.71)
    model.add("Alley_Body", "Torso", "Main", main)
    model.add("Alley_Body", "Torso", "Trim", trim)
    model.add("Alley_Body", "Torso", "Glow", glow)

    # The coat's tails, split behind and in rags.
    def tail(side):
        def fn(u, v):
            angle = rad(side * (3 + 128 * u))
            c, s = math.cos(angle), math.sin(angle)
            r = (abs(s / 1.14) ** 5 + abs(c / 0.68) ** 5) ** (-1 / 5) * (1 + 0.24 * v)
            rag = 0.42 * abs(math.sin(u * 14 + side)) * abs(math.sin(u * 5.5 + 0.6)) if v > 0.95 else 0
            wave = 0.05 * math.sin(u * 19) * v
            return ((r + wave) * s, -0.7 - 2.0 * v * (1 - 0.18 * u) + rag, (r + wave) * c)
        def color(u, v):
            fold = 0.82 + 0.25 * math.sin(u * 19)
            return tuple(c * fold for c in mix(CLOTH, BLACK, 0.7 * smooth((v - 0.35) / 0.65)))
        return sheet(fn, 14, 8, 0.03 * side, color=color, inside=BLACK)

    def tail_bones(name, x, z, side):
        near = lambda px, py, pz: 1 if px * side > 0 else 0
        return (name, [(x * (1 + 0.05 * i), -0.7 - 0.5 * i, z * (1 + 0.06 * i)) for i in range(5)], near)
    model.add("Alley_Body", "Torso", "Cape", tail(1) + tail(-1), soft=80, limit=1200,
              bones=[tail_bones("R", 0.6, 0.62, 1), tail_bones("L", -0.6, 0.62, -1)])

    # The scarf: wound twice around the neck, with two long ends.
    scarf = Geo()
    for y, w, d, tilt, thick in ((0.92, 0.84, 0.76, 5, 0.16), (1.06, 0.8, 0.74, -6, 0.13)):
        loop = tube(ring(w, d, 0, 24, 2.6), (thick, thick * 0.9), 7, up=(0, 1, 0), closed=True, color=SCARF)
        scarf += loop.turn(x=-14, z=tilt).at(0, y, -0.02)
    scarf = scarf.shade(lambda x, y, z: 0.75 + 0.28 * math.sin(math.atan2(x, z) * 9 + y * 26))
    bones = []
    for name, side, long in (("A", -1, 2.9), ("B", 1, 2.35)):
        def end(u, v, side=side, long=long):
            wave = 0.06 * math.sin(v * 7 + side)
            rag = 0.2 * abs(math.sin(u * 9 + side)) if v > 0.97 else 0
            return (side * (0.34 + 0.16 * v) + (u - 0.5) * (0.36 + 0.14 * v), 1.0 - long * v + rag, 0.76 + 0.3 * smooth(v * 2) + wave + 0.03 * math.sin(u * 9))
        scarf += sheet(end, 4, 12, 0.035, color=lambda u, v: tuple(c * (0.8 + 0.2 * math.sin(u * 9)) for c in mix(SCARF, BLACK, 0.75 * smooth((v - 0.55) / 0.45))), inside=SCARF)
        path = [(side * (0.34 + 0.16 * i / 5), 1.0 - long * i / 5, 0.76 + 0.3 * smooth(i / 5 * 2)) for i in range(6)]
        bones.append((name, path, lambda px, py, pz, side=side: 1 if pz > 0.62 and px * side > 0 else 0))
    bones.append(("N", [(0, 1.05, 0), (0, 0.85, 0)], lambda px, py, pz: 0 if pz > 0.62 and abs(px) > 0.05 and py < 1.02 else 0.6))
    model.add("Alley_Body", "Torso", "Scarf", scarf, bones=bones, soft=80, limit=1300)

    # Sleeves, with spiked plates on the shoulders.
    main, trim, glow = Geo(), Geo(), Geo()
    main += loft([ring(0.42, 0.42, 1.12, 20, 4), ring(0.57, 0.57, 1.0, 20, 7), ring(0.58, 0.58, 0.3, 20, 8), ring(0.6, 0.6, -0.12, 20, 8), ring(0.66, 0.66, -0.14, 20, 7), ring(0.66, 0.66, 0.08, 20, 7), ring(0.585, 0.585, 0.1, 20, 8)], color=CLOTH).shade(lambda x, y, z: 0.82 + 0.2 * math.sin(y * 15 + x * 4))
    for k in range(3):
        def guard(u, v, k=k):
            a = rad(-62 + 124 * u)
            r = 0.64 + 0.06 * k + 0.1 * v
            return (0.05 + r * math.cos(a) * 1.05, 1.14 - 0.24 * k - 0.36 * v - 0.12 * (2 * u - 1) ** 2, r * math.sin(a) * 1.05)
        trim += sheet(guard, 10, 2, -0.045, color=lambda u, v: tuple(c * (0.7 + 0.4 * v) for c in GUN), inside=BLACK)
        for u in ((0.5,) if k == 0 else (0.25, 0.75)):
            x, y, z = guard(u, 0.45)
            trim += spike((x, y, z), (x * 1.42 + 0.06, y + 0.24, z * 1.4), 0.085, 5, BONE).shade(lambda px, py, pz: 0.6 + 0.4 * smooth((px - 0.6) / 0.4))
        glow += tube([guard(i / 10, 1.02) for i in range(11)], 0.014, 3, color=WARM)
    model.add_both("Alley_Body", "Arm", "Main", main)
    model.add_both("Alley_Body", "Arm", "Trim", trim)
    model.add_both("Alley_Body", "Arm", "Glow", glow)


def gloves(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # Bandages, wound on in a hurry.
    main += loft([ring(0.55, 0.55, 0.0, 20, 7), ring(0.55, 0.55, -0.7, 20, 7)], color=DARK)
    for i in range(6):
        y, tilt = 0.0 - 0.125 * i, (7, -9, 5, -6, 10, -4)[i]
        band = tube(ring(0.575, 0.575, 0, 20, 7), (0.028, 0.075), 4, up=(0, 1, 0), closed=True, square=True, color=WRAP)
        main += band.shade(lambda px, py, pz, i=i: 0.72 + 0.1 * (i % 3) + 1.2 * py).turn(z=tilt, x=tilt * 0.6).at(0, y, 0)
    main += sheet(lambda u, v: (0.62 + 0.12 * v, -0.4 - 0.46 * v, 0.2 + (u - 0.5) * 0.16 + 0.05 * math.sin(v * 6)), 1, 4, 0.02, color=WRAP)
    main += loft([ring(0.55, 0.55, -0.66, 20, 7), ring(0.6, 0.6, -0.76, 20, 6), ring(0.6, 0.6, -0.96, 20, 6), ring(0.52, 0.52, -1.06, 20, 6)], color=BLACK)
    # A steel plate over the back of the hand, and three claws.
    trim += hull([(-0.5, -0.5, -0.58), (0.5, -0.5, -0.58), (0.56, -0.92, -0.6), (-0.56, -0.92, -0.6), (-0.36, -0.42, -0.68), (0.36, -0.42, -0.68), (0.44, -0.9, -0.74), (-0.44, -0.9, -0.74)], GUN).bevel(0.03)
    for x in (-0.34, 0.0, 0.34):
        long = 1.1 if x == 0 else 0.92
        path = spline([(x, -0.72, -0.66), (x * 1.08, -1.0, -0.86), (x * 1.16, -1.0 - long * 0.55, -0.92), (x * 1.2, -1.0 - long, -0.66)], 9)
        trim += tube(path, lambda t: (0.045 * (1 - 0.7 * t), 0.12 * (1 - t) ** 0.7), 6, up=(1, 0, 0), color=STEEL).shade(lambda px, py, pz: 0.6 + 0.5 * smooth((-py - 0.8) / 0.8))
        glow += tube([(p[0], p[1], p[2] - 0.085 * (1 - i / 9) ** 0.7) for i, p in enumerate(path)][1:], lambda t: 0.024 * (1 - t), 4, color=HOT)
        trim += lathe([(0, 0.05), (0.09, 0.03), (0.1, -0.05), (0, -0.07)], 7, STEEL).turn(x=-70).at(x, -0.72, -0.72)
    glow += gem(0.09, 0.09, 6, HOT).turn(x=90).at(0, -0.56, -0.67)
    model.add_both("Alley_Gloves", "Arm", "Main", main)
    model.add_both("Alley_Gloves", "Arm", "Trim", trim)
    model.add_both("Alley_Gloves", "Arm", "Glow", glow)


def legs(model):
    main, trim, glow = Geo(), Geo(), Geo()
    main += loft([ring(0.54, 0.54, 0.99, 20, 8), ring(0.57, 0.57, 0.5, 20, 7), ring(0.545, 0.545, 0.1, 20, 8), ring(0.56, 0.56, -0.2, 20, 7)], color=DARK).shade(lambda x, y, z: 0.85 + 0.2 * math.sin(y * 17 + x * 5))
    # Straps and a pair of daggers on the thigh.
    for y, tilt in ((0.62, 6), (0.36, -5)):
        trim += tube(ring(0.6, 0.6, 0, 20, 7), (0.03, 0.055), 4, up=(0, 1, 0), closed=True, square=True, color=(0.2, 0.15, 0.24)).turn(z=tilt).at(0, y, 0)
        trim += box(0.16, 0.15, 0.06, color=STEEL).bevel(0.02).at(-0.16, y, -0.63)
    for z in (-0.16, 0.18):
        trim += plate([(-0.06, 0.1), (0.06, 0.1), (0.07, -0.26), (0, -0.46), (-0.07, -0.26)], 0.05, color=STEEL).turn(y=90).turn(x=8).at(0.68, 0.5, z)
        trim += tube([(0.68, 0.6, z), (0.68, 0.9, z - 0.04)], 0.045, 5, color=BLACK)
        trim += box(0.07, 0.05, 0.2, color=GUN).at(0.68, 0.61, z)
    # Tall boots of overlapping plates.
    main += loft([ring(0.6, 0.6, -0.1, 24, 6), ring(0.63, 0.63, -0.16, 24, 6), ring(0.58, 0.58, -0.6, 24, 8), ring(0.6, 0.67, -0.8, 24, 7, z=-0.07), ring(0.62, 0.78, -0.94, 24, 6, z=-0.17), ring(0.61, 0.78, -1.02, 24, 6, z=-0.17)], color=BLACK)
    for k in range(3):
        y = -0.14 - 0.2 * k
        shape = [(-0.36, 0.1), (0, 0.17), (0.36, 0.1), (0.32, -0.14), (0, -0.24), (-0.32, -0.14)]
        trim += plate(shape, 0.12, 0.7, GUN).bevel(0.018).turn(x=-6).at(0, y, -0.65)
        glow += tube([(-0.3, y - 0.1, -0.7), (0, y - 0.2, -0.73), (0.3, y - 0.1, -0.7)], 0.013, 3, color=WARM)
    trim += hull([(-0.42, -0.86, -0.72), (0.42, -0.86, -0.72), (-0.46, -1.0, -0.7), (0.46, -1.0, -0.7), (0, -0.9, -1.16), (0, -1.01, -1.2), (-0.26, -0.8, -0.8), (0.26, -0.8, -0.8)], STEEL).shade(lambda x, y, z: 0.7 + 0.4 * smooth((-z - 0.7) / 0.5))
    # The knee, and a blade behind the heel.
    trim += hull([(-0.3, 0.2, -0.56), (0.3, 0.2, -0.56), (0, 0.42, -0.6), (-0.26, -0.06, -0.58), (0.26, -0.06, -0.58), (0, 0.16, -0.86), (0, -0.12, -0.66)], GUN).bevel(0.02)
    blade = [(0.5, -0.98), (0.8, -0.86), (1.1, -0.42), (1.18, 0.12), (0.98, -0.3), (0.72, -0.58), (0.5, -0.66)]
    trim += plate([(z, y) for z, y in blade], 0.08, color=STEEL).turn(y=-90)
    glow += tube([(0, y, z) for z, y in blade[1:4]], lambda t: 0.028 * (1 - 0.7 * t), 4, color=HOT)
    glow += gem(0.07, 0.1, 6, HOT).turn(x=90).at(0, 0.26, -0.72)
    model.add_both("Alley_Legs", "Leg", "Main", main)
    model.add_both("Alley_Legs", "Leg", "Trim", trim)
    model.add_both("Alley_Legs", "Leg", "Glow", glow)


def make(model):
    hat(model)
    body(model)
    gloves(model)
    legs(model)
