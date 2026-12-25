"""
Tools for shaping gear out of code, used by the other scripts in this folder.

Everything is measured in studs from the middle of the limb it is worn on, with
Roblox's directions: x to the character's right, y up, z backwards (so the face
looks along -z). An R6 arm or leg is 1 x 2 x 1, the torso 2 x 2 x 1 and the head
about 1.2 across.

A Geo is a bag of points, faces and one colour for each point. Shapes are made,
moved, mirrored and added together, and a Model collects them as named meshes.
"""

import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

LIMBS = {  # where each limb is, from the middle of the torso
    "Head": (0, 1.5, 0), "Torso": (0, 0, 0),
    "Left Arm": (-1.5, 0, 0), "Right Arm": (1.5, 0, 0),
    "Left Leg": (-0.5, -2, 0), "Right Leg": (0.5, -2, 0),
}


def rad(degrees):
    return degrees * math.pi / 180


def mix(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def smooth(t):
    t = min(max(t, 0), 1)
    return t * t * (3 - 2 * t)


def bump(x, width):
    """1 in the middle, falling off to 0 over about two widths."""
    return math.exp(-((x / width) ** 2))


class Geo:
    def __init__(self, points=(), faces=(), color=(1, 1, 1), colors=None):
        self.p = [np.array(point, float) for point in points]
        self.f = [tuple(face) for face in faces]
        self.c = list(colors) if colors else [tuple(color)] * len(self.p)

    def __add__(self, other):
        out = Geo()
        start = len(self.p)
        out.p = self.p + other.p
        out.f = self.f + [tuple(i + start for i in face) for face in other.f]
        out.c = self.c + other.c
        return out

    def map(self, fn):
        out = Geo()
        out.p, out.f, out.c = [np.array(fn(*point), float) for point in self.p], list(self.f), list(self.c)
        return out

    def turn(self, x=0, y=0, z=0):
        """Degrees around each axis, x first."""
        m = np.array(Matrix.Rotation(rad(z), 3, "Z") @ Matrix.Rotation(rad(y), 3, "Y") @ Matrix.Rotation(rad(x), 3, "X"))
        return self.map(lambda *point: m @ np.array(point))

    def at(self, x=0, y=0, z=0):
        return self.map(lambda a, b, c: (a + x, b + y, c + z))

    def scale(self, x, y=None, z=None):
        y, z = x if y is None else y, x if z is None else z
        return self.map(lambda a, b, c: (a * x, b * y, c * z))

    def mirror(self):
        out = self.map(lambda x, y, z: (-x, y, z))
        out.f = [tuple(reversed(face)) for face in out.f]
        return out

    def both(self):
        return self + self.mirror()

    def paint(self, color):
        """color is one colour, or a function of a point that returns one."""
        out = self.map(lambda *point: point)
        out.c = [tuple(color(*point)) if callable(color) else tuple(color) for point in out.p]
        return out

    def shade(self, fn):
        out = self.map(lambda *point: point)
        out.c = [tuple(channel * fn(*point) for channel in color) for point, color in zip(self.p, self.c)]
        return out

    def bevel(self, width=0.025, segments=1, angle=32):
        """Rounds the hard edges, so they catch the light."""
        bm, layer = self.to_bmesh()
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > rad(angle)]
        bmesh.ops.bevel(bm, geom=edges, offset=width, offset_type="OFFSET", segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
        out = Geo()
        bm.verts.index_update()
        for v in bm.verts:
            out.p.append(np.array(v.co))
            out.c.append(tuple(v[layer][:3]))
        out.f = [tuple(v.index for v in face.verts) for face in bm.faces]
        bm.free()
        return out

    def to_bmesh(self):
        bm = bmesh.new()
        layer = bm.verts.layers.float_color.new("c")
        verts = []
        for point, color in zip(self.p, self.c):
            v = bm.verts.new(point)
            v[layer] = (*color, 1)
            verts.append(v)
        for face in self.f:
            if len(set(face)) >= 3:
                try:
                    bm.faces.new([verts[i] for i in face])
                except ValueError:
                    pass  # the same face twice
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0004)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm, layer


def join(items):
    out = Geo()
    for item in items:
        out = out + item
    return out


# Shapes --------------------------------------------------------------------------

def box(w, h, d, top=(1, 1), shift=(0, 0), color=(1, 1, 1)):
    """top scales the upper face, shift moves it (x, z)."""
    points = []
    for y, (sx, sz), (mx, mz) in ((-h / 2, (1, 1), (0, 0)), (h / 2, top, shift)):
        for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            points.append((x * w / 2 * sx + mx, y, z * d / 2 * sz + mz))
    return Geo(points, [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)], color)


