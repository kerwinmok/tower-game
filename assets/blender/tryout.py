"""
Writes sets as Luau modules, so Studio can show them before anything is uploaded.

	blender --background --factory-startup --python tryout.py -- <folder> <set>

Each mesh is a buffer in base64: how many points and triangles, then the points (three
16-bit numbers from the low to the high corner, and a colour), then the triangles.
Points are doubled wherever an edge is hard, so Studio works out the same shading.
"""

import base64
import importlib
import json
import os
import struct
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

MOST = 180_000  # characters in one module


def pack(obj):
    mesh = obj.data
    spots = [(-v.co.x, v.co.z, v.co.y) for v in mesh.vertices]
    low = [min(p[i] for p in spots) for i in range(3)]
    high = [max(p[i] for p in spots) for i in range(3)]
    colors, index, points, faces = mesh.color_attributes["Col"].data, {}, [], []
    for face in mesh.polygons:
        corners = []
        for loop in face.loop_indices:
            v = mesh.loops[loop].vertex_index
            normal = tuple(round(n, 2) for n in mesh.corner_normals[loop].vector)
            color = tuple(round(min(max(c, 0), 1) * 255) for c in colors[loop].color_srgb[:3])
            key = (v, normal, color)
            if key not in index:
                index[key] = len(points)
                points.append((v, color))
            corners.append(index[key])
        faces.append(corners)
    data = struct.pack("<HH", len(points), len(faces))
    for v, color in points:
        data += struct.pack("<HHH", *(round((spots[v][i] - low[i]) / max(high[i] - low[i], 1e-6) * 65535) for i in range(3))) + bytes(color)
    for corners in faces:
        data += struct.pack("<HHH", *corners)
    return base64.b64encode(data).decode(), [round(b - a, 4) for a, b in zip(low, high)], [round((a + b) / 2, 4) for a, b in zip(low, high)]


def main():
    folder, name = sys.argv[sys.argv.index("--") + 1:][:2]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    model = kit.Model()
    importlib.import_module(name).make(model)
    os.makedirs(folder, exist_ok=True)
    pages, sizes = [[]], {}
    for each, obj in kit.build(model).items():
        text, size, middle = pack(obj)
        sizes[each] = {"size": size, "at": middle, "tris": len(obj.data.polygons)}
        line = '\t%s = "%s",' % (each, text)
        if sum(map(len, pages[-1])) + len(line) > MOST:
            pages.append([])
        pages[-1].append(line)
    for i, lines in enumerate(pages):
        with open(os.path.join(folder, "%s%d.luau" % (name, i + 1)), "w", newline="\n") as file:
            file.write("return {\n" + "\n".join(lines) + "\n}\n")
    with open(os.path.join(folder, name + "Sizes.json"), "w") as file:
        json.dump(sizes, file)
    print("WROTE", name, len(pages), "modules", sum(s["tris"] for s in sizes.values()), "tris")


main()
