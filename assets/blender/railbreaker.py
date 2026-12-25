"""Floor 3, Iron Warden: gunmetal and copper, a split visor and half a cloak."""

import tactical as T
from kit import Geo, hull, rad
from knight import cape
from plating import LIT, Set, arms, blade, blade_seams, block_seams, drawn, drop, legs
from suit import TORSO
from tactical_drafts import HEAD, Look, warden_helm

GLOW = (0.84, 0.7, 0.53)


def heart(c):
    """A long, faceted core set into the keel of the breastplate."""
    z = TORSO(0, 0.45, 0.33)[2]
    shape = lambda w, up, low, out: [(0, 0.47 + up, z), (0, 0.47 - low, z + 0.03), (w, 0.47, z + 0.08), (-w, 0.47, z + 0.08), (0, 0.47, z - out), (0, 0.47, z + 0.2)]
    return T.block(shape(0.19, 0.3, 0.36, 0.05), c.metal, 0.02), hull(shape(0.12, 0.2, 0.25, 0.1)).paint(LIT)


def make(model):
    s = Set("Railbreaker")
    with drawn(0.5):
        c = Look((0.265, 0.295, 0.335), (0.15, 0.165, 0.19), (0.55, 0.37, 0.25), suit=(0.095, 0.1, 0.112), seed=81, dirt=0.18)
        main, shell, _ = warden_helm(c)
        crown = Geo()
        for a, long, wide in ((0, 0.78, 0.1), (28, 0.6, 0.085), (54, 0.5, 0.075), (80, 0.42, 0.07)):
            for sign in ((1, -1) if a else (1,)):
                root, n = HEAD(sign * a, 0.46, 0.12), HEAD.out(sign * a, 0.46)
                crown += blade(root + (n[0] * 0.16, long, n[2] * 0.16 + 0.2), root - (0, 0.1, 0), wide, 0.035, c.metal)
        s.put("Hat", "Head", main, shell, Crest=crown)

        frame, light = heart(c)
        belt, plates = T.hips(c.shell, c.second, c.metal, long=0.7, pouches=(-56, 56))
        s.put("Body", "Torso", T.bodysuit(c.suit), T.chest_chevrons(c.shell, c.second, c.metal, 3), frame, T.back_spine(c.shell, c.second, c.metal), T.collar(c.shell, c.second, 1.26, 30, 0.07, 0.11, 0.08), belt, plates, Core=light)
        arms(s, c, "blade")
        s.put("Body", "Arm", T.shoulder_block(c.shell, c.second, c.metal, 1.08), side="Right", Glow=block_seams(1.08))
        s.put("Body", "Arm", T.shoulder_blades(c.shell, c.second, c.metal, 4, 1.04), side="Left", Glow=blade_seams(1.04))
        legs(s, c, "holster", 0.0, True, point=0.12)

    with drawn(0.8):
        s.put("Hat", "Head", Glow=warden_helm(c)[2].paint(LIT))

    with drawn(0.42):
        cloak = cape((0.13, 0.16, 0.185), (0.075, 0.085, 0.1), length=3.1, wide=(1.3, 1.8), folds=4, tear=0.24, seed=8, back=0.74).at(-0.42, 0, 0)
        s.hang(cloak, [("A", drop(-0.42, 0.98, 3.1, 0.84, 0.36), lambda x, y, z: 1)])
    s.finish(model)
