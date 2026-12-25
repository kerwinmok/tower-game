"""
Writes every model in this folder to one file for Studio's importer, along with a
list of what should be in it.

	blender --background --factory-startup --python export.py -- ../build [name ...]

Each mesh keeps the middle of its limb at the origin, so they all overlap.
"""

import importlib
import json
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

ALL = ["alley", "lantern", "railbreaker", "extras", "katana"]


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    folder, names = os.path.abspath(args[0]), args[1:] or ALL
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "NONE"
    listing = {}
    for source in names:
        model = kit.Model()
        importlib.import_module(source).make(model)
        for name, obj in kit.build(model, for_studio=True).items():
            info = model.meshes[name]
            points = [(-v.co.x, v.co.z, v.co.y) for v in obj.data.vertices]
            low = [min(p[i] for p in points) for i in range(3)]
            high = [max(p[i] for p in points) for i in range(3)]
            listing[name] = {
                "tris": len(obj.data.polygons), "limb": info["limb"], "kind": info["kind"],
                "size": [round(b - a, 4) for a, b in zip(low, high)],
                "middle": [round((a + b) / 2, 4) for a, b in zip(low, high)],
                "bones": [bone.name for bone in obj.parent.data.bones] if obj.parent else [],
            }
    os.makedirs(folder, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(folder, "Gear.glb"), export_format="GLB", export_yup=True, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False, export_skins=True, export_texcoords=False,
    )
    with open(os.path.join(folder, "Gear.json"), "w") as file:
        json.dump(listing, file, indent="\t")
    print("WROTE", len(listing), "meshes", sum(m["tris"] for m in listing.values()), "tris")


main()
