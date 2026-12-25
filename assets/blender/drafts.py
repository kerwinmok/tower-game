"""Draft suits to choose from: three takes on each floor's armour."""

import math

import numpy as np

import lantern
from kit import Geo, Model, gem, join, lathe, mix, plate, rad, ring, rope, smooth, spline, tube
from knight import (VOID, Form, Plate, buckle, cape, chain, cloth, fur, grain, horn, lerp, mail, plume, rivet, strap, tabard, worn)
from suit import (DOME, HIPS, LEG, TORSO, Suit, aventail, back, belt, breast, couter, cuisse, dagger, faulds, gauntlet, gorget, greave, holes,
                  mail_sleeve, over, pauldron, peak, plackart, poleyn, pouch, round_top, sabaton, side_straps, under, vambrace, void)

ALL = {}


def draft(fn):
    ALL[fn.__name__] = fn
    return fn


def add(*pairs):
    """Adds up (main, trim) pairs."""
    return join(p[0] for p in pairs), join(p[1] for p in pairs)


def limbs(s, metal, edge, leather, pad, ringed, shoulder=None, elbow=None, arm=None, hand=None, thigh=None, knee=None, shin=None, foot=None, legs=None):
    """The arms and legs, which most suits share apart from their settings."""
    if shoulder is not None:
        s.put("Body", "Arm", under("Arm", pad) + mail_sleeve(ringed), pauldron(metal, edge, **shoulder)[1])
    m, t = add(vambrace(metal, edge, leather, edge, **(arm or {})), gauntlet(metal, edge, leather, **(hand or {})))
    s.put("Gloves", "Arm", m, t + couter(metal, edge, **(elbow or {})))
    metal = legs or metal
    front, m, t = greave(metal, edge, leather, edge, **(shin or {}))
    m, t = add((m, t), sabaton(metal, edge, leather, **(foot or {})))
    s.put("Legs", "Leg", under("Leg", pad) + m + mail(LEG, (118, 306), (0.95, 0.08), 32, 11, ringed, 0.0), t + cuisse(metal, edge, **(thigh or {})) + poleyn(metal, edge, **(knee or {})))


# Helmets --------------------------------------------------------------------------

def great_helm(metal, edge):
    helm = Form([(0.8, 0.003, 0.003, 0, 2.3), (0.79, 0.3, 0.34, 0, 2.3), (0.74, 0.5, 0.56, 0, 2.3), (0.6, 0.62, 0.7, 0, 2.3), (0.3, 0.68, 0.78, 0, 2.3), (-0.1, 0.72, 0.84, 0, 2.3), (-0.5, 0.73, 0.84, 0, 2.3), (-0.85, 0.7, 0.8, 0, 2.3)],
                bulge=lambda a, y: 0.12 * max(0, 1 - abs(a) / 40) * smooth((0.75 - y) / 0.3))
    whole = (-180, 180)
    crown = Plate(helm, whole, (0.8, 0.4), 0.0, 0.05, ease=round_top)
    brow = Plate(helm, whole, (0.46, 0.13), 0.025, 0.06)
    face = Plate(helm, whole, (0.03, lambda u: -0.56 - 0.26 * peak(0.5, 0.09)(u)), 0.025, 0.06)
    trim = crown.geo(36, 6, metal) + brow.geo(48, 2, metal) + face.geo(48, 5, metal)
    trim += brow.edges("t", 0.022, edge, 48) + brow.edges("b", 0.034, edge, 48) + face.edges("t", 0.034, edge, 48) + face.edges("b", 0.036, edge, 48)
    trim += Plate(helm, (55, 305), (0.16, 0.0), 0.0, 0.05).geo(24, 1, metal)
    for a, y in (((-5.5, 5.5), (0.76, -0.76)), ((-62, 62), (0.045, -0.03))):
        bar = Plate(helm, a, y, 0.062, 0.05)
        if y[0] > 0.5:
            trim += bar.geo(4, 12, edge) + bar.rivets([(0.5, v) for v in (0.1, 0.24, 0.7, 0.94)], 0.034, metal)
    for sign in (-1, 1):  # the ends of the cross spread into points
        for y, tall in ((0.215, 0.1), (-0.1, 0.09)):
            wing = Plate(helm, (sign * 5, sign * 64), (lambda u, y=y, tall=tall: y + tall * (0.42 + 0.58 * u ** 3), lambda u, y=y, tall=tall: y - tall * (0.42 + 0.3 * u ** 3)), 0.06, 0.05)
            trim += wing.geo(12, 1, edge) + wing.rivets([(0.9, 0.5), (0.5, 0.5)], 0.028, metal)
    trim += brow.row(0.3, 26, 0.026, edge, 0.01, 0.99) + face.row(0.88, 26, 0.026, edge, 0.01, 0.99)
    dots = [(0.5 + sign * (0.045 + 0.024 * i), 0.42 + 0.115 * j) for sign in (-1, 1) for i in range(5) for j in range(4) if i + j < 7]
    return void(helm, (0.25, -0.1)) + holes(face, dots, 0.022), trim


def hound_helm(metal, edge, ringed):
    """A bascinet with a visor drawn out like a dog's muzzle."""
    skull = Form([(1.02, 0.003, 0.003, 0.14, 2), (0.97, 0.11, 0.12, 0.12, 2), (0.8, 0.36, 0.38, 0.08, 2), (0.55, 0.58, 0.61, 0.04, 2.1), (0.2, 0.7, 0.74, 0.01, 2.2), (-0.2, 0.71, 0.74, 0.01, 2.2), (-0.6, 0.7, 0.72, 0.01, 2.3)])
    top = Plate(skull, (-180, 180), (1.02, 0.28), 0.0, 0.05, lambda u, v: 0.03 * max(0, 1 - abs(u - 0.5) / 0.03) * v, round_top)
    rear = Plate(skull, (64, 296), (0.3, lambda u: -0.42 + 0.04 * math.cos((u - 0.5) * 6)), 0.0, 0.05)
    trim = top.geo(36, 9, metal) + rear.geo(26, 4, metal) + rear.edges("b", 0.03, edge, 30) + rear.row(0.9, 18, 0.026, edge)

    def snout(u, v):
        x = (u - 0.5) / 0.5
        out = 0.86 * max(0, 1 - abs(x) / 0.62) ** 1.35 * math.exp(-(((v - 0.64) / 0.3) ** 2)) + 0.03 * max(0, 1 - abs(x) / 0.08)
        return out - 0.05 * math.exp(-(((abs(x) - 0.42) / 0.2) ** 2) - ((v - 0.24) / 0.1) ** 2)
    visor = Plate(skull, (-76, 76), (lambda u: 0.36 + 0.05 * peak(0.5, 0.2)(u), lambda u: -0.62 + 0.14 * (2 * u - 1) ** 2), 0.045, 0.06, snout)
    trim += visor.geo(38, 18, metal) + visor.edges("tblr", 0.032, edge, 38)
    main = Geo()
    for sign in (-1, 1):
        eye = [(0.5 + sign * x, 0.27 + y) for x, y in ((0.07, 0.05), (0.15, 0.005), (0.26, -0.075), (0.335, -0.115), (0.31, -0.045), (0.2, 0.035), (0.1, 0.075))]
        main += visor.line([(0.5 + sign * 0.085, 0.325), (0.5 + sign * 0.19, 0.275), (0.5 + sign * 0.32, 0.18)], lambda t: (0.062, 0.014), VOID, 10, 4, 0.022)
        trim += visor.line(eye + eye[:1], 0.024, edge, 22, 5, 0.012)
        dots = [(0.5 + sign * (0.06 + 0.04 * i), 0.47 + 0.07 * j + 0.012 * i) for i in range(4) for j in range(6 - i)]
        main += holes(visor, dots, 0.024)
        spot = skull(sign * 76, 0.24, 0.06)
        trim += rivet(spot, skull.out(sign * 76, 0.24), 0.11, 10).paint(edge) + rivet(spot + skull.out(sign * 76, 0.24) * 0.05, skull.out(sign * 76, 0.24), 0.05).paint(metal)
    trim += visor.line([(0.5, 0.05), (0.5, 0.35), (0.5, 0.62)], 0.022, edge, 12)
    return main + void(skull, (0.36, -0.5)) + aventail(ringed, 0.86, -0.86), trim


