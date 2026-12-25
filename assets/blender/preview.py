"""
Pictures of a set on a plain R6 body, to look at before importing anything.

	blender --background --factory-startup --python preview.py -- lantern out.png [view ...]

Views are front, side, back, face, hand, foot, chest and item. The default is front, side, back.
"""

import importlib
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

VIEWS = {  # where the camera is, what it looks at (both from the torso), and how wide it sees
    "front": ((-5.2, 1.6, -9), (0, 0.4, 0), 8.6),
    "side": ((10, 0.8, -2.2), (0, 0.4, 0), 8.6),
    "back": ((5, 2.2, 9), (0, 0.4, 0), 8.6),
    "item": ((-7, 3, -5), (0, 0, -1.6), 7.5),
    "face": ((-1.8, 2.0, -6), (0, 1.7, 0), 3.6),
    "hand": ((5, -0.6, -6), (1.6, -0.5, 0), 3.2),
    "foot": ((4.5, -1.2, -7), (0.2, -2.3, 0), 3.4),
    "chest": ((-2.4, 0.6, -7), (0, 0.2, 0), 4.0),
}
SKIN = {"Main": (0.1, 0.5), "Trim": (0.95, 0.3), "Glow": None}


def material(kind, tint, strength):
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes["Principled BSDF"]
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Col"
    if kind in ("Glow", "Core"):
        multiply = nodes.new("ShaderNodeVectorMath")
        multiply.operation = "MULTIPLY"
        multiply.inputs[1].default_value = tint
        links.new(paint.outputs["Color"], multiply.inputs[0])
        links.new(multiply.outputs[0], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = strength
        shader.inputs["Base Color"].default_value = (0, 0, 0, 1)
    else:
        metallic, rough = SKIN.get(kind, SKIN["Main"])
        links.new(paint.outputs["Color"], shader.inputs["Base Color"])
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Roughness"].default_value = rough
    return m


def linear(rgb):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    source, out, views = args[0], args[1], args[2:] or ["front", "side", "back"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    module = importlib.import_module(source)
    model = kit.Model()
    module.make(model)
    objects = kit.build(model)
    glow = linear(module.GLOW)
    skins = {kind: material(kind, glow, 2.2) for kind in ("Main", "Trim", "Glow", "Core")}
    total = 0
    hidden = os.environ.get("HIDE", "").split(",")  # such as HIDE=Sheath
    for name, obj in objects.items():
        info = model.meshes[name]
        obj.hide_render = info["kind"] in hidden
        offset = kit.to_blender(*(kit.LIMBS[info["limb"]] if info["limb"] else (0, 0, 0)))
        (obj.parent or obj).location = offset
        obj.data.materials.append(skins.get(info["kind"], skins["Trim" if info.get("metal") else "Main"]))
        total += len(obj.data.polygons)
        size = [round(d, 2) for d in obj.dimensions]
        print("MESH %-34s %5d tris  %s" % (name, len(obj.data.polygons), size))
    print("TOTAL", len(objects), "meshes", total, "tris")

    body = bpy.data.materials.new("Body")
    body.use_nodes = True
    body.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.32, 0.3, 0.3, 1)
    body.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
    for limb, geo in ({} if getattr(module, "ALONE", False) else kit.body_boxes()).items():
        geo = geo.scale(0.985)
        mesh = bpy.data.meshes.new(limb)
        mesh.from_pydata([kit.to_blender(*p) for p in geo.p], [], geo.f)
        mesh.materials.append(body)
        obj = bpy.data.objects.new(limb, mesh)
        obj.location = kit.to_blender(*kit.LIMBS[limb])
        bpy.context.scene.collection.objects.link(obj)

    scene = bpy.context.scene
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.18, 0.24, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    for spot, power, size, color in (((-6, 7, -7), 900, 4, (1, 0.94, 0.86)), ((8, 3, -4), 260, 5, (0.7, 0.8, 1)), ((3, 6, 8), 900, 3, (0.75, 0.85, 1))):
        light = bpy.data.lights.new("Light", "AREA")
        light.energy, light.size, light.color = power, size, color
        lamp = bpy.data.objects.new("Light", light)
        lamp.location = kit.to_blender(*spot)
        lamp.rotation_euler = (Vector(kit.to_blender(0, 0, 0)) - lamp.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lamp)

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 700, 760
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 0.35
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    scene.collection.objects.link(camera)
    scene.camera = camera
    files = []
    for view in views:
        eye, goal, width = VIEWS[view]
        camera.location = kit.to_blender(*eye)
        camera.data.ortho_scale = width
        camera.rotation_euler = (Vector(kit.to_blender(*goal)) - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.abspath(out).replace(".png", "_%s.png" % view)
        bpy.ops.render.render(write_still=True)
        files.append(scene.render.filepath)

    # One picture with every view side by side.
    import numpy as np
    strips = []
    for path in files:
        image = bpy.data.images.load(path)
        strips.append(np.array(image.pixels[:]).reshape(image.size[1], image.size[0], 4))
        os.remove(path)
    joined = np.concatenate(strips, axis=1)
    image = bpy.data.images.new("Sheet", joined.shape[1], joined.shape[0])
    image.pixels = joined.ravel()
    image.filepath_raw, image.file_format = os.path.abspath(out), "PNG"
    image.save()
    print("WROTE", out)


main()
