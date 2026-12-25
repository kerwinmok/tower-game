"""Floor 2, Crimson Vanguard: a heavy suit in deep red, with a wide visor and a power unit."""

import tactical as T
from kit import Geo, plate, smooth
from knight import cape
from plating import Set, arms, block_seams, core, drawn, drop, legs, seam
from suit import TORSO
from tactical_drafts import Look, vanguard_helm

GLOW = (0.98, 0.57, 0.24)


def glass(x, y, z):
    """Dark in the middle and bright along the rim, with a reflection across the top."""
    rim = max(abs(x) / 0.62, 0) ** 3
    shine = smooth((y - 0.2) / 0.16) * smooth((0.42 - y) / 0.05)
    low = smooth((-0.12 - y) / 0.16)
    k = min(0.46 + 0.35 * rim + 0.5 * shine + 0.3 * low, 1)
    return (k, k, k)


def make(model):
    s = Set("Lantern")
    with drawn(0.5):
        c = Look((0.37, 0.07, 0.066), (0.19, 0.19, 0.215), (0.58, 0.5, 0.39), suit=(0.1, 0.098, 0.108), seed=41, dirt=0.16)
        main, shell, _ = vanguard_helm(c)
        fin = [(-0.98, 0.5), (-1.02, 0.78), (-0.66, 1.24), (0.0, 1.46), (0.7, 1.34), (1.12, 0.92), (0.98, 0.3), (0.72, 0.5), (0.3, 0.8), (-0.3, 0.84), (-0.72, 0.62)]
        crest = plate([(-z, y) for z, y in fin][::-1], 0.1, 0.94).bevel(0.02).turn(y=90).paint(c.metal)
        crest += plate([(-z * 0.94, y * 0.94 + 0.02) for z, y in fin][::-1], 0.17, 0.9).bevel(0.02).turn(y=90).paint(c.second)
        s.put("Hat", "Head", main, shell, Crest=crest)

        frame, light = core(TORSO(0, 0.52, 0.33), (0, 0.06, -1), 0.25, c.metal)
        belt, plates = T.hips(c.shell, c.second, c.metal, pouches=(-58, 58))
        packs = Geo()
        for k in (1, 3):
            packs += T.box(0.36, 0.04, 0.06).at(0, 0.52 - 0.105 * k, 1.17).paint((1, 1, 1))
        lines = Geo()
        for sign in (1, -1):  # down both sides of the breastplate
            lines += seam(TORSO, T.front(TORSO, [(sign * 0.47, 0.76), (sign * 0.43, 0.32), (sign * 0.26, 0.05)]), 0.2, 0.018)
        s.put("Body", "Torso", T.bodysuit(c.suit), T.chest_carapace(c.shell, c.second, c.metal, core=False), frame, T.back_spine(c.shell, c.second, c.metal), T.backpack(c.shell, c.second, c.metal),
              T.collar(c.second, c.shell, 1.1, 40, 0.06, 0.1), belt, plates, Core=light, Glow=packs + lines)
        arms(s, c, "launcher")
        s.put("Body", "Arm", T.shoulder_block(c.shell, c.second, c.metal, 1.02), Glow=block_seams(1.02))
        legs(s, c, "mags", 0.03, True, size=1.1)

    with drawn(1.3):
        s.put("Hat", "Head", Glow=vanguard_helm(c)[2].paint(glass))

    with drawn(0.4):  # a banner from the back of the belt
        mark = cape((0.33, 0.065, 0.06), (0.13, 0.035, 0.035), top=-0.72, length=1.75, wide=(0.98, 1.2), folds=2, tear=0.05, seed=5, back=0.76, swing=0.3, clear_by=0.06, border=(0.5, 0.43, 0.33))
        s.hang(mark, [("A", drop(0, -0.72, 1.75, 0.82, 0.18, 4), lambda x, y, z: 1)])
    s.finish(model)