def barbute(metal, edge, brow=0.3, comb=0.0, slot=8, eye=34):
    """One piece with a T-shaped opening, black inside."""
    form = Form([(0.86, 0.003, 0.003, 0.05, 2), (0.83, 0.2, 0.22, 0.05, 2), (0.7, 0.44, 0.5, 0.04, 2), (0.45, 0.63, 0.69, 0.02, 2.1), (0.1, 0.71, 0.77, 0, 2.2), (-0.3, 0.7, 0.77, 0, 2.2), (-0.62, 0.66, 0.76, 0, 2.2), (-0.85, 0.7, 0.79, 0, 2.3)])
    crown = Plate(form, (-180, 180), (0.86, lambda u: brow - 0.07 * peak(0.5, 0.05)(u)), 0.012, 0.05, lambda u, v: comb * max(0, 1 - min(abs(u - 0.5), u, 1 - u) / 0.035) * smooth(v * 3), round_top)
    trim = crown.geo(48, 9, metal)
    main = void(form, (0.42, -0.72), -0.07)
    for sign in (-1, 1):
        def gap(v):
            y = lerp(brow, -0.72, v)
            return sign * (slot + (eye - slot) * smooth((y - 0.0) / 0.07) * smooth((brow + 0.04 - y) / 0.07) + 9 * smooth((-0.45 - y) / 0.3))
        cheek = Plate(form, (gap, sign * 180), (brow, lambda u: -0.74 + 0.16 * smooth((u - 0.35) / 0.4) - 0.05 * (1 - u)), 0.012, 0.07)
        piece = cheek.geo(24, 22, metal)
        trim += piece + cheek.edges("l", 0.036, edge, 66) + cheek.edges("b", 0.03, edge, 26)
        trim += cheek.rivets([(0.2 + 0.09 * i, 0.93) for i in range(9)], 0.025, edge)
    band = Plate(form, (-eye - 4, eye + 4), (brow + 0.02, brow - 0.03), 0.03, 0.05)
    trim += band.edges("t", 0.036, edge, 16)
    return form, main, trim


def sallet(metal, edge):
    """A round helmet with a long tail, and a plate that rises over the chin."""
    form = Form([(0.84, 0.003, 0.003, 0.05, 2), (0.81, 0.2, 0.24, 0.05, 2), (0.68, 0.46, 0.54, 0.05, 2), (0.42, 0.65, 0.73, 0.04, 2.1), (0.1, 0.74, 0.82, 0.03, 2.2), (-0.2, 0.79, 0.9, 0.05, 2.2), (-0.5, 0.86, 1.06, 0.08, 2.2)])
    low = lambda u: lerp(0.26, -0.42, smooth(abs(u - 0.5) * 2 * 1.05 - 0.12))
    skull = Plate(form, (-180, 180), (0.84, low), 0.02, 0.05, lambda u, v: 0.05 * max(0, 1 - min(abs(u - 0.5), u, 1 - u) / 0.035) * smooth(v * 3), round_top)
    trim = skull.geo(52, 11, metal, back=True) + skull.edges("b", 0.036, edge, 60) + skull.row(0.94, 34, 0.024, edge, 0.02, 0.98)
    visor = Plate(form, (-98, 98), (0.16, lambda u: -0.02 - 0.1 * peak(0.5, 0.16)(u)), 0.06, 0.05, lambda u, v: 0.05 * max(0, 1 - abs(u - 0.5) / 0.08))
    trim += visor.geo(30, 2, metal) + visor.edges("tb", 0.03, edge, 34)
    for sign in (-1, 1):
        spot, n = form(sign * 92, 0.12, 0.08), form.out(sign * 92, 0.12)
        trim += rivet(spot, n, 0.1, 10).paint(edge)
    chin = Form([(0.1, 0.68, 0.76, 0, 2.2), (-0.3, 0.72, 0.84, 0, 2.2), (-0.6, 0.76, 0.86, 0, 2.4), (-0.95, 0.95, 0.9, 0, 2.8)])
    bevor = Plate(chin, (-104, 104), (lambda u: -0.05 - 0.12 * (2 * u - 1) ** 2, lambda u: -0.7 - 0.08 * peak(0.5, 0.14)(u)), 0.0, 0.06, lambda u, v: 0.13 * max(0, 1 - abs(u - 0.5) / 0.3) * math.sin(math.pi * min(v + 0.15, 1)))
    trim += bevor.geo(34, 8, metal) + bevor.edges("tblr", 0.03, edge, 36)
    split = Plate(chin, (-100, 100), (-0.42, -0.45), 0.02, 0.05, bevor.bulge and (lambda u, v: 0.13 * max(0, 1 - abs(u - 0.5) / 0.3)))
    trim += split.edges("t", 0.024, edge, 34) + bevor.row(0.9, 11, 0.026, edge)
    dots = [(0.5 + sign * (0.09 + 0.03 * i), 0.16 + 0.07 * j) for sign in (-1, 1) for i in range(5) for j in range(3)]
    return form, void(form, (0.36, -0.25), -0.09) + holes(bevor, dots, 0.02), trim


def armet(metal, edge, brow=(0.62, 0.0)):
    """A close helmet with a sharp visor and a comb."""
    form = Form([(0.84, 0.003, 0.003, 0.04, 2), (0.81, 0.2, 0.24, 0.04, 2), (0.68, 0.45, 0.52, 0.03, 2), (0.42, 0.63, 0.7, 0.02, 2.1), (0.1, 0.69, 0.75, 0, 2.2), (-0.3, 0.68, 0.74, 0, 2.2), (-0.62, 0.64, 0.7, 0, 2.2), (-0.85, 0.72, 0.76, 0, 2.4)])
    skull = Plate(form, (-180, 180), (0.84, 0.2), 0.015, 0.05, lambda u, v: (0.12 * max(0, 1 - min(abs(u - 0.5), u, 1 - u) / 0.035) + 0.012 * math.cos(u * math.pi * 24)) * smooth(v * 2.5), round_top)
    rear = Plate(form, (70, 290), (0.24, -0.72), 0.0, 0.05)
    trim = skull.geo(60, 9, metal) + rear.geo(24, 5, metal) + rear.edges("b", 0.03, edge, 26)

    def prow(u, v):
        x = abs(u - 0.5) * 2
        return 0.34 * max(0, 1 - x / 0.62) * math.exp(-(((v - 0.42) / 0.42) ** 2)) + 0.014 * math.cos(v * 26) * smooth((0.75 - x) / 0.3) * smooth((v - 0.35) / 0.15)
    upper = Plate(form, (-78, 78), (lambda u: 0.42 + 0.1 * peak(0.5, 0.14)(u) - 0.1 * (2 * u - 1) ** 2, lambda u: 0.13 + 0.05 * (2 * u - 1) ** 2), 0.05, 0.06, lambda u, v: prow(u, 0.12 + 0.12 * v))
    lower = Plate(form, (-78, 78), (lambda u: 0.055 + 0.05 * (2 * u - 1) ** 2, lambda u: -0.66 + 0.1 * (2 * u - 1) ** 2), 0.05, 0.06, lambda u, v: prow(u, 0.24 + 0.76 * v))
    trim += upper.geo(34, 3, metal) + upper.edges("tb", 0.03, edge, 34) + lower.geo(38, 20, metal) + lower.edges("tblr", 0.03, edge, 36)
    main = void(form, (0.3, -0.05), 0.02)
    for sign in (-1, 1):
        slits = [((0.5 + sign * 0.1, 0.42 + 0.12 * k), (0.5 + sign * 0.25, 0.39 + 0.12 * k)) for k in range(4)]
        for one, two in slits:
            main += lower.line([one, two], lambda t: (0.017, 0.01), VOID, 6, 4, 0.012, False)
        n = form.out(sign * 80, 0.2)
        trim += rivet(form(sign * 80, 0.2, 0.06), n, 0.12, 10).paint(edge) + rivet(form(sign * 80, 0.2, 0.11), n, 0.06).paint(metal)
    return form, main, trim


