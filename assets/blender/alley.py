"""Floor 1, Ghost: a hooded infiltrator with three lenses and a sword on the back."""

import numpy as np

import tactical as T
from kit import Geo, box, plate, tube
from knight import cape, lerp, worn
from plating import LIT, Set, arms, blade, blade_seams, core, drawn, drop, legs
from suit import ARM, TORSO
from tactical_drafts import Look, ghost_mask, hood

GLOW = (0.49, 0.83, 0.99)

CLOTH, LINING = (0.2, 0.205, 0.235), (0.1, 0.1, 0.12)
WOVEN = worn(CLOTH, 0.25, 0, 4)


def harness(c):
    """Straps that cross on the chest, with a core where they meet."""
    out = Geo()
    for a, b in (((-0.62, 0.98), (0.5, -0.5)), ((0.62, 0.98), (-0.5, -0.5))):
        path = [TORSO(*T.front(TORSO, [(lerp(a[0], b[0], t / 7), lerp(a[1], b[1], t / 7))])[0], 0.27) for t in range(8)]
        out += tube(path, (0.085, 0.022), 4, up=(0, 0, 1), square=True).paint(worn((0.15, 0.14, 0.135), 0.2))
        out += T.block([tuple(path[2] + np.array((dx, dy, dz))) for dx in (-0.1, 0.1) for dy in (-0.08, 0.08) for dz in (0.03, -0.05)], c.metal, 0.02)
    return out


def sword(c):
    out = plate([(-0.07, 0.9), (0.07, 0.9), (0.075, -1.0), (-0.075, -1.14)], 0.12, 0.7).bevel(0.012).paint(c.second)
    out += box(0.34, 0.07, 0.2).bevel(0.02).at(0, 0.94, 0).paint(c.metal)
    out += tube([(0, 0.98 + 0.08 * i, 0) for i in range(9)], lambda t: 0.066 + 0.012 * (round(t * 8) % 2), 6).paint(worn((0.13, 0.13, 0.15), 0.2))
    out += box(0.17, 0.1, 0.17).bevel(0.02).at(0, 1.66, 0).paint(c.metal)
    return out.turn(z=38).at(0, 0.12, 0.92)


def make(model):
    s = Set("Alley")
    with drawn(0.5):
        c = Look((0.33, 0.345, 0.38), (0.165, 0.17, 0.195), (0.6, 0.61, 0.65), suit=(0.095, 0.097, 0.11), seed=11, dirt=0.16)
        main, shell, _ = ghost_mask(c)
        fan = Geo()  # blades behind the hood
        for turn, long in ((-64, 0.95), (-34, 1.3), (0, 1.6), (34, 1.3), (64, 0.95)):
            fan += blade((0, long, 0.12), (0, 0.42, 0), 0.085, 0.03, c.metal).turn(z=turn).at(0, 0.28, 1.0)
        fan += T.block([(0.3 * x, 0.28 + 0.3 * y, z) for x, y in ((1, 0), (0.5, 0.9), (-0.5, 0.9), (-1, 0), (-0.5, -0.9), (0.5, -0.9)) for z in (0.9, 1.07)], c.second, 0.03)
        s.put("Hat", "Head", main, shell, hood(WOVEN, LINING), Crest=fan)

        frame, light = core((0, 0.24, -0.88), (0, 0, -1), 0.21, c.metal)
        belt, plates = T.hips(c.shell, c.second, c.metal, tassets=False, pouches=(-70, -46, -24, 62))
        s.put("Body", "Torso", T.bodysuit(c.suit), harness(c), frame, T.chest_segments(c.shell, c.second, abs_=2, thick=0.1), T.back_spine(c.shell, c.second, c.metal), belt, plates, sword(c), Core=light)
        arms(s, c, "blade")
        s.put("Body", "Arm", T.shoulder_blades(c.shell, c.second, c.metal, 4), side="Right", Glow=blade_seams())
        s.put("Body", "Arm", T.glove_suit(ARM, (1.02, 0.55), WOVEN, 5, lift=0.03), T.shoulder_blades(c.second, c.shell, c.metal, 1), side="Left", Glow=blade_seams())
        legs(s, c, "holster")

    with drawn(0.95):
        s.put("Hat", "Head", Glow=ghost_mask(c)[2].paint(LIT))

    with drawn(0.4):  # the tails of a coat
        tails, chains = Geo(), []
        for name, sign in (("R", 1), ("L", -1)):
            tails += cape(CLOTH, LINING, top=-0.7, length=2.0, wide=(0.92, 1.12), folds=2, tear=0.28, seed=3 + sign, back=0.74, swing=0.3, clear_by=0.05).at(sign * 0.52, 0, 0)
            chains.append((name, drop(sign * 0.52, -0.7, 2.0, 0.78, 0.18, 4), lambda x, y, z, sign=sign: 1 if x * sign > 0 else 0))
        s.hang(tails, chains)
    s.finish(model)