def plate(outline, depth, front=1.0, color=(1, 1, 1)):
    """A flat shape in x and y, depth thick. front shrinks its -z side."""
    n = len(outline)
    cx, cy = sum(p[0] for p in outline) / n, sum(p[1] for p in outline) / n
    points = [(cx + (x - cx) * front, cy + (y - cy) * front, -depth / 2) for x, y in outline] + [(x, y, depth / 2) for x, y in outline]
    return Geo(points, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], color)


def hull(points, color=(1, 1, 1)):
    """The tightest solid around some points. Good for hard, angular armour."""
    bm = bmesh.new()
    for point in points:
        bm.verts.new(point)
    made = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({v for v in made["geom_interior"] + made["geom_unused"] if isinstance(v, bmesh.types.BMVert)}), context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=rad(3), verts=bm.verts, edges=bm.edges)
    bm.verts.index_update()
    out = Geo([tuple(v.co) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces], color)
    bm.free()
    return out


def ring(w, d, y, n=24, power=4, x=0, z=0):
    """A flat loop, from a circle (power 2) to nearly a rectangle (power 8)."""
    points = []
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        c, s = math.cos(a), math.sin(a)
        r = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
        points.append((x + w * c * r, y, z + d * s * r))
    return points


def loft(rings, caps=(True, True), color=(1, 1, 1)):
    """Skins over a pile of loops that all have the same number of points."""
    n = len(rings[0])
    points = [point for loop in rings for point in loop]
    faces = []
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    if caps[0]:
        faces.append(tuple(range(n)))
    if caps[1]:
        faces.append(tuple(range(len(points) - 1, len(points) - n - 1, -1)))
    return Geo(points, faces, color)


def lathe(profile, n=16, color=(1, 1, 1)):
    """Spins (radius, height) pairs around the y axis."""
    return loft([[(r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)) for i in range(n)]
                 for r, y in ((max(r, 0.0005), y) for r, y in profile)], color=color)