def frog_helm(metal, edge):
    """The jousting helmet: the lower half juts out past the eyes."""
    form = Form([(0.76, 0.003, 0.003, 0, 2.2), (0.74, 0.34, 0.4, 0, 2.2), (0.66, 0.54, 0.62, 0, 2.2), (0.4, 0.7, 0.8, 0, 2.3), (0.1, 0.76, 0.86, 0, 2.4), (-0.4, 0.8, 0.9, 0, 2.5), (-0.95, 0.86, 0.9, 0, 2.8)])
    crown = Plate(form, (-180, 180), (0.76, lambda u: 0.3 - 0.05 * abs(u - 0.5) * 2 + 0.07 * smooth((0.17 - abs(u - 0.5)) / 0.04)), 0.0, 0.05, lambda u, v: 0.05 * max(0, 1 - min(abs(u - 0.5), u, 1 - u) / 0.04) * smooth(v * 3) + 0.1 * peak(0.5, 0.12)(u) * v ** 3, round_top)

    def jut(u, v):
        x = abs(u - 0.5) * 2
        return 0.3 * max(0, 1 - x / 0.55) * (1 - v) ** 1.2 + 0.02
    lower = Plate(form, (-180, 180), (lambda u: 0.25 - 0.05 * abs(u - 0.5) - 0.07 * smooth((0.17 - abs(u - 0.5)) / 0.04), -0.9), 0.02, 0.07, jut)
    trim = crown.geo(48, 8, metal) + lower.geo(56, 9, metal) + lower.edges("tb", 0.04, edge, 60) + crown.edges("b", 0.03, edge, 48)
    trim += crown.row(0.86, 30, 0.03, edge, 0.01, 0.99) + lower.row(0.9, 24, 0.04, edge, 0.01, 0.99) + lower.row(0.12, 24, 0.032, edge, 0.01, 0.99)
    for u in (0.27, 0.73):  # the bands that hold the halves together
        for du in (-0.018, 0.018):
            trim += lower.line([(u + du, 0.0), (u + du, 0.5), (u + du, 1.0)], 0.016, edge, 10)
        trim += lower.rivets([(u, 0.28), (u, 0.5), (u, 0.72)], 0.034, edge)
    main = void(form, (0.5, 0.05), -0.06)
    for sign in (-1, 1):
        for k in range(5):
            u = 0.5 + sign * (0.035 + 0.027 * k)
            main += lower.line([(u, 0.3 + 0.025 * k), (u, 0.68 - 0.045 * k)], lambda t: (0.026, 0.016), VOID, 5, 4, 0.012, False)
    trim += lower.line([(0.5, 0.0), (0.5, 0.5), (0.5, 0.96)], lambda t: (0.05, 0.03), edge, 12, 4, 0.01) + lower.rivets([(0.5, 0.2), (0.5, 0.5), (0.5, 0.82)], 0.045, metal)
    return main, trim


# Floor 1 ---------------------------------------------------------------------------

CLOTH1, LINING1 = (0.205, 0.16, 0.265), (0.08, 0.065, 0.1)


@draft
def alley_a(model):
    """The Gravewarden: a hood over a black faced helmet, chains and a ragged cloak."""
    s = Suit("Alley")
    iron, edge = worn((0.27, 0.27, 0.3), 0.5, 0.2, 5), worn((0.47, 0.44, 0.4), 0.45, 0.3, 6)
    leather, pad, ringed = worn((0.2, 0.135, 0.095), 0.4), worn((0.09, 0.08, 0.1), 0.3), (0.3, 0.3, 0.33)
    form, main, trim = barbute(iron, edge, 0.32, 0.03, 7, 36)
    hood = Form([(1.12, 0.003, 0.003, 0.22, 2), (1.06, 0.18, 0.2, 0.2, 2), (0.86, 0.5, 0.62, 0.12, 2), (0.55, 0.76, 0.86, 0.06, 2.1), (0.1, 0.84, 0.92, 0.04, 2.2), (-0.4, 0.84, 0.9, 0.04, 2.3), (-0.7, 0.94, 0.9, 0.02, 2.6), (-0.98, 1.22, 0.94, 0, 3)])

    def drape(u, v):
        x = abs(u - 0.5) * 2  # 0 behind, 1 at the opening
        return 0.03 * math.sin(v * 17 + x * 5) * (0.4 + v) + 0.03 * math.sin(u * 40) * smooth((v - 0.55) / 0.3) + 0.08 * smooth((x - 0.82) / 0.18) * (1 - 0.6 * v)
    opening = lambda v: 4 + 52 * smooth((v - 0.2) / 0.22)
    cover = Plate(hood, (opening, lambda v: 360 - opening(v)), (1.12, lambda u: -0.9 - 0.1 * abs(math.sin(u * 23))), 0.0, 0.05, drape, lambda v: 0.55 * v + 0.45 * round_top(v))
    dye = worn(CLOTH1, 0.5, 0, 4)
    main += cover.geo(46, 20, lambda *p: tuple(c * (0.75 + 0.5 * smooth((p[1] + 1) / 1.4)) for c in dye(*p)), back=True)
    main += cover.edges("lr", 0.045, worn((0.16, 0.125, 0.21), 0.4), 60)
    s.put("Hat", "Head", main, trim)

    front, plates = breast(iron, edge, 0.16, 0.13, 0.05)
    belly, more = plackart(iron, edge, 0.1, 0.36)
    plates += more + back(iron, edge)[1] + gorget(iron, edge) + faulds(iron, edge, 3, -0.5, 0.16, scallop=0.05)
    plates += front.scroll(0.33, 0.36, 0.07, 1.6, edge, ratio=1.5) + front.scroll(0.67, 0.36, 0.07, 1.6, edge, ratio=1.5, flip=-1, start=math.pi)
    # Chains across the chest, held by rings.
    for sign, low in ((1, -0.05), (-1, 0.12)):
        path = [(sign * -0.78, 0.86, -0.72), (sign * -0.3, 0.42 + low, -0.94), (sign * 0.3, 0.2 + low, -0.94), (sign * 0.8, 0.3, -0.76)]
        plates += chain(path, 17, 0.075, edge)
    m, t = add(belt(leather, edge, studs=26, tall=0.15), pouch(leather, edge, 52), pouch(leather, edge, -74, size=0.85), dagger(leather, edge), side_straps(leather, edge))
    flag = tabard(CLOTH1, LINING1, length=1.7, tear=0.5, seed=6, wide=(0.7, 0.8))
    s.put("Body", "Torso", under("Torso", pad) + m + flag + mail(HIPS, (-180, 180), (-0.85, -1.18), 80, 6, ringed, -0.01), plates + t)
    s.cape(cape(CLOTH1, LINING1, seed=8, tear=0.95, folds=7, wide=(2.0, 2.9), length=3.35))
    limbs(s, iron, edge, leather, pad, ringed, shoulder=dict(lames=4, size=0.98, ridge=0.05, step=0.19, low=0.7, spikes=[(0.5, 0.62)], spike_size=(0.06, 0.26)),
          elbow=dict(point=0.12), hand=dict(claw=0.16), thigh=dict(lames=2), knee=dict(point=0.12), foot=dict(sharp=0.8))
    s.finish(model)


