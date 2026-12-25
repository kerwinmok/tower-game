"""What a Legendary item adds, in any set: a halo, a ring of blades, shards and heel wings."""

import math

from kit import Geo, gem, plate, rad, spline, tube

GLOW = (1.0, 0.72, 0.25)
HOT, WARM = (1, 1, 1), (0.7, 0.6, 0.5)


def make(model):
    # Behind the head: a thin ring, a broken one around it, and rays.
    halo = tube([(0.86 * math.cos(a), 0.86 * math.sin(a), 0) for a in [2 * math.pi * i / 36 for i in range(36)]], 0.028, 4, closed=True, color=HOT)
    for start in (20, 140, 260):
        halo += tube([(1.12 * math.cos(rad(start + 80 * i / 10)), 1.12 * math.sin(rad(start + 80 * i / 10)), 0) for i in range(11)], lambda t: 0.045 * math.sin(math.pi * (0.08 + 0.84 * t)), 4, color=HOT)
    for i in range(12):
        long = 0.42 if i % 3 == 0 else 0.2
        halo += plate([(-0.035, 0.92), (0, 0.88), (0.035, 0.92), (0, 0.92 + long)], 0.03, color=HOT).turn(z=30 * i)
    model.add("Extra_Hat", "Head", "Glow", halo.at(0, 0.45, 0.95))

    # On the back: eight blades in a fan.
    fan = Geo()
    for i in range(8):
        angle = -112 + 32 * i
        size = 1.0 if i in (0, 7) else 1.25 if i in (1, 6) else 1.1
        fan += plate([(-0.06, 0.62), (0.07, 0.7), (0.1, 1.2 * size), (0.0, 1.62 * size), (-0.03, 1.15 * size)], 0.04, color=HOT).turn(z=-angle)
    fan += tube([(0.5 * math.sin(rad(-130 + 260 * i / 20)), 0.5 * math.cos(rad(-130 + 260 * i / 20)), 0) for i in range(21)], lambda t: 0.04 * math.sin(math.pi * (0.06 + 0.88 * t)), 4, color=HOT)
    model.add("Extra_Body", "Torso", "Glow", fan.scale(0.86).at(0, 0.45, 1.25))

    # One shard. The game sends four of them around each hand.
    model.add("Extra_Gloves", None, "Shard", gem(0.09, 0.46, 4, HOT).shade(lambda x, y, z: 0.75 + 0.5 * abs(y)))

    # Wings on the heels.
    wing = Geo()
    for i, (long, up) in enumerate(((1.15, 62), (0.95, 38), (0.7, 14))):
        feather = [(0.0, -0.06), (long * 0.5, -0.1), (long, 0.0), (long * 0.55, 0.09), (0.0, 0.05)]
        wing += plate(feather, 0.035, color=HOT).turn(z=up).at(0.0, -0.06 * i, 0)
    model.add_both("Extra_Legs", "Leg", "Glow", wing.turn(y=-62).at(0.56, -0.55, 0.42))