def sheet(fn, nu, nv, thick=0.0, color=(1, 1, 1), inside=None):
    """
    A surface: fn(u, v) gives a point for u and v from 0 to 1. With a thickness
    it gets a second skin on the inner side, in the colour called inside.
    """
    grid = np.array([[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float)
    across, down = np.gradient(grid, axis=1), np.gradient(grid, axis=0)
    normal = np.cross(across, down)
    normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-9)
    w = nu + 1
    points = [grid[j, i] for j in range(nv + 1) for i in range(w)]
    faces = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
    colors = [color(i / nu, j / nv) if callable(color) else color for j in range(nv + 1) for i in range(w)]
    if thick:
        start = len(points)
        points += [grid[j, i] + normal[j, i] * thick for j in range(nv + 1) for i in range(w)]
        colors += [inside or color for color in colors]
        faces += [tuple(k + start for k in reversed(face)) for face in faces]
        edge = [i for i in range(w)] + [j * w + nu for j in range(1, nv + 1)] + [nv * w + i for i in range(nu - 1, -1, -1)] + [j * w for j in range(nv - 1, 0, -1)]
        faces += [(edge[k], edge[(k + 1) % len(edge)], edge[(k + 1) % len(edge)] + start, edge[k] + start) for k in range(len(edge))]
    return Geo(points, faces, colors=colors)


def spline(points, n):
    """A smooth path through some points, as n + 1 of its own."""
    p = [np.array(point, float) for point in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for k in range(n + 1):
        t = k / n * (len(p) - 3)
        i = min(int(t), len(p) - 4)
        t -= i
        a, b, c, d = p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def tube(path, size, sides=6, up=(0, 0, 1), closed=False, color=(1, 1, 1), square=False):
    """
    Follows a path. size is a radius, or a function of 0 to 1 that returns one or
    (across, along up). up is the direction the flat side of an oval one faces.
    """
    path = [np.array(point, float) for point in path]
    n, up = len(path), np.array(up, float)
    rings = []
    for k in range(n):
        along = path[(k + 1) % n] - path[k - 1] if closed else path[min(k + 1, n - 1)] - path[max(k - 1, 0)]
        along /= max(np.linalg.norm(along), 1e-9)
        side = np.cross(up, along)
        if np.linalg.norm(side) < 1e-4:
            side = np.cross((1, 0, 0), along)
        side /= np.linalg.norm(side)
        top = np.cross(along, side)
        r = size(k / max(n - 1, 1)) if callable(size) else size
        a, b = r if isinstance(r, tuple) else (r, r)
        a, b = max(a, 0.0006), max(b, 0.0006)
        turn = math.pi / sides if square else 0
        rings.append([path[k] + side * a * math.cos(2 * math.pi * i / sides + turn) + top * b * math.sin(2 * math.pi * i / sides + turn) for i in range(sides)])
    if closed:
        return loft(rings + [rings[0]], caps=(False, False), color=color)
    return loft(rings, color=color)


def rope(path, radius, twists, sides=5, closed=False, color=(1, 1, 1), strands=2):
    path = [np.array(point, float) for point in path]
    n = len(path)
    out = Geo()
    for strand in range(strands):
        points = []
        for k in range(n):
            along = path[(k + 1) % n] - path[k - 1] if closed else path[min(k + 1, n - 1)] - path[max(k - 1, 0)]
            along /= max(np.linalg.norm(along), 1e-9)
            side = np.cross((0, 1, 0), along)
            if np.linalg.norm(side) < 0.05:
                side = np.cross((1, 0, 0), along)
            side /= np.linalg.norm(side)
            top = np.cross(along, side)
            a = 2 * math.pi * (twists * k / (n if closed else n - 1) + strand / strands)
            points.append(path[k] + (side * math.cos(a) + top * math.sin(a)) * radius * 0.55)
        out += tube(points, radius * 0.62, sides, closed=closed, color=color)
    return out


def spike(base, tip, radius, sides=5, color=(1, 1, 1)):
    return tube([base, tip], lambda t: radius * (1 - t), sides, color=color)


def gem(size, height, sides=4, color=(1, 1, 1)):
    return lathe([(0, -height / 2), (size, 0), (0, height / 2)], sides, color)


# Collecting ----------------------------------------------------------------------

class Model:
    """
    Meshes by name, such as "Lantern_Hat_Head_Main". kind is the last word: Main is
    painted cloth, leather and lacquer; Trim is metal; Glow lights up; anything
    else moves by itself.
    """

    def __init__(self):
        self.meshes = {}  # name -> dict

    def add(self, item, limb, kind, geo, bones=None, soft=35, limit=1500):
        """
        limb can be None for something that is not worn. limit is the most triangles.
        item is set and slot, such as "Lantern_Hat". bones is a list of chains, each
        (name, points down the chain, fn(x, y, z) giving how much it moves a point).
        """
        name = "_".join((item, (limb or "Loose").replace(" ", ""), kind))
        if name in self.meshes:
            self.meshes[name]["geo"] = self.meshes[name]["geo"] + geo
        else:
            self.meshes[name] = {"limb": limb, "kind": kind, "item": item, "geo": geo, "bones": bones, "soft": soft, "limit": limit}

    def add_both(self, item, limb, kind, geo, bones=None):
        """limb is Arm or Leg. geo is for the right one, and is mirrored for the left."""
        self.add(item, "Right " + limb, kind, geo, bones)
        self.add(item, "Left " + limb, kind, geo.mirror(), bones)


def body_boxes():
    out = {}
    for limb in LIMBS:
        if limb == "Head":
            out[limb] = lathe([(0.02, -0.6), (0.5, -0.6), (0.6, -0.48), (0.6, 0.48), (0.5, 0.6), (0.02, 0.6)], 20)
        else:
            out[limb] = box(2 if limb == "Torso" else 1, 2, 1)
    return out


def occlusion(mesh, tree, reach=0.55, rays=40):
    """How open each point is to the light, from 0 to 1."""
    directions = []
    for i in range(rays):
        z = 1 - (i + 0.5) / rays
        r, a = math.sqrt(1 - z * z), i * 2.399963
        directions.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    out = []
    for v in mesh.vertices:
        normal = v.normal
        turn = Vector((0, 0, 1)).rotation_difference(normal).to_matrix()
        start, blocked = v.co + normal * 0.012, 0.0
        for d in directions:
            _, _, _, distance = tree.ray_cast(start, turn @ d, reach)
            if distance is not None:
                blocked += 1 - distance / reach
        out.append(1 - blocked / rays)
    return out


def outward(mesh):
    """How sharply each point sticks out, from -1 in a crease to 1 on a hard corner."""
    sides = {}
    for face in mesh.polygons:
        for key in face.edge_keys:
            sides.setdefault(key, []).append(face)
    out = [0.0] * len(mesh.vertices)
    for (a, b), faces in sides.items():
        if len(faces) != 2:
            continue
        one, two = faces
        turn = one.normal.angle(two.normal, 0) / (math.pi / 2)
        if (two.center - one.center).dot(one.normal) > 0:
            turn = -turn
        for v in (a, b):
            if abs(turn) > abs(out[v]):
                out[v] = turn
    return out


def to_blender(x, y, z):
    return (-x, z, y)  # Studio's importer turns models half way round


def build(model, bevel_shadow=0.72, for_studio=False, wear=0.0):
    """
    Makes the Blender objects, with soft shadows painted into the colours. wear is
    how much the paint and the dirt are rubbed off metal corners. Studio
    shows an imported file's colours without converting them from linear light, so
    those are written the way it reads them.
    """
    solids = body_boxes()
    objects = {}
    for name, info in model.meshes.items():
        # What casts shadows on it: itself, its limb, and the rest of the item there.
        points, faces = [], []
        for geo in ([solids[info["limb"]]] if info["limb"] else []) + [m["geo"] for m in model.meshes.values() if m["limb"] == info["limb"] and m["item"] == info["item"] and not m["bones"]]:
            start = len(points)
            points += [Vector(to_blender(*p)) for p in geo.p]
            faces += [tuple(i + start for i in f) for f in geo.f]
        tree = BVHTree.FromPolygons(points, faces)

        bm, layer = info["geo"].to_bmesh()
        for v in bm.verts:
            v.co = to_blender(*v.co)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if len(mesh.polygons) > info["limit"]:  # removes the points that matter least
            thinner = obj.modifiers.new("Decimate", "DECIMATE")
            thinner.ratio, thinner.use_collapse_triangulate = info["limit"] / len(mesh.polygons), True
            bpy.context.view_layer.update()
            thin = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
            obj.modifiers.clear()
            obj.data = thin
            bpy.data.meshes.remove(mesh)
            thin.name = name
            mesh = thin
        mesh.validate()
        tints = [tuple(item.color[:3]) for item in mesh.attributes["c"].data]
        mesh.attributes.remove(mesh.attributes["c"])
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=rad(info["soft"]))
        light = [1] * len(mesh.vertices) if info["kind"] in ("Glow", "Core") else occlusion(mesh, tree)
        rub = [0] * len(mesh.vertices)
        if wear and info["kind"] in ("Trim", "Shell"):
            rub = [wear * smooth((sharp - 0.3) / 0.6) for sharp in outward(mesh)]
        colors = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for loop in mesh.loops:
            amount = 1 - bevel_shadow * (1 - light[loop.vertex_index])
            bare = rub[loop.vertex_index]
            color = (*(min(max((c + bare * (0.16 + 0.55 * c)) * amount, 0), 1) for c in tints[loop.vertex_index]), 1)
            if for_studio:
                colors.data[loop.index].color = color
            else:
                colors.data[loop.index].color_srgb = color
        mesh.color_attributes.active_color = colors
        mesh.color_attributes.render_color_index = 0

        if info["bones"]:
            rig_up(obj, info["bones"])
        objects[name] = obj
    return objects


def rig_up(obj, chains):
    """Gives a mesh chains of bones, so cloth can bend."""
    armature = bpy.data.armatures.new(obj.name + "Rig")
    rig = bpy.data.objects.new(obj.name + "Rig", armature)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, path, _ in chains:
        last = None
        for i in range(len(path) - 1):
            bone = armature.edit_bones.new("%s%s%d" % (obj.name.replace("_", ""), name, i + 1))
            bone.head, bone.tail, bone.parent = to_blender(*path[i]), to_blender(*path[i + 1]), last
            last = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {bone.name: obj.vertex_groups.new(name=bone.name) for bone in armature.bones}
    for v in obj.data.vertices:
        point = np.array((-v.co.x, v.co.z, v.co.y))
        weights = {}
        for name, path, share in chains:
            amount = share(*point)
            if amount <= 0:
                continue
            path = [np.array(p, float) for p in path]
            best, along = 1e9, 0.0
            for i in range(len(path) - 1):  # the nearest place on the chain
                step = path[i + 1] - path[i]
                t = float(np.clip(np.dot(point - path[i], step) / np.dot(step, step), 0, 1))
                gap = np.linalg.norm(point - path[i] - step * t)
                if gap < best - 1e-6:
                    best, along = gap, i + t
            spot = float(np.clip(along - 0.5, 0, len(path) - 2))  # bones pull hardest half way down
            low = int(min(spot, len(path) - 2))
            high = min(low + 1, len(path) - 2)
            for index, part in ((low, 1 - (spot - low)), (high, spot - low)):
                key = "%s%s%d" % (obj.name.replace("_", ""), name, index + 1)
                weights[key] = weights.get(key, 0) + part * amount
        total = sum(weights.values())
        for key, value in weights.items():
            if value > 0.001:
                groups[key].add([v.index], value / total, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Armature", "ARMATURE").object = rig