@draft
def alley_b(model):
    """The Hound: a muzzled helmet, a riveted coat, fur, and one great spiked shoulder."""
    s = Suit("Alley")
    steel, edge = worn((0.4, 0.395, 0.4), 0.5, 0.3, 11), worn((0.29, 0.27, 0.26), 0.4, 0.4, 12)
    leather, pad, ringed = worn((0.26, 0.17, 0.115), 0.45), worn((0.11, 0.095, 0.11), 0.3), (0.36, 0.355, 0.37)
    coat = worn((0.2, 0.155, 0.25), 0.5, 0, 13)
    s.put("Hat", "Head", *hound_helm(steel, edge, ringed))

    # The coat: cloth over small plates, held by rows of rivets.
    main, trim = under("Torso", pad), Geo()
    shell = Plate(TORSO, (-180, 180), (0.95, -0.62), 0.02, 0.05, lambda u, v: 0.1 * math.sin(math.pi * min(v + 0.1, 1)) * peak(0.5, 0.16)(u) + 0.018 * abs(math.cos(v * math.pi * 6)))
    main += shell.geo(56, 26, coat)
    for row in range(6):
        for i in range(30):
            u = (i + 0.5) / 30
            if abs(u - 0.5) > 0.028 and min(u, 1 - u) > 0.02:
                trim += shell.rivets([(u, 0.06 + row * 0.167), (u, 0.115 + row * 0.167)], 0.02, steel)
    for i in range(6):
        m, t = strap(TORSO, 0.72 - 0.23 * i, 0.075, leather, steel, a=(-13, 13), lift=0.15, buckles=(3,), n=6)
        main, trim = main + m, trim + t
    skirt = Plate(HIPS, (-172, 172), (-0.55, lambda u: -1.12 - 0.05 * abs(math.sin(u * 30))), 0.03, 0.05, lambda u, v: 0.05 * v + 0.02 * math.sin(u * math.pi * 26) * v)
    main += skirt.geo(56, 5, coat) + mail(HIPS, (-180, 180), (-1.0, -1.28), 84, 5, ringed, 0.02)
    m, t = add(belt(leather, steel, y=-0.42, tall=0.17), pouch(leather, steel, 40, -0.66), pouch(leather, steel, 72, -0.64, 0.8), dagger(leather, steel, x=-0.6, tilt=-24))
    # A sword belt slung across the chest.
    sling = [(-0.86, 0.98, -0.5), (-0.62, 0.72, -0.78), (0.0, 0.2, -0.9), (0.66, -0.3, -0.84), (0.98, -0.5, -0.5)]
    m += tube(spline(sling, 16), (0.085, 0.022), 4, up=(0, 0.4, -1), square=True).paint(leather)
    t += buckle((-0.32, 0.47, -0.9), (0, 0, -1), 0.095, steel, 40)
    trim += t + gorget(steel, edge, 2)
    s.put("Body", "Torso", main + m, trim)
    s.put("Body", "Torso", fur((0.17, 0.145, 0.135), 4, 3, around=(48, 312), size=0.8))
    s.cape(cape((0.17, 0.135, 0.215), LINING1, seed=14, tear=0.7, folds=5, wide=(1.7, 2.3), length=2.7))
    teeth = [(u, v) for u, v in ((0.5, 0.36), (0.3, 0.55), (0.7, 0.55), (0.5, 0.7), (0.16, 0.74), (0.84, 0.74))]
    limbs(s, steel, edge, leather, pad, ringed, arm=dict(flutes=0), hand=dict(knuckle=0.1), thigh=dict(lames=2), foot=dict(sharp=0.45), knee=dict(point=0.05))
    s.put("Body", "Arm", under("Arm", pad) + mail_sleeve(ringed, (0.7, -0.12)))
    s.put("Body", "Arm", None, pauldron(steel, edge, 4, 1.12, ridge=0.02, spikes=teeth, spike_size=(0.075, 0.36), step=0.19)[1], side="Left")
    s.put("Body", "Arm", None, pauldron(steel, edge, 2, 0.94, ridge=0.02, low=0.74, step=0.19)[1], side="Right")
    s.finish(model)


@draft
def alley_c(model):
    """The Black Knight: a great helm, a torn surcoat and full plate."""
    s = Suit("Alley")
    iron, edge = worn((0.235, 0.235, 0.265), 0.45, 0.2, 1), worn((0.52, 0.49, 0.45), 0.4, 0.2, 2)
    leather, pad, ringed = worn((0.2, 0.13, 0.09), 0.4), worn((0.085, 0.08, 0.1), 0.3), (0.32, 0.32, 0.35)
    s.put("Hat", "Head", *great_helm(iron, edge))
    front, trim = breast(iron, edge, 0.14, 0.13, 0.05)
    trim += plackart(iron, edge, 0.08, 0.34)[1] + back(iron, edge)[1] + gorget(iron, edge) + faulds(iron, edge, 3, -0.5, 0.16)
    trim += front.line([(0.13, 0.2), (0.3, 0.3), (0.5, 0.42), (0.7, 0.3), (0.87, 0.2)], 0.02, edge, 28) + front.line([(0.13, 0.25), (0.3, 0.35), (0.5, 0.47), (0.7, 0.35), (0.87, 0.25)], 0.012, edge, 28)
    m, t = add(side_straps(leather, edge), belt(leather, edge, tall=0.15), pouch(leather, edge, 58), dagger(leather, edge))
    cross = [([(0.5, 0.1), (0.5, 0.45), (0.5, 0.78)], 0.06), ([(0.16, 0.32), (0.5, 0.33), (0.84, 0.32)], 0.06)]
    flag = tabard(CLOTH1, LINING1, length=1.65, mark=cross, border=(0.42, 0.38, 0.4), seed=2, wide=(0.86, 1.0))
    s.put("Body", "Torso", under("Torso", pad) + m + flag + mail(HIPS, (-180, 180), (-0.85, -1.2), 84, 6, ringed, -0.01), trim + t)
    s.cape(cape(CLOTH1, LINING1, seed=3, tear=0.6, folds=6))
    limbs(s, iron, edge, leather, pad, ringed, shoulder=dict(lames=3, size=1.06, ridge=0.04, flange=0.24), foot=dict(sharp=0.3, spur=True))
    s.finish(model)


# Floor 2 ---------------------------------------------------------------------------

RED, DARK_RED, LINING2 = (0.29, 0.062, 0.055), (0.17, 0.04, 0.04), (0.075, 0.035, 0.035)
BRASS = (0.52, 0.375, 0.185)


