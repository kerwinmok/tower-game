"""
What the three finished sets share. Their parts come from tactical.py, made with
about half the detail and with clean cut edges, and everything that lights up is kept
in meshes of its own: Glow takes the first colour of the wearer's element, Core the
second. Those are painted in greys, which only dim that colour.

A Cape is worn from Rare and a Crest only on Legendary.
"""

from collections import defaultdict
from contextlib import contextmanager

import numpy as np

import tactical as T
from kit import Geo, hull, lathe, smooth
from knight import VOID, detail, face_along, lerp, worn
from suit import ARM, DOME, LEG, OVER, TORSO

LIT = (1, 1, 1)
RUBBER = worn((0.085, 0.087, 0.1), 0.2)

# The most triangles in each mesh.
LIMIT = {("Hat", "Main"): 3600, ("Body", "Main"): 4200, ("Gloves", "Main"): 2500, ("Legs", "Main"): 2300, "Cape": 1100}


@contextmanager
def drawn(k, clean=0.6):
    """Everything made inside this has k times the detail."""
    before = detail.k, T.finish.clean
    detail.k, T.finish.clean = k, clean
    yield
    detail.k, T.finish.clean = before


class Set:
    """Collects the parts. Arms and legs are made for the right side and mirrored."""

    def __init__(self, name):
        self.name, self.parts, self.bones = name, defaultdict(Geo), {}

    def put(self, slot, limb, *main, side=None, Glow=None, Core=None, Crest=None):
        kinds = {"Glow": Glow, "Core": Core, "Crest": Crest}
        for geo in main:
            kinds["Main"] = kinds.get("Main", Geo()) + geo
        for each in [limb] if limb in ("Head", "Torso") else ["Right " + limb, "Left " + limb]:
            if side and not each.startswith(side):
                continue
            for kind, geo in kinds.items():
                if geo and geo.p:
                    self.parts[slot, each, kind] += geo.mirror() if each.startswith("Left") else geo

    def hang(self, geo, chains):
        """Cloth on the back, with chains of bones to swing it by."""
        self.parts["Body", "Torso", "Cape"] += geo
        self.bones["Body", "Torso", "Cape"] = chains

    def finish(self, model):
        for (slot, limb, kind), geo in self.parts.items():
            limit = LIMIT.get((slot, kind), LIMIT.get(kind, 1500))
            if slot == "Body" and limb != "Torso":
                limit = 1700
            model.add("%s_%s" % (self.name, slot), limb, kind, geo, bones=self.bones.get((slot, limb, kind)), soft=80 if kind == "Cape" else 32, limit=limit)


# Light -----------------------------------------------------------------------------

def seam(form, spots, lift, r=0.015):
    """A line of light on a panel. The brightest part is its ridge."""
    return T.groove(form, spots, lift, r, LIT)


def gauntlet_seams(flare=0.06, lift=0.02, thick=0.12):
    """Down both sides of the outer forearm plate, and across the back of the hand."""
    top = lift + 0.02 + thick + 0.012
    grow = lambda y: flare * smooth((y + 0.5) / 0.55)
    out = Geo()
    for sign in (1, -1):
        out += seam(ARM, [(90 + sign * 30, y) for y in (-0.04,)] + [(90 + sign * 34, -0.3)] + [(90 + sign * 28, -0.54)], top + 0.03, 0.016)
    out += seam(ARM, [(64, -0.6), (116, -0.6)], top - 0.05 + grow(-0.6), 0.014)
    return out


def shin_seams(lift=0.02, thick=0.12):
    return seam(LEG, [(66, -0.28), (106, -0.28), (98, -0.6)], lift + thick * 0.8 + 0.012, 0.014)


def blade_seams(size=1.0):
    """On the top plate of T.shoulder_blades."""
    out = seam(DOME, [(46, 0.8), (62, 0.73), (90, 0.67), (118, 0.73), (134, 0.8)], 0.192, 0.018)
    return T.over(out.scale(size) if size != 1 else out)


def block_seams(size=1.0):
    """In the slot on the outer face of T.shoulder_block, and along its lower edge in front and behind."""
    out = T.box(0.05, 0.036, 0.5).at(0.992, 0.71, 0).paint(LIT)
    for z in (-1, 1):
        out += T.tube([(-0.2, 0.93, 0.742 * z), (0.17, 0.83, 0.785 * z), (0.5, 0.53, 0.775 * z)], 0.017, 4).paint(LIT)
    return out.scale(size).at(OVER * 0.4, 0, 0)


def core(point, normal, size, metal, sides=6):
    """A power core: (its frame, the light in it)."""
    frame = lathe([(size, -0.08), (size, 0.05), (size * 0.82, 0.09), (size * 0.62, 0.09), (size * 0.56, 0.03), (0, 0.03)], sides).turn(y=30)
    light = lathe([(size * 0.56, 0.035), (size * 0.4, 0.075), (0, 0.085)], sides).turn(y=30)
    n = np.array(normal, float) / np.linalg.norm(normal)
    return face_along(frame, n).at(*point).paint(metal), face_along(light, n).at(*point).paint(LIT)


# Limbs -----------------------------------------------------------------------------

def arms(s, c, gear, flare=0.06):
    s.put("Body", "Arm", T.sleeve(c.suit), T.bicep(c.shell, c.second))
    hand, plates = T.fist(c.shell, RUBBER, c.metal)
    s.put("Gloves", "Arm", hand, plates, T.forearm(c.shell, c.second, c.metal, gear=gear, flare=flare), T.elbow(c.shell, c.metal), Glow=gauntlet_seams(flare))


def legs(s, c, gear, heavy=0.0, vents=False, **knee):
    foot, plates = T.boot(c.shell, c.second, RUBBER, c.metal, heavy=heavy)
    s.put("Legs", "Leg", T.leggings(c.suit), foot, plates, T.thigh(c.shell, c.second, c.metal, gear=gear), T.knee(c.shell, c.second, c.metal, **knee), T.shin(c.shell, c.second, c.metal, vents_=vents), Glow=shin_seams())


def drop(x, top, length, back, swing, n=5):
    """The path of a chain of bones down a cape."""
    return [(x, top - length * i / n, back + swing * smooth(i / n * 1.3)) for i in range(n + 1)]


def blade(tip, root, width, thick, color, bend=0.0):
    """A flat, pointed piece of metal from root to tip."""
    root, tip = np.array(root, float), np.array(tip, float)
    along = (tip - root) / np.linalg.norm(tip - root)
    side = np.cross(along, (0, 0, 1.0))
    side /= max(np.linalg.norm(side), 1e-6)
    out = np.cross(side, along)
    middle = root + (tip - root) * 0.55 + side * bend
    return hull([root + side * width * 0.7, root - side * width * 0.7, middle + side * width, middle - side * width, tip,
                 root + out * thick, root - out * thick, middle + out * thick, middle - out * thick]).paint(color)
