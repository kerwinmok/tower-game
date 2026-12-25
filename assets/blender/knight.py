"""
Plate armour, built the way the real thing is: curved plates that overlap, with
rolled edges, rivets, straps, mail and cloth under them, and worn metal.

A Form is the shape of a limb or a helmet: how wide and deep it is at each height.
Angles go around it, 0 in front, 90 on the character's right, 180 behind. A Plate
is cut out of a Form, and knows where its own edges are.
"""

import math

import numpy as np
from mathutils import Vector, noise

from kit import Geo, mix, rad, smooth, spline, tube

RUST = (0.27, 0.135, 0.07)
VOID = (0.012, 0.011, 0.014)


class detail:
    """How finely things are made: 1 for pictures, about half for the game."""
    k = 1.0


def fine(n, least=4):
    return max(least, round(n * detail.k))


def lerp(a, b, t):
    return a + (b - a) * t


def val(x, t):
    return x(t) if callable(x) else x


def grain(x, y, z, scale, seed=0):
    return noise.noise(Vector((x * scale + seed * 7.13, y * scale + seed, z * scale - seed * 3.31)))


MATTE = 10  # added to the red of paint that should not shine like metal; Suit takes it off again


def worn(color, dirt=0.35, rust=0.0, seed=0, matte=False):
    """Paint with dirt in patches, and rust if there is any."""
    def paint(x, y, z):
        a, b = 0.5 + 0.5 * grain(x, y, z, 2.1, seed), 0.5 + 0.5 * grain(x, y, z, 6.5, seed + 3)
        out = tuple(c * (1 - dirt * (0.6 * a + 0.4 * b)) for c in color)
        if rust:
            out = mix(out, RUST, smooth((grain(x, y, z, 2.7, seed + 9) + 0.12) / 0.5) * rust)
        return (out[0] + MATTE, out[1], out[2]) if matte else out
    return paint


class Form:
    """keys are (y, half width, half depth, z of the middle, power). bulge(a, y) pushes it out."""

    def __init__(self, keys, bulge=None):
        keys = sorted(keys)
        self.y, self.k, self.bulge = np.array([k[0] for k in keys], float), np.array([k[1:] for k in keys], float), bulge
        step = np.diff(self.y)[:, None]
        slope = np.diff(self.k, axis=0) / step
        self.m = np.zeros_like(self.k)
        self.m[0], self.m[-1] = slope[0], slope[-1]
        same = slope[:-1] * slope[1:] > 0
        with np.errstate(divide="ignore", invalid="ignore"):
            self.m[1:-1] = np.where(same, 2 * slope[:-1] * slope[1:] / (slope[:-1] + slope[1:]), 0)

    def size(self, y):
        y = min(max(y, self.y[0]), self.y[-1])
        i = min(max(int(np.searchsorted(self.y, y)) - 1, 0), len(self.y) - 2)
        h = self.y[i + 1] - self.y[i]
        t = (y - self.y[i]) / h
        return ((1 + 2 * t) * (1 - t) ** 2 * self.k[i] + t * (1 - t) ** 2 * h * self.m[i]
                + t * t * (3 - 2 * t) * self.k[i + 1] + t * t * (t - 1) * h * self.m[i + 1])

    def raw(self, a, y):
        w, d, z, p = self.size(y)
        if self.bulge:
            more = self.bulge(a, y)
            w, d = w + more, d + more
        c, s = math.cos(rad(a)), math.sin(rad(a))
        r = (abs(s) ** p + abs(c) ** p) ** (-1 / p)
        return np.array((w * r * s, y, z - d * r * c))

    def out(self, a, y):
        n = np.cross(self.raw(a + 1, y) - self.raw(a - 1, y), self.raw(a, y - 0.006) - self.raw(a, y + 0.006))
        return n / max(np.linalg.norm(n), 1e-9)

    def __call__(self, a, y, push=0):
        return self.raw(a, y) + self.out(a, y) * push if push else self.raw(a, y)


def steps(n, inset):
    """n even steps from 0 to 1, with one more just inside each end, so worn edges stay thin."""
    return [0, inset] + [i / n for i in range(1, n)] + [1 - inset, 1]


