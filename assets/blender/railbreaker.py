"""The Railbreaker set: a train engine that learned to fight."""

import math

from kit import Geo, box, bump, gem, hull, join, lathe, loft, mix, plate, rad, ring, sheet, smooth, spike, spline, tube

GLOW = (0.3, 0.95, 0.85)
STEEL, DEEP, BLACK = (0.3, 0.42, 0.47), (0.16, 0.22, 0.26), (0.035, 0.045, 0.055)
CHROME, IRON, RUST = (0.72, 0.8, 0.83), (0.36, 0.42, 0.46), (0.85, 0.42, 0.16)
HOT, WARM = (1, 1, 1), (0.45, 0.6, 0.6)


def sides(points):
    """The same points on both sides of the middle."""
    return [(s * x, y, z) for x, y, z in points for s in (1, -1)]


def bolt(x, y, z, size=0.05):
    return lathe([(0, 0.03), (size * 0.8, 0.03), (size, 0), (size, -0.02), (0, -0.02)], 6, CHROME).turn(x=-90).at(x, y, z)


def hat(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # The helmet, in hard angles.
    main += hull(sides([(0.34, 0.86, -0.3), (0.38, 0.84, 0.42), (0.7, 0.5, -0.44), (0.76, 0.46, 0.4), (0.74, -0.1, 0.52), (0.72, -0.16, -0.36), (0.42, 0.42, -0.74), (0.36, 0.2, 0.76), (0.4, 0.6, 0.66), (0.5, -0.62, 0.52), (0.3, -0.62, 0.7), (0.62, -0.5, -0.2)]), STEEL).bevel(0.035)
    main += hull(sides([(0.13, 0.98, -0.42), (0.1, 1.06, 0.1), (0.13, 0.7, 0.78), (0.2, 0.42, -0.84), (0.2, 0.8, -0.4), (0.2, 0.8, 0.4), (0.2, 0.5, 0.74), (0.12, 0.36, -0.9)]), DEEP).bevel(0.025)
    glow += box(0.07, 0.05, 0.62, color=HOT).turn(x=3).at(0, 1.035, -0.08)
    # The visor: a V of light in a black slot.
    main += hull(sides([(0.68, 0.36, -0.46), (0.7, 0.02, -0.4), (0.05, 0.22, -0.8), (0.05, -0.14, -0.8), (0.5, 0.0, -0.3), (0.5, 0.3, -0.3)]), BLACK)
    slot = [(0.0, -0.03), (0.0, 0.07), (0.7, 0.27), (0.76, 0.2)]
    glow += plate(slot, 0.05, color=HOT).turn(y=-29).at(0.02, 0.05, -0.82).both()
    # The jaw, with vents.
    trim += hull(sides([(0.64, -0.02, -0.46), (0.66, -0.4, -0.3), (0.3, -0.64, -0.62), (0.14, -0.66, -0.76), (0.12, -0.12, -0.9), (0.2, -0.02, -0.84), (0.16, -0.5, -0.9), (0.52, -0.56, -0.2)]), IRON).bevel(0.03)
    for i in range(3):
        y = -0.24 - 0.1 * i
        glow += box(0.2 - 0.03 * i, 0.035, 0.05, color=WARM).turn(y=-33).at(0.3, y, -0.8 + 0.02 * i).both()
    trim += hull(sides([(0.05, -0.1, -0.96), (0.07, -0.62, -0.92), (0.05, -0.36, -1.02), (0.08, -0.1, -0.86), (0.08, -0.62, -0.78)]), CHROME)
    # Fins that sweep back.
    for y, long, up, size in ((0.34, 1.5, 0.95, 1.0), (0.08, 1.15, 0.42, 0.8)):
        fin = hull([(0.72, y - 0.13 * size, -0.42), (0.72, y + 0.15 * size, -0.42), (0.84, y, -0.5), (0.74, y - 0.12 * size, 0.2), (0.74, y + 0.2 * size, 0.2), (0.88, y + 0.05, 0.1), (1.0, y + up * 0.92, long * 0.86), (1.03, y + up, long), (0.98, y + up * 0.8, long * 0.7)], CHROME if size == 1 else IRON)
        trim += fin.bevel(0.015).both()
        glow += tube([(0.89, y + 0.03, -0.34), (0.915, y + 0.09, 0.14), (1.02, y + up * 0.86, long * 0.8)], lambda t: 0.026 * (1 - 0.6 * t), 4, color=HOT).both()
    # Round ears, like wheels.
    trim += lathe([(0, -0.1), (0.2, -0.1), (0.25, -0.05), (0.25, 0.05), (0.17, 0.08), (0.14, 0.03), (0, 0.03)], 14, IRON).turn(z=-90).at(0.8, 0.06, 0.06).both()
    glow += lathe([(0, 0), (0.12, 0), (0.08, 0.05), (0, 0.06)], 10, HOT).turn(z=-90).at(0.83, 0.06, 0.06).both()
    for x, z in ((0.5, -0.6), (0.62, 0.3)):
        trim += bolt(x, 0.56, z - 0.02, 0.045).both()
    model.add("Railbreaker_Hat", "Head", "Main", main)
    model.add("Railbreaker_Hat", "Head", "Trim", trim)
    model.add("Railbreaker_Hat", "Head", "Glow", glow)


def body(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # The chest: two slabs around an engine.
    main += hull(sides([(1.06, 0.92, -0.4), (1.08, 0.2, -0.56), (0.8, -0.18, -0.6), (0.86, 1.0, -0.1), (0.36, 0.98, -0.64), (0.3, 0.7, -0.86), (0.92, 0.6, -0.74), (0.86, 0.12, -0.8), (0.3, -0.1, -0.84), (1.08, 0.9, 0.3), (1.08, 0.1, 0.5), (0.8, -0.2, 0.55), (0.8, 1.02, 0.5), (0.5, 0.9, 0.62)]), STEEL).bevel(0.035)
    for side in (1, -1):
        trim += hull([(side * x, y, z) for x, y, z in [(0.44, 0.88, -0.76), (0.94, 0.8, -0.66), (0.98, 0.54, -0.76), (0.62, 0.56, -0.86), (0.44, 0.7, -0.88), (0.5, 0.84, -0.6), (0.94, 0.7, -0.56)]], IRON).bevel(0.02)
        glow += box(0.36, 0.045, 0.05, color=HOT).turn(z=side * 4, y=side * -9).at(side * 0.76, 0.46, -0.785)
        for i in range(3):
            trim += box(0.3 - 0.05 * i, 0.045, 0.08, color=BLACK).turn(y=side * -9).at(side * (0.74 - 0.02 * i), 0.3 - 0.1 * i, -0.79)
        trim += bolt(side * 0.93, 0.12, -0.73) + bolt(side * 0.42, 0.93, -0.72)
    # The turbine's housing. Its blades are a mesh of their own.
    trim += lathe([(0.3, -0.1), (0.42, -0.1), (0.47, -0.03), (0.47, 0.1), (0.42, 0.16), (0.36, 0.16), (0.32, 0.04), (0.3, 0.02)], 20, CHROME).turn(x=-90).at(0, 0.34, -0.8)
    main += lathe([(0, 0), (0.33, 0), (0.33, 0.02), (0, 0.02)], 16, BLACK).turn(x=-90).at(0, 0.34, -0.84)
    glow += tube([(0.395 * math.cos(a), 0.34 + 0.395 * math.sin(a), -0.965) for a in [2 * math.pi * i / 20 for i in range(20)]], 0.022, 4, closed=True, color=HOT)
    for i in range(6):
        a = rad(30 + 60 * i)
        trim += box(0.12, 0.1, 0.18, color=IRON).bevel(0.02).turn(z=30 + 60 * i).at(0.5 * math.cos(a), 0.34 + 0.5 * math.sin(a), -0.84)
    # A jointed waist.
    for k in range(3):
        y = -0.3 - 0.23 * k
        main += loft([ring(0.99 + 0.02 * k, 0.55, y + 0.1, 24, 7), ring(1.05 + 0.02 * k, 0.62, y + 0.04, 24, 6), ring(1.05 + 0.02 * k, 0.62, y - 0.08, 24, 6), ring(0.99, 0.55, y - 0.13, 24, 7)], color=mix(DEEP, STEEL, 0.25 * k))
        trim += hull(sides([(0.26, y + 0.08, -0.62), (0.3, y - 0.1, -0.62), (0.16, y + 0.06, -0.74), (0.2, y - 0.09, -0.74)]), IRON)
    trim += tube(ring(1.1, 0.66, -0.94, 28, 6), (0.05, 0.085), 4, up=(0, 1, 0), closed=True, square=True, color=IRON)
    trim += hull(sides([(0.3, -0.8, -0.7), (0.24, -1.1, -0.7), (0.1, -1.3, -0.66), (0.2, -0.84, -0.84), (0.15, -1.08, -0.84)]), CHROME).bevel(0.025)
    glow += plate([(-0.09, 0.08), (0.09, 0.08), (0, -0.13)], 0.04, color=HOT).at(0, -0.94, -0.86)
    # The boiler on its back, and four pipes.
    main += hull(sides([(0.66, 0.86, 0.5), (0.7, -0.2, 0.5), (0.54, 0.78, 0.92), (0.56, -0.1, 0.92), (0.3, 0.98, 0.7), (0.34, -0.34, 0.74)]), DEEP).bevel(0.04)
    for i in range(4):
        trim += box(0.78, 0.055, 0.1, color=IRON).at(0, 0.62 - 0.17 * i, 0.93)
        glow += box(0.62, 0.035, 0.05, color=WARM).at(0, 0.535 - 0.17 * i, 0.94)
    for x, tilt, tall in ((0.44, 14, 1.0), (0.78, 30, 0.76)):
        pipe = lathe([(0.12, -0.3), (0.14, -0.3), (0.14, tall - 0.24), (0.19, tall - 0.2), (0.2, tall), (0.15, tall), (0.13, tall - 0.16), (0, tall - 0.16)], 10, CHROME)
        place = lambda geo: geo.turn(z=-tilt).turn(x=16).at(x, 0.72, 0.72).both()
        trim += place(pipe.shade(lambda px, py, pz: 0.55 + 0.45 * smooth(1 - py)))
        glow += place(lathe([(0, 0), (0.13, 0), (0, 0.03)], 8, HOT).at(0, tall - 0.12, 0))
    model.add("Railbreaker_Body", "Torso", "Main", main)
    model.add("Railbreaker_Body", "Torso", "Trim", trim)
    model.add("Railbreaker_Body", "Torso", "Glow", glow)

    # The blades: spun by the game around their middle.
    blades = Geo()
    for i in range(8):
        blades += plate([(0.05, -0.035), (0.29, -0.075), (0.31, 0.05), (0.06, 0.035)], 0.025, color=CHROME).turn(x=32).turn(z=45 * i)
    blades += lathe([(0, 0.1), (0.05, 0.07), (0.085, 0), (0.085, -0.03), (0, -0.03)], 10, RUST).turn(x=-90)
    model.add("Railbreaker_Body", "Torso", "Turbine", blades.at(0, 0.34, -0.9))

    # Shoulders like the front of a train.
    main, trim, glow = Geo(), Geo(), Geo()
    main += loft([ring(0.42, 0.42, 1.1, 20, 4), ring(0.56, 0.56, 0.98, 20, 7), ring(0.565, 0.565, 0.0, 20, 8)], color=BLACK).shade(lambda x, y, z: 1 + 0.8 * (math.sin(y * 34) > 0))
    main += hull([(-0.36, 1.3, -0.52), (-0.36, 1.3, 0.52), (-0.42, 1.0, -0.66), (-0.42, 1.0, 0.66), (0.6, 1.42, -0.5), (0.6, 1.42, 0.5), (0.98, 1.02, -0.56), (0.98, 1.02, 0.56), (0.86, 0.44, -0.62), (0.86, 0.44, 0.62), (0.4, 0.56, -0.74), (0.4, 0.56, 0.74)], STEEL).bevel(0.045)
    trim += hull([(0.62, 1.5, -0.3), (0.62, 1.5, 0.3), (1.08, 1.06, -0.32), (1.08, 1.06, 0.32), (0.98, 0.34, -0.28), (0.98, 0.34, 0.28), (0.5, 1.4, -0.36), (0.5, 1.4, 0.36), (0.84, 0.4, -0.36), (0.84, 0.4, 0.36)], IRON).bevel(0.035)
    for z in (-0.42, 0.42):
        glow += tube([(0.65, 1.4, z), (0.99, 1.02, z * 1.08), (0.9, 0.52, z * 1.14)], 0.024, 4, color=HOT)
    for y in (1.18, 0.92, 0.66):
        trim += lathe([(0, 0.03), (0.045, 0.03), (0.055, 0), (0, 0)], 6, CHROME).turn(z=-90).at(1.05 - 0.02 * (1.1 - y), y, 0)
    trim += spike((0.8, 1.34, 0), (1.25, 1.86, 0), 0.13, 5, RUST)
    for z in (-0.6, 0.6):
        trim += box(0.34, 0.07, 0.06, color=RUST).turn(z=-32).at(0.42, 1.1, z * 1.06)
    model.add_both("Railbreaker_Body", "Arm", "Main", main)
    model.add_both("Railbreaker_Body", "Arm", "Trim", trim)
    model.add_both("Railbreaker_Body", "Arm", "Glow", glow)


def gloves(model):
    main, trim, glow = Geo(), Geo(), Geo()
    # Gauntlets twice the size of the hands.
    q = lambda w, d, y: [(sx * w, y, sz * d) for sx in (1, -1) for sz in (1, -1)] + [(sx * w * 0.72, y, sz * d * 1.16) for sx in (1, -1) for sz in (1, -1)]
    main += hull(q(0.6, 0.56, 0.24) + q(0.76, 0.66, -0.04) + q(0.74, 0.64, -0.42) + q(0.62, 0.56, -0.56), STEEL).bevel(0.04)
    main += hull(q(0.58, 0.54, -0.5) + q(0.72, 0.62, -0.66) + q(0.74, 0.64, -1.0) + q(0.6, 0.52, -1.14), DEEP).bevel(0.04)
    trim += tube(ring(0.72, 0.68, 0.16, 24, 5), (0.05, 0.06), 4, up=(0, 1, 0), closed=True, square=True, color=IRON)
    # Knuckles that could stop a train.
    for i in range(4):
        x = -0.51 + 0.34 * i
        trim += hull([(x + sx * 0.145, y, z) for sx in (1, -1) for y, z in ((-0.68, -0.68), (-1.12, -0.62), (-0.74, -0.88), (-1.04, -0.9), (-1.2, -0.72))], CHROME).bevel(0.025)
        glow += box(0.16, 0.05, 0.05, color=HOT).at(x, -0.63, -0.755)
    trim += hull([(-0.4, 0.14, -0.7), (0.4, 0.14, -0.7), (-0.48, -0.42, -0.72), (0.48, -0.42, -0.72), (-0.26, 0.06, -0.86), (0.26, 0.06, -0.86), (-0.32, -0.38, -0.88), (0.32, -0.38, -0.88)], IRON).bevel(0.03)
    glow += plate([(-0.2, 0.12), (0.0, 0.02), (0.2, 0.12), (0.2, 0.02), (0.0, -0.1), (-0.2, 0.02)], 0.05, color=HOT).at(0, -0.12, -0.885)
    glow += plate([(-0.2, 0.12), (0.0, 0.02), (0.2, 0.12), (0.2, 0.02), (0.0, -0.1), (-0.2, 0.02)], 0.05, color=WARM).at(0, -0.3, -0.89)
    # Cylinders for the pistons, on the outside and the inside.
    for z in (-0.28, 0.28):
        trim += lathe([(0, 0.36), (0.1, 0.36), (0.13, 0.3), (0.13, -0.12), (0.1, -0.14), (0, -0.14)], 10, IRON).at(0.86, 0.0, z)
        glow += lathe([(0.135, 0.12), (0.142, 0.12), (0.142, 0.18), (0.135, 0.18), (0.135, 0.12)], 10, HOT).at(0.86, 0.0, z)
        trim += box(0.24, 0.16, 0.24, color=CHROME).bevel(0.03).at(0.84, -0.86, z)
    model.add_both("Railbreaker_Gloves", "Arm", "Main", main)
    model.add_both("Railbreaker_Gloves", "Arm", "Trim", trim)
    model.add_both("Railbreaker_Gloves", "Arm", "Glow", glow)
    rods = join([lathe([(0, 0.2), (0.055, 0.2), (0.055, -0.36), (0.085, -0.37), (0.085, -0.43), (0, -0.43)], 8, CHROME).at(0.86, -0.4, z) for z in (-0.28, 0.28)])
    model.add_both("Railbreaker_Gloves", "Arm", "Piston", rods)


def legs(model):
    main, trim, glow = Geo(), Geo(), Geo()
    main += loft([ring(0.54, 0.54, 0.99, 20, 8), ring(0.555, 0.555, 0.1, 20, 8)], color=BLACK).shade(lambda x, y, z: 1 + 0.8 * (math.sin(y * 34) > 0))
    main += hull([(0.2, 0.96, -0.6), (0.6, 0.98, -0.56), (0.72, 0.96, 0.4), (0.76, 0.36, 0.44), (0.7, 0.24, -0.6), (0.16, 0.3, -0.66), (0.24, 0.82, -0.74), (0.62, 0.84, -0.7), (0.6, 0.36, -0.76), (0.24, 0.4, -0.78), (0.56, 0.9, 0.5), (0.56, 0.4, 0.52)], STEEL).bevel(0.035)
    glow += box(0.05, 0.4, 0.05, color=HOT).turn(z=3).at(0.62, 0.62, -0.745)
    # The greave.
    q = lambda w, f, b, y: [(sx * w, y, z) for sx in (1, -1) for z in (b, -f * 0.82)] + [(sx * w * 0.6, y, -f) for sx in (1, -1)]
    main += hull(q(0.58, 0.62, 0.56, 0.12) + q(0.7, 0.82, 0.64, -0.12) + q(0.68, 0.78, 0.62, -0.5) + q(0.58, 0.64, 0.56, -0.74), STEEL).bevel(0.04)
    trim += hull([(-0.28, 0.1, -0.74), (0.28, 0.1, -0.74), (-0.24, -0.66, -0.7), (0.24, -0.66, -0.7), (-0.12, 0.0, -0.95), (0.12, 0.0, -0.95), (-0.1, -0.6, -0.84), (0.1, -0.6, -0.84)], IRON).bevel(0.03)
    glow += box(0.07, 0.44, 0.05, color=HOT).turn(x=-9).at(0, -0.3, -0.905)
    # The knee.
    trim += hull([(-0.32, 0.4, -0.62), (0.32, 0.4, -0.62), (-0.36, 0.08, -0.62), (0.36, 0.08, -0.62), (0, 0.6, -0.8), (-0.18, 0.3, -0.94), (0.18, 0.3, -0.94), (0, 0.0, -0.9)], CHROME).bevel(0.03)
    # The foot, with a cowcatcher for a toe.
    main += hull(q(0.6, 0.72, 0.6, -0.7) + q(0.66, 0.98, 0.64, -0.88) + q(0.66, 1.0, 0.64, -1.02), DEEP).bevel(0.035)
    for i in range(4):
        x = -0.36 + 0.24 * i
        trim += hull([(x + s * 0.085, y, z) for s in (1, -1) for y, z in ((-0.76, -0.72), (-1.01, -0.8), (-1.01, -1.14 + 0.1 * abs(i - 1.5)), (-0.94, -1.1 + 0.1 * abs(i - 1.5)))], IRON).bevel(0.015)
    # Boosters behind the calf and on the heel.
    for x, y, size in ((0.26, -0.24, 1.0), (-0.26, -0.24, 1.0)):
        nozzle = lathe([(0, 0.4), (0.1, 0.38), (0.15, 0.2), (0.12, 0.0), (0.2, -0.24), (0.16, -0.24), (0.09, -0.04), (0, -0.04)], 10, IRON).scale(size)
        trim += nozzle.turn(x=-26).at(x, y, 0.78)
        glow += lathe([(0, -0.06), (0.1, -0.08), (0.15, -0.2), (0, -0.16)], 8, HOT).scale(size).turn(x=-26).at(x, y, 0.78)
    fin = hull([(0.66, 0.0, 0.2), (0.66, -0.5, 0.3), (0.78, -0.1, 0.3), (0.76, -0.5, 0.4), (0.98, 0.28, 0.86), (0.94, 0.0, 0.78)], CHROME).bevel(0.015)
    trim += fin
    glow += tube([(0.8, -0.2, 0.36), (0.97, 0.12, 0.8)], 0.022, 4, color=HOT)
    model.add_both("Railbreaker_Legs", "Leg", "Main", main)
    model.add_both("Railbreaker_Legs", "Leg", "Trim", trim)
    model.add_both("Railbreaker_Legs", "Leg", "Glow", glow)


def make(model):
    hat(model)
    body(model)
    gloves(model)
    legs(model)
