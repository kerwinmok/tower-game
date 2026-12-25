"""The katana and its sheath. The blade points along -z, with the grip at the middle."""

import math

from kit import Geo, box, lathe, loft, mix, plate, rad, ring, rope, smooth, tube

GLOW = (0.35, 0.86, 1.0)
ALONE = True
STEEL, DARK, BLACK, GOLD, SILK = (0.84, 0.88, 0.93), (0.4, 0.45, 0.52), (0.05, 0.045, 0.06), (0.86, 0.66, 0.3), (0.16, 0.12, 0.2)
HOT = (1, 1, 1)
START, LONG = -0.72, 4.35


def spine(t):
    """The curve of the blade: how high it is, t of the way to the tip."""
    return 0.34 * t * t


def blade_ring(t, low, high, w):
    """A cut through the blade: a sharp edge below and a thicker back."""
    y, z = spine(t), START - LONG * t
    return [(0, y + low, z), (w, y + low + (high - low) * 0.55, z), (w * 0.72, y + high, z), (-w * 0.72, y + high, z), (-w, y + low + (high - low) * 0.55, z)]


def make(model):
    n = 16
    shape = []
    for i in range(n + 1):
        t = i / n
        point = smooth((t - 0.9) / 0.1)
        shape.append(blade_ring(t, -0.17 + 0.03 * t + 0.27 * point ** 1.5, 0.13 - 0.02 * t - 0.02 * point, 0.05 * (1 - 0.35 * t) * (1 - 0.85 * point)))
    blade = loft(shape, color=STEEL)
    model.add("Katana", None, "Blade", blade.shade(lambda x, y, z: 0.6 + 0.4 * smooth((0.1 - (y - spine((START - z) / LONG))) / 0.2)))

    # The edge, with the wave a real one gets when it is hardened.
    edge = []
    for i in range(41):
        t = i / 40 * 0.985
        point = smooth((t - 0.9) / 0.1)
        low = -0.17 + 0.03 * t + 0.27 * point ** 1.5
        wave = (0.07 + 0.022 * math.sin(t * 58) + 0.012 * math.sin(t * 131)) * (1 - 0.8 * point)
        y, z = spine(t), START - LONG * t
        w = 0.05 * (1 - 0.35 * t) * (1 - 0.85 * point)
        thick = w * min(wave / 0.16, 1) + 0.006
        edge.append([(0, y + low - 0.012, z), (thick, y + low + wave, z), (-thick, y + low + wave, z)])
    model.add("Katana", None, "Edge", loft(edge, color=HOT))

    # The guard: a flower with four petals, a collar and a dark rim.
    outline = []
    for i in range(24):
        a = 2 * math.pi * i / 24
        r = 0.31 + 0.035 * math.cos(4 * a)
        outline.append((r * math.cos(a), r * 1.12 * math.sin(a)))
    guard = plate(outline, 0.07, color=GOLD).bevel(0.018).at(0, 0, -0.66)
    guard += box(0.13, 0.32, 0.16, color=GOLD).bevel(0.02).at(0, 0, -0.76)
    for i in range(4):
        a = rad(45 + 90 * i)
        guard += lathe([(0, 0.05), (0.04, 0.045), (0.055, 0), (0.04, -0.045), (0, -0.05)], 8, BLACK).turn(x=90).at(0.2 * math.cos(a), 0.22 * math.sin(a), -0.66)
    guard += loft([ring(0.12, 0.155, 0, 12, 2.6), ring(0.135, 0.17, 0.06, 12, 2.6), ring(0.12, 0.155, 0.12, 12, 2.6)], color=GOLD).turn(x=90).at(0, 0, 0.78)
    guard += loft([ring(0.115, 0.15, 0, 12, 2.6), ring(0.115, 0.15, 0.08, 12, 2.6)], color=GOLD).turn(x=90).at(0, 0, -0.62)
    model.add("Katana", None, "Guard", guard)

    # The handle, wrapped so diamonds show between the cords.
    handle = loft([ring(0.105, 0.14, y, 12, 2.6) for y in (-0.56, -0.2, 0.2, 0.8)], color=(0.62, 0.56, 0.6)).turn(x=90).map(lambda x, y, z: (x, y, z))
    for turn in (1, -1):
        for start in (0, math.pi):
            path = []
            for i in range(43):
                t = i / 42
                a = start + turn * t * math.pi * 7
                path.append((0.118 * math.cos(a), 0.155 * math.sin(a), -0.56 + 1.34 * t))
            handle += tube(path, (0.02, 0.045), 4, up=(0, 0, 1), square=True, color=SILK)
    model.add("Katana", None, "Handle", handle)

    # The sheath follows the same curve.
    rings = []
    for i in range(13):
        t = i / 12
        end = 1 - 0.35 * smooth((t - 0.94) / 0.06)
        rings.append([(0.105 * end * math.cos(2 * math.pi * k / 12), spine(t) - 0.01 + 0.215 * end * math.sin(2 * math.pi * k / 12), START - (LONG + 0.12) * t) for k in range(12)])
    sheath = loft(rings, color=BLACK).shade(lambda x, y, z: 1 + 0.9 * max(y - spine((START - z) / LONG), 0) * 4)
    for t in (0.0, 0.16, 0.24, 0.97):
        middle = START - LONG * t
        sheath += tube([(0.118 * math.cos(2 * math.pi * k / 14), spine(t) - 0.01 + 0.232 * math.sin(2 * math.pi * k / 14), middle) for k in range(14)], 0.028, 5, up=(0, 0, 1), closed=True, color=GOLD)
    cord = [(0.12, 0.1, START - LONG * 0.2), (0.2, -0.16, START - LONG * 0.21), (0.17, -0.5, START - LONG * 0.18), (0.15, -0.92, START - LONG * 0.2)]
    sheath += tube(cord, 0.028, 5, color=(0.7, 0.16, 0.2))
    sheath += lathe([(0, 0.05), (0.05, 0.02), (0.07, -0.2), (0, -0.2)], 7, (0.7, 0.16, 0.2)).at(*cord[-1])
    model.add("Katana", None, "Sheath", sheath)