def lamellar(form, a, tops, tall, scales, paint, cord, lift=0.05, step_out=0.012, edge=None, laces=None):
    """Rows of narrow scales, each hung from the one above by cords."""
    out = Geo()
    for k, top in enumerate(tops):
        row = Plate(form, a, (top, top - tall), lift + step_out * k, 0.045, lambda u, v: 0.022 * abs(math.sin(u * math.pi * scales)) + 0.025 * v)
        out += row.geo(scales * 2, 1, paint, inset=0.02)
        if edge:
            out += row.edges("b", 0.018, edge, scales, 4)
        n = laces or max(scales // 2, 2)
        for i in range(n):
            u = (i + 0.5) / n
            for side in (-0.16, 0.16):
                out += row.line([(u - side / n, 0.04), (u + side / n, 0.5)], 0.015, cord, 2, 4, 0.012, False)
    return out


def tassels(cord, metal, y=-0.62, z=-0.92):
    """A thick rope for a belt, with a knot and two tassels."""
    out = rope(ring(1.21, 0.76, y, 120, 5), 0.1, 17, 4, closed=True).paint(cord)
    for x, tilt in ((-0.16, 26), (0.16, -26)):
        out += tube([(0, 0, 0), (x * 1.5, 0.1, -0.05), (x * 2.3, 0.0, -0.05), (x * 1.6, -0.13, -0.03), (0, 0, 0)], 0.05, 5).at(0, y, z).paint(cord)
        out += tube(spline([(x * 0.2, y - 0.05, z), (x * 0.9, y - 0.3, z - 0.02), (x, y - 0.5, z)], 6), 0.04, 5).paint(cord)
        for i in range(9):
            a = rad(40 * i)
            out += tube([(x, y - 0.5, z), (x + 0.07 * math.cos(a), y - 0.6, z + 0.07 * math.sin(a)), (x + 0.085 * math.cos(a), y - 0.88, z + 0.085 * math.sin(a))], 0.03, 3).paint(cord)
    return out, lathe([(0, -0.09), (0.1, -0.06), (0.13, 0), (0.1, 0.06), (0, 0.09)], 10).turn(x=90).at(0, y, z - 0.05).paint(metal)


@draft
def lantern_a(model):
    """The Shogun: lacquered scales tied with cord, a half mask and a great crescent."""
    s = Suit("Lantern")
    lacquer, deep = worn(RED, 0.5, 0, 21, True), worn(DARK_RED, 0.5, 0, 22, True)
    brass, iron = worn(BRASS, 0.5, 0.12, 23), worn((0.2, 0.19, 0.195), 0.4, 0.2, 24)
    cord, leather, pad, ringed = worn((0.37, 0.27, 0.17), 0.4, 0, 0, True), worn((0.14, 0.09, 0.07), 0.4), worn((0.075, 0.05, 0.055), 0.3), (0.27, 0.26, 0.26)

    old = {name: getattr(lantern, name) for name in ("RED", "DEEP", "GOLD", "OLD_GOLD", "BONE", "CORD")}
    lantern.RED, lantern.DEEP, lantern.GOLD, lantern.OLD_GOLD, lantern.BONE, lantern.CORD = RED, DARK_RED, BRASS, (0.36, 0.26, 0.14), (0.58, 0.51, 0.39), (0.35, 0.25, 0.15)
    made = Model()
    lantern.hat(made)
    for name, value in old.items():
        setattr(lantern, name, value)
    grime = lambda x, y, z: 0.72 + 0.4 * (0.5 + 0.5 * grain(x, y, z, 3, 5))
    main, trim = (made.meshes["Lantern_Hat_Head_" + kind]["geo"].shade(grime) for kind in ("Main", "Trim"))
    trim = trim.shade(lambda x, y, z: (0.62 if y > 0.62 else 0.85) * (0.8 + 0.35 * (0.5 + 0.5 * grain(x, y, z, 5, 2))))
    for i in range(16):  # studs up each rib of the bowl
        a = 2 * math.pi * (2 * i + 1) / 32
        for y, r in ((0.38, 0.815), (0.56, 0.775), (0.74, 0.665), (0.87, 0.5)):
            trim += rivet((r * math.sin(a), y, 0.02 + r * math.cos(a)), (math.sin(a), 0.5, math.cos(a)), 0.026).paint(brass)
    s.put("Hat", "Head", main, trim)

    chest = Plate(TORSO, (-180, 180), (0.95, 0.3), 0.05, 0.05, lambda u, v: 0.05 * math.sin(math.pi * v) * peak(0.5, 0.2)(u))
    trim = chest.geo(44, 4, lacquer) + chest.edges("tb", 0.03, brass, 48) + chest.row(0.86, 30, 0.022, brass, 0.01, 0.99)
    trim += lamellar(TORSO, (-180, 180), (0.3, 0.1, -0.1, -0.3), 0.23, 52, lacquer, cord, 0.05, 0.004, None, 26)
    for sign in (-1, 1):
        trim += chest.scroll(0.5 + sign * 0.105, 0.42, 0.04, 1.7, brass, 0.018, 3.0, sign, 0 if sign > 0 else math.pi) + chest.scroll(0.5 + sign * 0.16, 0.6, 0.026, 1.4, brass, 0.014, 3.0, -sign, 0)
        disc = lathe([(0, 0.05), (0.1, 0.045), (0.16, 0.02), (0.19, 0.03), (0.2, 0)], 16).turn(x=-90).at(sign * 0.62, 0.72, -0.74)
        trim += disc.paint(brass)
    crest = join(gem(0.05, 0.2, 5).at(0, 0.12, 0).turn(z=45 * i) for i in range(8)) + lathe([(0, 0.05), (0.06, 0.04), (0.08, 0)], 10).turn(x=-90)
    trim += (crest.scale(1, 1, 0.4) + tube(ring(0.25, 0.25, 0, 20, 2), 0.024, 4, up=(0, 1, 0), closed=True).turn(x=90)).at(0, 0.62, -0.76).paint(brass)
    trim += gorget(iron, brass)
    for k in range(7):  # the skirt is in panels, so the legs can move
        a = -180 + 360 / 7 * (k + 0.5)
        trim += lamellar(HIPS, (a - 23, a + 23), (-0.56, -0.75, -0.94), 0.22, 9, lacquer, cord, 0.05, 0.02, None, 5)
        hem = Plate(HIPS, (a - 23, a + 23), (-1.12, -1.22), 0.13, 0.04)
        trim += hem.geo(6, 1, deep) + hem.edges("tb", 0.018, brass, 8, 4)
    m, t = tassels(cord, brass, -0.55)
    s.put("Body", "Torso", under("Torso", pad), trim + m + t)
    s.cape(cape(DARK_RED, LINING2, seed=22, tear=0.4, folds=6, border=(0.3, 0.22, 0.13)))

    # Shoulder boards.
    board = Form([(1.3, 0.62, 0.74, 0, 6), (0.6, 0.72, 0.78, 0, 6), (-0.3, 0.8, 0.84, 0, 6)])
    top = Plate(board, (42, 138), (1.3, 1.06), 0.03, 0.05)
    trim = top.geo(16, 2, brass) + top.edges("tblr", 0.03, brass, 18) + top.row(0.5, 7, 0.034, iron, 0.08, 0.92)
    trim += lamellar(board, (42, 138), (1.04, 0.83, 0.62, 0.41, 0.2), 0.24, 15, lacquer, cord, 0.035, 0.012, None, 8)
    hem = Plate(board, (42, 138), (-0.01, -0.12), 0.09, 0.04)
    trim += hem.geo(16, 1, deep) + hem.edges("tb", 0.022, brass, 16)
    cap = Plate(DOME, (-6, 186), (1.295, 0.86), 0.02, 0.05, None, round_top)
    trim += over(cap.geo(18, 6, lacquer) + cap.edges("b", 0.028, brass, 24))
    s.put("Body", "Arm", under("Arm", pad) + mail_sleeve(ringed, (0.9, -0.12)), trim)
    limbs(s, lacquer, brass, leather, pad, ringed, legs=iron, arm=dict(flutes=11), hand=dict(flare=0.04, point=0.0), elbow=dict(wing=False), thigh=dict(flutes=12, rivets=False),
          shin=dict(flutes=9, ridge=0.02), foot=dict(sharp=0.15), knee=dict(wing=False))
    s.finish(model)


@draft
def lantern_b(model):
    """The Ember Knight: fluted plate edged in brass, a horned helmet and a crimson cape."""
    s = Suit("Lantern")
    iron, brass = worn((0.27, 0.245, 0.245), 0.45, 0.1, 31), worn(BRASS, 0.45, 0.1, 32)
    leather, pad, ringed = worn((0.2, 0.115, 0.08), 0.4), worn((0.13, 0.04, 0.04), 0.3), (0.31, 0.3, 0.29)
    form, main, trim = armet(iron, brass)
    horns = horn([(0.56, 0.36, -0.1), (0.95, 0.4, -0.2), (1.28, 0.78, -0.28), (1.26, 1.35, -0.3), (0.98, 1.8, -0.42)], 0.17, (0.12, 0.09, 0.085), (0.52, 0.45, 0.34), 9)
    cup = lathe([(0.2, -0.05), (0.23, 0.0), (0.19, 0.06), (0.21, 0.1), (0.17, 0.14)], 12).turn(z=-88).at(0.6, 0.36, -0.11)
    s.put("Hat", "Head", main + horns.both(), trim + cup.both().paint(brass))
    front, trim = breast(iron, brass, 0.16, 0.14, 0.06, flutes=17, nu=58, nv=14, rivets=0)
    trim += plackart(iron, brass, 0.08, 0.38, flutes=9)[1] + back(iron, brass)[1] + gorget(iron, brass) + faulds(iron, brass, 3, -0.52, 0.17, scallop=0.055)
    sun = lathe([(0, 0.05), (0.09, 0.045), (0.13, 0.0)], 14).turn(x=-90)
    for i in range(16):
        a = rad(22.5 * i)
        far = 0.36 if i % 2 == 0 else 0.25
        sun += tube([(0.12 * math.sin(a), 0.12 * math.cos(a), 0), (far * math.sin(a + 0.05), far * math.cos(a + 0.05), 0.0)], lambda t: (0.04 * (1 - t), 0.025), 4, up=(0, 0, 1))
    trim += sun.turn(x=8).at(0, 0.56, -0.86).paint(brass)
    m, t = add(belt(leather, brass, tall=0.15, studs=24), side_straps(leather, brass), pouch(leather, brass, 60))
    flame = [([(0.5, 0.84), (0.26, 0.62), (0.34, 0.42), (0.44, 0.3), (0.4, 0.14)], 0.035), ([(0.5, 0.84), (0.74, 0.62), (0.68, 0.46), (0.56, 0.36), (0.6, 0.2)], 0.035), ([(0.5, 0.78), (0.44, 0.62), (0.52, 0.46)], 0.03)]
    flag = tabard(RED, LINING2, length=1.65, mark=flame, mark_color=worn((0.5, 0.36, 0.18), 0.4), border=(0.36, 0.26, 0.14), seed=5, wide=(0.8, 0.95))
    s.put("Body", "Torso", under("Torso", pad) + m + flag + mail(HIPS, (-180, 180), (-0.9, -1.2), 84, 5, ringed, -0.01), trim + t)
    s.cape(cape(RED, LINING2, seed=33, tear=0.3, folds=7, border=(0.36, 0.26, 0.14), wide=(1.95, 2.9), length=3.3))
    limbs(s, iron, brass, leather, pad, ringed, shoulder=dict(lames=3, size=1.05, ribs=11, flange=0.3, rivets=0, nu=44), elbow=dict(point=0.1, size=1.1), arm=dict(flutes=9), hand=dict(point=0.2),
          thigh=dict(flutes=9, rivets=False), shin=dict(flutes=7), foot=dict(sharp=0.75), knee=dict(point=0.08))
    s.finish(model)


@draft
def lantern_c(model):
    """The Oni Lord: ram's horns, tusks, spikes and a mantle of fur."""
    s = Suit("Lantern")
    lacquer = worn((0.25, 0.052, 0.048), 0.55, 0.1, 41, True)
    iron, brass = worn((0.23, 0.215, 0.215), 0.45, 0.25, 42), worn((0.45, 0.33, 0.18), 0.5, 0.15, 43)
    leather, pad, ringed = worn((0.17, 0.105, 0.075), 0.4), worn((0.07, 0.05, 0.05), 0.3), (0.28, 0.265, 0.26)
    bone = worn((0.62, 0.55, 0.42), 0.35, 0, 44, True)
    form, main, trim = barbute(iron, brass, 0.27, 0.05, 15, 42)
    for sign in (-1, 1):
        brow = [form(sign * a, y, push) for a, y, push in ((5, 0.17, 0.12), (22, 0.3, 0.13), (42, 0.43, 0.08), (60, 0.58, 0.02))]
        trim += tube(spline(brow, 12), lambda t: (0.1 * (1 - 0.75 * t), 0.07 * (1 - 0.6 * t)), 6).paint(brass)
        for a, y, size, up in ((21, -0.36, 0.3, 1), (34, -0.44, 0.17, 1), (23, -0.62, 0.13, -1), (33, -0.62, 0.12, -1)):  # tusks
            p, n = form(sign * a, y, 0.01), form.out(sign * a, y)
            trim += tube(spline([p, p + n * size * 0.55 + np.array((sign * 0.03, up * size * 0.25, 0)), p + n * size * 0.62 + np.array((sign * 0.02, up * size * 1.1, 0))], 7), lambda t, size=size: (0.05 + 0.09 * size) * (1 - t), 6).paint(bone)
    ram = horn([(0.46, 0.56, 0.02), (0.86, 0.86, 0.12), (1.22, 0.66, 0.16), (1.3, 0.22, 0.02), (1.1, -0.06, -0.24), (1.06, 0.02, -0.56), (1.2, 0.22, -0.72)], 0.23, (0.16, 0.125, 0.11), (0.5, 0.42, 0.31), 17, 40, 9)
    collar = lathe([(0.24, -0.06), (0.28, 0.0), (0.24, 0.07)], 12).turn(z=-52).at(0.5, 0.58, 0.02)
    s.put("Hat", "Head", main + ram.both(), trim + collar.both().paint(brass))

    front, trim = breast(lacquer, brass, 0.1, 0.16, 0.04, rivets=11, rivet_color=iron)
    trim += plackart(iron, brass, 0.06, 0.3)[1] + back(lacquer, brass)[1] + gorget(iron, brass) + faulds(lacquer, brass, 3, -0.52, 0.19, rivets=18)
    # A spiked boss on the chest, with ribs that spread from it.
    trim += lathe([(0, 0.16), (0.05, 0.1), (0.12, 0.075), (0.2, 0.05), (0.21, 0.02), (0.27, 0.03), (0.29, 0)], 18).turn(x=-90).at(0, 0.42, -0.9).paint(brass)
    trim += tube([(0, 0.42, -0.98), (0, 0.42, -1.34)], lambda t: 0.07 * (1 - t), 6).paint(iron)
    for sign in (-1, 1):
        for k in range(4):
            trim += front.line([(0.5 + sign * 0.12, 0.42 + 0.03 * k), (0.5 + sign * 0.24, 0.3 + 0.13 * k), (0.5 + sign * 0.36, 0.2 + 0.2 * k)], lambda t: (0.034 * (1 - 0.7 * t), 0.03), iron, 10)
    m, t = add(belt(leather, brass, tall=0.19, studs=22), pouch(leather, brass, 56), pouch(leather, brass, -56))
    m2, t2 = tassels(worn((0.32, 0.23, 0.15), 0.4, 0, 0, True), brass, -0.62)
    flag = tabard((0.12, 0.05, 0.05), LINING2, length=1.6, tear=0.55, seed=9, wide=(0.8, 0.86), top=-0.7)
    s.put("Body", "Torso", under("Torso", pad) + m + flag + fur((0.15, 0.115, 0.1), 5, 6, around=(44, 316), size=1.05), trim + t + m2 + t2)
    s.cape(cape((0.13, 0.055, 0.052), LINING2, seed=44, tear=0.9, folds=6, wide=(2.0, 2.8)))
    teeth = [(0.5, 0.4), (0.27, 0.6), (0.73, 0.6), (0.5, 0.72)]
    limbs(s, lacquer, brass, leather, pad, ringed, legs=iron, shoulder=dict(lames=4, size=1.12, ridge=0.03, spikes=teeth, spike_size=(0.09, 0.42), step=0.2, rivets=11), elbow=dict(point=0.2, wing=False),
          hand=dict(knuckle=0.12, claw=0.18), knee=dict(point=0.2, wing=False), foot=dict(sharp=0.55))
    s.finish(model)


# Floor 3 ---------------------------------------------------------------------------

TEAL, LINING3 = (0.095, 0.17, 0.18), (0.045, 0.07, 0.075)


def gear(r, teeth, thick=0.08, hole=0.45):
    """A cog that faces forward."""
    outline = []
    for i in range(teeth):
        for part, far in ((0.0, 0.84), (0.22, 0.84), (0.32, 1), (0.68, 1), (0.78, 0.84)):
            a = 2 * math.pi * (i + part) / teeth
            outline.append((r * far * math.sin(a), r * far * math.cos(a)))
    out = plate(outline[::-1], thick, 0.95)
    out += tube(ring(r * 0.66, r * 0.66, 0, 20, 2), r * 0.06, 4, up=(0, 1, 0), closed=True).turn(x=90).at(0, 0, -thick / 2)
    out += lathe([(0, r * 0.34), (r * hole * 0.6, r * 0.28), (r * hole, 0)], 10).turn(x=-90).at(0, 0, -thick / 2)
    return out


def bands(piece, us, metal, bolts, v=(0.02, 0.98), n=6, size=0.04):
    """Iron strips riveted over a plate."""
    out = Geo()
    for u in us:
        out += piece.line([(u, lerp(v[0], v[1], i / 6)) for i in range(7)], lambda t: (0.075, 0.022), metal, 12, 4, 0.01)
        out += piece.rivets([(u, lerp(v[0] + 0.05, v[1] - 0.05, i / (n - 1))) for i in range(n)], size, bolts) .map(lambda x, y, z: (x * 1.02, y, z * 1.04))
    return out


@draft
def railbreaker_a(model):
    """The Juggernaut: a jousting helmet and boiler plate held by big rivets."""
    s = Suit("Railbreaker")
    iron, dark, bolt = worn((0.36, 0.365, 0.37), 0.55, 0.5, 51), worn((0.225, 0.225, 0.235), 0.4, 0.35, 52), worn((0.5, 0.48, 0.44), 0.4, 0.3, 53)
    leather, pad, ringed = worn((0.24, 0.15, 0.1), 0.45), worn((0.07, 0.08, 0.085), 0.3), (0.31, 0.315, 0.32)
    main, trim = frog_helm(iron, dark)
    s.put("Hat", "Head", main, trim)
    front, trim = breast(iron, dark, 0.04, 0.17, 0.03, rivets=13, rivet_color=bolt)
    trim += bands(front, (0.24, 0.76), dark, bolt, (0.12, 0.98)) + front.row(0.94, 15, 0.036, bolt, 0.08, 0.92)
    trim += back(iron, dark)[1] + gorget(dark, bolt, 2) + faulds(iron, dark, 3, -0.46, 0.22, rivets=0)
    for k in range(3):
        trim += Plate(HIPS, (-180, 180), (-0.46 - 0.22 * k, -0.68 - 0.22 * k), 0.07 + 0.012 * (3 - k), 0.04, lambda u, v: 0.03 * v).row(0.45, 20, 0.036, bolt, 0.02, 0.98)
    trim += gear(0.36, 12, 0.09).at(0, 0.36, -0.93).paint(dark)
    trim += (gear(0.52, 14, 0.12).turn(y=180).at(0, 0.32, 0.78)).paint(dark)  # and a bigger one behind
    for sign in (-1, 1):
        trim += chain([(sign * 0.36, 0.6, 0.82), (sign * 0.72, 0.42, 0.88), (sign * 0.98, 0.0, 0.76), (sign * 0.86, -0.42, 0.82)], 12, 0.085, bolt)
    m, t = add(belt(leather, bolt, y=-0.4, tall=0.2, studs=22), pouch(leather, bolt, 48, -0.68, 1.15), pouch(leather, bolt, -48, -0.68, 1.15), side_straps(leather, bolt))
    apron = tabard((0.2, 0.125, 0.085), (0.1, 0.07, 0.05), length=1.55, tear=0.16, seed=12, wide=(0.95, 1.1), border=(0.13, 0.085, 0.06))
    s.put("Body", "Torso", under("Torso", pad) + m + apron, trim + t)
    limbs(s, iron, dark, leather, pad, ringed, shoulder=dict(lames=4, size=1.17, ridge=0.0, step=0.21, low=0.6, rivets=12), elbow=dict(wing=False, size=1.15), arm=dict(ridge=0.0),
          hand=dict(flare=0.09, point=0.0, rivets=16), thigh=dict(lames=2, tall=0.36, ridge=0.0), knee=dict(wing=True, size=1.15), shin=dict(ridge=0.03), foot=dict(sharp=0.0, lames=5, toe=1.0))
    shoulder = Plate(DOME, (-14, 194), (1.295, 0.62), 0.075, 0.06, None, round_top)
    strips = bands(shoulder, (0.26, 0.5, 0.74), dark, bolt, (0.34, 0.97), 4, 0.04)
    s.put("Body", "Arm", None, over(strips.scale(1.136, 1.17, 1.17)))
    s.finish(model)


@draft
def railbreaker_b(model):
    """The Siege Knight: bright tournament steel, a plume, and one shoulder built like a shield."""
    s = Suit("Railbreaker")
    steel, brass = worn((0.42, 0.425, 0.435), 0.55, 0.25, 61), worn((0.5, 0.375, 0.2), 0.45, 0.1, 62)
    leather, pad, ringed = worn((0.21, 0.135, 0.09), 0.4), worn((0.06, 0.09, 0.095), 0.3), (0.4, 0.4, 0.405)
    form, main, trim = sallet(steel, brass)
    socket = lathe([(0.12, -0.06), (0.1, 0.02), (0.06, 0.08), (0.075, 0.14)], 10).at(0, 0.88, 0.1).paint(brass)
    s.put("Hat", "Head", main + plume((0.12, 0.23, 0.245), (0, 0.98, 0.1), 60, 1.35, 3), trim + socket)
    front, trim = breast(steel, brass, 0.14, 0.15, 0.06, flutes=11, nu=46, nv=13, rivets=0)
    trim += plackart(steel, brass, 0.08, 0.36, flutes=7)[1] + back(steel, brass)[1] + gorget(steel, brass) + faulds(steel, brass, 3, -0.5, 0.17, scallop=0.03)
    m, t = add(belt(leather, brass, tall=0.15), side_straps(leather, brass), pouch(leather, brass, 60), dagger(leather, brass))
    around = [(0.5 + 0.24 * math.sin(2 * math.pi * i / 12), 0.42 + 0.155 * math.cos(2 * math.pi * i / 12)) for i in range(13)]
    cog = [(around, 0.03)] + [([(0.5 + 0.24 * math.sin(a), 0.42 + 0.155 * math.cos(a)), (0.5 + 0.35 * math.sin(a), 0.42 + 0.225 * math.cos(a))], 0.05) for a in (2 * math.pi * i / 8 for i in range(8))]
    flag = tabard(TEAL, LINING3, length=1.65, mark=cog, mark_color=worn((0.5, 0.45, 0.34), 0.4), border=(0.36, 0.28, 0.16), seed=15, wide=(0.92, 1.08), tear=0.16)
    s.put("Body", "Torso", under("Torso", pad) + m + flag + mail(HIPS, (-180, 180), (-0.85, -1.2), 84, 6, ringed, -0.01), trim + t)
    s.cape(cape(TEAL, LINING3, seed=17, tear=0.2, folds=7, border=(0.33, 0.26, 0.15), wide=(1.9, 2.8)))
    limbs(s, steel, brass, leather, pad, ringed, elbow=dict(point=0.06, size=1.15), hand=dict(point=0.18), shin=dict(flutes=0), foot=dict(sharp=0.55, spur=True), knee=dict(point=0.06))
    s.put("Body", "Arm", under("Arm", pad) + mail_sleeve(ringed, (0.7, -0.12)))
    s.put("Body", "Arm", None, pauldron(steel, brass, 3, 1.0, ribs=8, nu=36, flange=0.2, rivets=0)[1], side="Right")
    s.put("Body", "Arm", None, pauldron(steel, brass, 2, 1.12, ridge=0.05, flange=0.46, low=0.42, step=0.22, rivets=11)[1], side="Left")
    # The shield on the left shoulder: a grid of straps with a boss on each square.
    guard = Plate(DOME, (4, 150), (1.16, lambda u: 0.02 - 0.16 * peak(0.45, 0.25)(u)), 0.19, 0.06, None, None)
    trim = guard.geo(26, 9, steel) + guard.edges("tblr", 0.036, brass, 30)
    lines = Geo()
    for k in range(5):
        lines += guard.line([(0.0, 0.16 + 0.2 * k), (0.5, 0.2 + 0.2 * k), (1, 0.16 + 0.2 * k)] if k < 4 else [(0, 0.9), (1, 0.9)], 0.018, brass, 22)
        lines += guard.line([(0.1 + 0.2 * k, 0.0), (0.1 + 0.2 * k, 0.5), (0.1 + 0.2 * k, 1.0)], 0.018, brass, 12)
    lines += guard.rivets([(0.1 + 0.2 * i, 0.2 + 0.2 * j) for i in range(5) for j in range(4)], 0.042, brass)
    s.put("Body", "Arm", None, over((trim + lines).scale(1.1, 1.12, 1.12)), side="Left")
    s.finish(model)


@draft
def railbreaker_c(model):
    """The Foundry King: a barred helmet with a crown of teeth, copper and black iron."""
    s = Suit("Railbreaker")
    iron, copper = worn((0.24, 0.245, 0.255), 0.45, 0.15, 71), worn((0.47, 0.285, 0.175), 0.5, 0.0, 72)
    verdigris = lambda x, y, z: mix(copper(x, y, z), (0.2, 0.33, 0.3), smooth((grain(x, y, z, 3.4, 8) - 0.12) / 0.4) * 0.6)
    leather, pad, ringed = worn((0.19, 0.12, 0.085), 0.4), worn((0.06, 0.07, 0.075), 0.3), (0.31, 0.31, 0.315)
    form = Form([(0.84, 0.003, 0.003, 0.03, 2), (0.81, 0.22, 0.25, 0.03, 2), (0.68, 0.48, 0.54, 0.03, 2), (0.42, 0.66, 0.73, 0.01, 2.1), (0.1, 0.72, 0.8, 0, 2.2), (-0.3, 0.72, 0.8, 0, 2.2), (-0.62, 0.7, 0.8, 0, 2.3), (-0.88, 0.78, 0.84, 0, 2.5)])
    skull = Plate(form, (-180, 180), (0.84, 0.3), 0.01, 0.05, lambda u, v: 0.02 * max(0, 1 - min((u * 8) % 1, 1 - (u * 8) % 1) / 0.12) * smooth(v * 3), round_top)
    rear = Plate(form, (50, 310), (0.34, -0.8), 0.01, 0.05)
    trim = skull.geo(64, 8, iron) + rear.geo(30, 6, iron) + rear.edges("lr", 0.05, verdigris, 60) + rear.edges("b", 0.034, verdigris, 34) + rear.row(0.92, 18, 0.028, copper, 0.05, 0.95)
    bars = Plate(form, (-50, 50), (0.34, lambda u: -0.74 - 0.08 * peak(0.5, 0.2)(u)), 0.05, 0.05, lambda u, v: 0.17 * math.sin(math.pi * u) * math.sin(math.pi * min(v * 0.8 + 0.2, 1)))
    for i in range(7):
        u = 0.07 + 0.86 * i / 6
        trim += bars.line([(u, 0.02), (u, 0.5), (u, 0.98)], 0.042, iron, 12, 6)
    trim += bars.edges("tb", 0.05, verdigris, 24)
    for v in (0.4, 0.72):
        trim += bars.line([(0, v), (0.5, v + 0.02), (1, v)], 0.028, verdigris, 18, 5, 0.025) + bars.rivets([(0.07 + 0.86 * i / 6, v + 0.02 * math.sin(math.pi * (0.07 + 0.86 * i / 6))) for i in range(7)], 0.05, copper)
    band = Plate(form, (-180, 180), (0.52, 0.3), 0.05, 0.05)
    trim += band.geo(48, 1, verdigris) + band.edges("tb", 0.03, copper, 48) + band.row(0.5, 20, 0.032, iron, 0.025, 0.975)
    for i in range(10):  # the crown
        a = 36 * i
        p, n = form(a, 0.5, 0.07), form.out(a, 0.3)
        tall = 0.62 if i % 2 == 0 else 0.4
        tooth = plate([(-0.12, 0), (0.12, 0), (0.085, tall * 0.45), (0.0, tall), (-0.085, tall * 0.45)], 0.07, 0.8).bevel(0.012)
        trim += tooth.turn(x=-9).turn(y=-a).at(*p).paint(verdigris)
    s.put("Hat", "Head", void(form, (0.4, -0.75), -0.04), trim)

    front, trim = breast(iron, verdigris, 0.12, 0.14, 0.05, rivets=11, rivet_color=copper)
    trim += plackart(iron, verdigris, 0.08, 0.34)[1] + back(iron, verdigris)[1] + gorget(iron, verdigris) + faulds(iron, verdigris, 4, -0.5, 0.15, rivets=18)
    for sign in (-1, 1):
        trim += gear(0.25, 11, 0.08).turn(z=8 * sign).turn(y=-sign * 14).at(sign * 0.68, 0.66, -0.86).paint(verdigris)
        trim += front.scroll(0.5 + sign * 0.13, 0.42, 0.055, 1.6, copper, 0.02, 1.7, sign, 0 if sign > 0 else math.pi)
    trim += chain([(-0.62, 0.5, -0.94), (-0.3, 0.28, -1.0), (0.0, 0.2, -1.04), (0.3, 0.28, -1.0), (0.62, 0.5, -0.94)], 15, 0.075, copper)
    trim += chain([(-0.66, 0.46, -0.93), (-0.32, 0.12, -0.98), (0.0, 0.02, -1.0), (0.32, 0.12, -0.98), (0.66, 0.46, -0.93)], 17, 0.065, copper)
    m, t = add(belt(leather, copper, tall=0.17, studs=24), pouch(leather, copper, 58), side_straps(leather, copper))
    flag = tabard((0.1, 0.105, 0.11), LINING3, length=1.65, tear=0.3, seed=19, wide=(0.86, 0.98), border=(0.33, 0.2, 0.125), mark=[([(0.5, 0.14), (0.5, 0.78)], 0.045), ([(0.3, 0.2), (0.5, 0.26), (0.7, 0.2)], 0.045)], mark_color=worn((0.42, 0.26, 0.16), 0.4))
    s.put("Body", "Torso", under("Torso", pad) + m + flag + fur((0.105, 0.1, 0.1), 5, 12, around=(46, 314), size=0.95), trim + t)
    s.cape(cape((0.095, 0.11, 0.118), LINING3, seed=19, tear=0.4, folds=6, border=(0.33, 0.2, 0.125), wide=(2.0, 2.95), length=3.3))
    limbs(s, iron, verdigris, leather, pad, ringed, shoulder=dict(lames=5, size=1.06, ridge=0.05, step=0.16, low=0.74, rivets=9), elbow=dict(point=0.08), hand=dict(knuckle=0.06), foot=dict(sharp=0.35), knee=dict(point=0.05))
    s.finish(model)