class Plate:
    """a and y are (start, end). Each can depend on the other direction, from 0 to 1."""

    def __init__(self, form, a, y, lift=0.03, thick=0.05, bulge=None, ease=None):
        self.form, self.a, self.y, self.lift, self.thick, self.bulge, self.ease = form, a, y, lift, thick, bulge, ease

    def place(self, u, v):
        t = self.ease(v) if self.ease else v
        return lerp(val(self.a[0], v), val(self.a[1], v), u), lerp(val(self.y[0], u), val(self.y[1], u), t)

    def at(self, u, v, push=0):
        a, y = self.place(u, v)
        return self.form(a, y, self.lift + push + (self.bulge(u, v) if self.bulge else 0))

    def out(self, u, v):
        n = np.cross(self.at(u + 0.01, v) - self.at(u - 0.01, v), self.at(u, min(v + 0.01, 1)) - self.at(u, max(v - 0.01, 0)))
        return n / max(np.linalg.norm(n), 1e-9)

    def geo(self, nu, nv, color, back=False, inset=0.035, tint=None):
        nu, nv = fine(nu), fine(nv, 1 if nv < 3 else 3)
        us, vs = steps(nu, inset / max(nu / 12, 1)), steps(nv, inset * 1.6)
        w, h = len(us), len(vs)
        points = [self.at(u, v) for v in vs for u in us]
        faces = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(h - 1) for i in range(w - 1)]
        edge = list(range(w)) + [j * w + w - 1 for j in range(1, h)] + [(h - 1) * w + i for i in range(w - 2, -1, -1)] + [j * w for j in range(h - 2, 0, -1)]
        start = len(points)
        if back:
            points += [self.at(u, v, -self.thick) for v in vs for u in us]
            faces += [tuple(k + start for k in reversed(face)) for face in faces]
            inner = [k + start for k in edge]
        else:  # only the rim: something is under it
            points += [self.at(us[k % w], vs[k // w], -self.thick) for k in edge]
            inner = [start + i for i in range(len(edge))]
        n = len(edge)
        faces += [(edge[(i + 1) % n], edge[i], inner[i], inner[(i + 1) % n]) for i in range(n)]
        out = Geo(points, faces)
        out = out.paint(color)
        if tint:
            out.c = [tuple(c * tint(us[k % w], vs[(k % start) // w]) for c in color) if k < start else color for k, color in enumerate(out.c)]
        return out

    def side(self, name, n=None, push=0.0):
        n = n or 20
        spots = {"t": lambda t: (t, 0), "b": lambda t: (t, 1), "l": lambda t: (0, t), "r": lambda t: (1, t)}[name]
        return [self.at(*spots(i / n), push) for i in range(n + 1)]

    def edges(self, names, r, color, n=20, sides=5):
        """The metal rolled over along some of its sides: t, b, l and r."""
        out = Geo()
        for name in names:
            out += tube(self.side(name, fine(n if name in "tb" else max(n // 3, 5))), r, sides)
        return out.paint(color)

    def rivets(self, spots, size, color):
        out = Geo()
        for u, v in spots:
            out += rivet(self.at(u, v), self.out(u, v), size)
        return out.paint(color)

    def row(self, v, n, size, color, start=0.05, end=0.95):
        return self.rivets([(lerp(start, end, i / max(n - 1, 1)), v) for i in range(n)], size, color)

    def line(self, spots, r, color, n=16, sides=4, push=0.0, is_smooth=True):
        """Raised work along a path of (u, v)."""
        path = spline([(u, v, 0) for u, v in spots], fine(n)) if is_smooth else [(u, v, 0) for u, v in spots]
        size = r if not callable(r) else r
        return tube([self.at(min(max(p[0], 0), 1), min(max(p[1], 0), 1), push) for p in path], size, sides).paint(color)

    def scroll(self, u, v, size, turns, color, r=0.016, ratio=1.0, flip=1, start=0.0, n=22):
        """A curl of engraving."""
        spots = []
        for i in range(n + 1):
            t = i / n
            a = start + turns * 2 * math.pi * t * flip
            spots.append((u + size * (1 - t * 0.86) * math.cos(a), v + size * ratio * (1 - t * 0.86) * math.sin(a)))
        return self.line(spots, lambda t: r * (1 - 0.45 * t), color, n, 4, is_smooth=False)


def face_along(geo, normal):
    """Turns something that points up so it points along normal."""
    m = np.array(Vector((0, 1, 0)).rotation_difference(Vector(normal)).to_matrix())
    return geo.map(lambda *p: m @ np.array(p))


def rivet(point, normal, size, sides=6):
    points = []
    for r, h in ((1, -0.3), (0.86, 0.45)):
        points += [(size * r * math.cos(2 * math.pi * i / sides), size * h, size * r * math.sin(2 * math.pi * i / sides)) for i in range(sides)]
    points.append((0, size * 0.72, 0))
    faces = [(i, i + sides, (i + 1) % sides + sides, (i + 1) % sides) for i in range(sides)] + [(i + sides, 2 * sides, (i + 1) % sides + sides) for i in range(sides)]
    return face_along(Geo(points, faces), normal).at(*point)


def spikes_on(piece, spots, size, length, color, droop=0.0, sides=6):
    out = Geo()
    for u, v in spots:
        p, n = piece.at(u, v), piece.out(u, v)
        n = n + np.array((0, -droop, 0))
        n /= np.linalg.norm(n)
        out += tube([p - n * 0.03, p + n * length * 0.12, p + n * length * 0.16, p + n * length], lambda t: size * (1.35 if t < 0.4 else (1.0 if t < 0.7 else 0.0)), sides)
    return out.paint(color)


def mail(form, a, y, nu, nv, color, lift=0.02):
    """Rows of rings: every other point is raised and bright."""
    piece = Plate(form, a, y, lift, 0.03)
    points, colors = [], []
    for j in range(nv + 1):
        for i in range(nu + 1):
            on = (i + j) % 2
            points.append(piece.at(i / nu, j / nv, 0.018 if on else -0.006))
            k = (0.86 if on else 0.36) * (0.9 + 0.2 * grain(i * 0.37, j * 0.41, 0, 1))
            colors.append(tuple(c * k for c in color))
    w = nu + 1
    faces = []
    for j in range(nv):
        for i in range(nu):
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)
            faces += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if (i + j) % 2 else [(q[0], q[1], q[3]), (q[1], q[2], q[3])]
    start = len(points)  # a hem, so it has some thickness
    points += [piece.at(i / nu, 1, -0.05) for i in range(w)]
    colors += [tuple(c * 0.25 for c in color)] * w
    faces += [(nv * w + i, start + i, start + i + 1, nv * w + i + 1) for i in range(nu)]
    return Geo(points, faces, colors=colors)


def buckle(point, normal, size, metal, turn=0):
    ring = [(-1, 0, -0.8), (1, 0, -0.8), (1, 0, 0.8), (-1, 0, 0.8)]
    out = tube([(x * size, 0.02, z * size) for x, _, z in ring], size * 0.24, 4, up=(0, 1, 0), closed=True)
    out += tube([(-size, 0.035, 0), (size * 0.9, 0.035, 0)], size * 0.15, 4)
    return face_along(out.turn(y=turn), normal).at(*point).paint(metal)


def strap(form, y, tall, leather, metal, a=(-180, 180), lift=0.05, buckles=(0,), n=28, slope=0.0, studs=0):
    """A leather belt around a form, with buckles at some angles."""
    band = Plate(form, a, (lambda u: y + tall / 2 + slope * (u - 0.5), lambda u: y - tall / 2 + slope * (u - 0.5)), lift, 0.04)
    main, trim = band.geo(n, 1, leather, inset=0.02), Geo()
    for angle in buckles:
        u = (angle - a[0]) / (a[1] - a[0])
        trim += buckle(band.at(u, 0.5, 0.01), band.out(u, 0.5), tall * 0.62, metal)
    if studs:
        trim += band.row(0.5, studs, 0.022, metal)
    return main, trim


def chain(path, count, size, color):
    """Links along a path, every other one turned."""
    path = spline(path, count)
    out = Geo()
    for i in range(count):
        middle, along = (path[i] + path[i + 1]) / 2, path[i + 1] - path[i]
        length = np.linalg.norm(along)
        loop = [(size * 0.55 * math.cos(2 * math.pi * k / 8), length * 0.68 * math.sin(2 * math.pi * k / 8), 0) for k in range(8)]
        link = tube(loop, size * 0.2, 4, up=(0, 0, 1), closed=True).turn(y=90 * (i % 2) + 20)
        out += face_along(link, along / length).at(*middle)
    return out.paint(color)


def cloth(fn, nu, nv, color, inside, thick=0.03):
    """fn(u, v) is a point. Both sides can be seen."""
    grid = np.array([[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float)
    normal = np.cross(np.gradient(grid, axis=1), np.gradient(grid, axis=0))
    normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-9)
    w = nu + 1
    points = [grid[j, i] for j in range(nv + 1) for i in range(w)]
    start = len(points)
    points += [grid[j, i] - normal[j, i] * thick for j in range(nv + 1) for i in range(w)]
    faces = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
    faces += [tuple(k + start for k in reversed(face)) for face in faces]
    edge = list(range(w)) + [j * w + nu for j in range(1, nv + 1)] + [nv * w + i for i in range(nu - 1, -1, -1)] + [j * w for j in range(nv - 1, 0, -1)]
    faces += [(edge[(k + 1) % len(edge)], edge[k], edge[k] + start, edge[(k + 1) % len(edge)] + start) for k in range(len(edge))]
    colors = [color(i / nu, j / nv) for j in range(nv + 1) for i in range(w)] + [inside(i / nu, j / nv) if callable(inside) else inside for j in range(nv + 1) for i in range(w)]
    return Geo(points, faces, colors=colors)


def torn(u, seed, deep):
    """How far a ragged hem is eaten away."""
    a = abs(noise.noise(Vector((u * 9 + seed, seed * 2.1, 0)))) + 0.55 * abs(noise.noise(Vector((u * 27 + seed, 5, seed))))
    return deep * min(a * 1.5, 1)


def cape(color, inside, top=0.98, length=3.2, wide=(1.85, 2.75), folds=6, tear=0.35, seed=0, back=0.7, border=None, swing=0.42, clear_by=0.2):
    def at(u, v):
        x = (u - 0.5) * lerp(wide[0], wide[1], v)
        y = top - (length - torn(u, seed, tear)) * v
        fold = (0.03 + 0.085 * v) * math.sin((u + 0.03 * math.sin(v * 4)) * math.pi * 2 * folds + seed)
        clear = clear_by * smooth(v * 9)  # out over the shoulder blades
        return (x, y, back + clear + (swing - 0.12) * smooth(v * 1.3) + fold - 0.1 * (2 * u - 1) ** 2 * (1 - 0.6 * v))

    def paint(u, v):
        fold = 0.72 + 0.36 * (0.5 + 0.5 * math.sin((u + 0.03 * math.sin(v * 4)) * math.pi * 2 * folds + seed))
        c = mix(color, tuple(k * 0.35 for k in color), smooth((v - 0.55) / 0.45) * 0.8)
        if border and (v > 0.87 or min(u, 1 - u) < 0.05):
            c = mix(border, tuple(k * 0.4 for k in border), smooth((v - 0.5) / 0.5) * 0.6)
        return tuple(k * fold * (1 + 0.22 * grain(u * 5, v * 7, 0, 1, seed)) for k in c)
    return cloth(lambda u, v: at(1 - u, v), fine(42), fine(18), lambda u, v: paint(1 - u, v), inside)  # painted on the side that faces back


def tabard(color, inside, top=-0.62, length=1.55, wide=(0.78, 0.95), z=-0.84, tear=0.25, seed=0, border=None, mark=(), sway=-0.12, mark_color=None):
    """Hangs from the belt. mark is a list of (path of (u, v), width) sewn on as a crest."""
    def at(u, v):
        fold = 0.03 * math.sin(u * math.pi * 5 + seed) * (0.3 + v)
        return ((u - 0.5) * lerp(wide[0], wide[1], v), top - (length - torn(u, seed, tear)) * v, z + sway * smooth(v) + fold)

    def paint(u, v):
        c = mix(color, tuple(k * 0.35 for k in color), smooth((v - 0.5) / 0.5) * 0.75)
        if border and (min(u, 1 - u) < 0.08):
            c = border
        return tuple(k * (0.82 + 0.25 * math.sin(u * math.pi * 5 + seed) + 0.2 * grain(u * 4, v * 6, 1, 1, seed)) for k in c)
    out = cloth(at, 24, 14, paint, inside)
    for spots, width in mark:
        out += stitched(at, spots, width, mark_color or worn((0.6, 0.56, 0.48), 0.5))
    return out


def stitched(at, spots, wide, color, n=14, thick=0.02):
    """A strip of cloth sewn on another. at(u, v) is the cloth, spots a path on it."""
    path = [at(u, v) for u, v, _ in spline([(u, v, 0) for u, v in spots], n)]
    return tube([(x, y, z - 0.02) for x, y, z in path], (wide, thick), 4, up=(0, 0, 1), square=True).paint(color)


def fur(color, rows=4, seed=0, around=(0, 360), size=1.0, y=1.16, w=0.72, d=0.62):
    """A mantle of thick fur on the shoulders."""
    out = Geo()
    for row in range(rows):
        n = 46 + 9 * row
        for i in range(n):
            t = (i + 0.5 * (row % 2)) / n
            j, k = noise.noise(Vector((i * 1.7, row * 3.1, seed))), noise.noise(Vector((i * 2.9, row * 1.3, seed + 7)))
            a = rad(lerp(around[0], around[1], t) + 7 * k)
            reach = 0.2 * row
            base = np.array(((w + reach * 1.15) * math.sin(a), y - 0.07 * row - 0.05 * row * row * 0.3, -(d + reach * 0.62) * math.cos(a)))
            side = np.array((math.cos(a), 0, math.sin(a))) * 0.12 * k * size
            go = np.array((math.sin(a) * 0.24, -0.2 - 0.05 * row, -math.cos(a) * 0.2)) * size * (1 + 0.6 * j)
            bend = np.array((math.sin(a) * 0.05, 0.08, -math.cos(a) * 0.05)) * size
            shade = 0.55 + 0.75 * abs(j) + 0.1 * row
            tuft = tube([base - go * 0.3, base + go * 0.35 + bend, base + go * 0.8 + bend * 0.7 + side * 0.6, base + go * 1.15 + side], lambda q: 0.085 * size * (1 - q ** 1.6 * 0.96), 4, color=tuple(c * shade for c in color))
            tuft.c = [tuple(c * (1.0 if index < 8 else 1.18) for c in point) for index, point in enumerate(tuft.c)]
            out += tuft
    return out


def horn(path, size, color, tip, rings=0, n=26, sides=8):
    """A horn that narrows to a point. rings adds the ridges of a ram's."""
    def r(t):
        ripple = 1 + (0.1 * math.sin(t * rings * 2 * math.pi) if rings else 0) * (1 - t)
        return size * (1 - t) ** 0.75 * ripple
    points = spline(path, n)
    out = tube(points, r, sides)
    count = len(points)
    out.c = [tuple(c * (0.8 + 0.2 * math.sin(min(k // sides, count - 1) / count * (rings or 5) * 2 * math.pi)) for c in mix(color, tip, smooth(min(k // sides, count - 1) / count * 1.2))) for k in range(len(out.p))]
    return out


def plume(color, start=(0, 0.8, 0.0), n=46, length=1.5, seed=0, spread=0.16, lift=0.42):
    """Horsehair from the top of a helmet that falls down the back."""
    out = Geo()
    for i in range(n):
        j, k = noise.noise(Vector((i * 2.3, seed, 0))), noise.noise(Vector((i * 1.1, 4, seed)))
        side = spread * (2 * ((i * 0.618) % 1) - 1)
        long = length * (0.75 + 0.35 * abs(j) + 0.2 * k)
        path = [(start[0] + side * 0.25, start[1] - 0.04, start[2]), (start[0] + side * 0.8, start[1] + lift * (0.8 + 0.3 * j), start[2] + 0.22 * long),
                (start[0] + side * 1.7, start[1] + lift * 0.5 - 0.1 * long, start[2] + 0.5 * long), (start[0] + side * 2.3, start[1] - 0.55 * long, start[2] + 0.62 * long + 0.1 * k)]
        out += tube(spline(path, 7), lambda t: 0.04 * (1 - 0.8 * t), 3, color=tuple(c * (0.6 + 0.7 * abs(k + 0.3 * j)) for c in color))
    return out
