"""
Pictures of the armour drafts.

	blender --background --factory-startup --python draft.py -- <draft> out.png [view ...]

Views are front, bust and back. They are stacked in one picture. For quick looks,
set SCALE=50 (percent) and SAMPLES=12 in the environment.
"""

import math
import os
import sys
import time

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

SIZE = (900, 1000)
VIEWS = {  # where the camera is, what it looks at, how wide it sees
    "front": ((-4.6, 1.5, -10), (0, -0.22, 0), 6.9),
    "bust": ((-3.6, 2.2, -8), (0, 0.95, 0), 3.7),
    "back": ((5.6, 2.2, 9), (0, -0.22, 0), 6.9),
    "side": ((10, 1.0, -1.5), (0, -0.22, 0), 6.9),
    "hand": ((6, -0.4, -7), (1.5, -0.4, 0), 2.6),
    "foot": ((4.5, -1.0, -7), (0.2, -2.1, 0), 3.0),
}
TALL = {"lantern": ((0, 0.2, 0), 7.7)}  # sets with high horns need more room
POSE = {  # degrees around x, y and z at the joint
    "Right Arm": (6, 0, 9), "Left Arm": (-4, 0, -9), "Right Leg": (-5, 0, 3.5), "Left Leg": (7, 0, -3.5), "Head": (0, 8, 0),
}


def skin(name, metallic, rough, bump):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes["Principled BSDF"]
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Col"
    links.new(paint.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Metallic"].default_value = metallic
    place = nodes.new("ShaderNodeTexCoord")
    fine = nodes.new("ShaderNodeTexNoise")
    fine.inputs["Scale"].default_value, fine.inputs["Detail"].default_value = (9 if metallic else 26), 8
    links.new(place.outputs["Object"], fine.inputs["Vector"])
    span = nodes.new("ShaderNodeMapRange")
    span.inputs["To Min"].default_value, span.inputs["To Max"].default_value = rough - 0.13, rough + 0.16
    links.new(fine.outputs["Fac"], span.inputs["Value"])
    links.new(span.outputs["Result"], shader.inputs["Roughness"])
    dents = nodes.new("ShaderNodeBump")
    dents.inputs["Strength"].default_value, dents.inputs["Distance"].default_value = bump, 0.02
    links.new(fine.outputs["Fac"], dents.inputs["Height"])
    links.new(dents.outputs["Normal"], shader.inputs["Normal"])
    return m


def joint(limb):
    x, y, z = kit.LIMBS[limb]
    return {"Arm": (x, 0.7, 0), "Leg": (x, -1, 0)}.get(limb.split()[-1], (x, y - 0.6 if limb == "Head" else y, z))


def pose(obj, limb):
    """Stands the limb in place, turned a little so it does not look like a toy."""
    pivot = Vector(kit.to_blender(*joint(limb)))
    x, y, z = POSE.get(limb, (0, 0, 0))
    turn = Euler((math.radians(-x), math.radians(z), math.radians(y))).to_matrix().to_4x4()
    obj.matrix_world = Matrix.Translation(pivot) @ turn @ Matrix.Translation(-pivot) @ Matrix.Translation(Vector(kit.to_blender(*kit.LIMBS[limb])))


def use_graphics_card(scene):
    """Cycles on the graphics card if there is one it knows, else on the processor."""
    settings = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"):
        try:
            settings.compute_device_type = kind
        except TypeError:
            continue
        settings.get_devices()
        found = [device for device in settings.devices if device.type == kind]
        if found:
            for device in settings.devices:
                device.use = device.type == kind
            scene.cycles.device = "GPU"
            return kind
    return "CPU"


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    name, out, views = args[0], os.path.abspath(args[1]), args[2:] or ["front", "bust", "back"]
    began = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import drafts
    import tactical_drafts
    model = kit.Model()
    {**drafts.ALL, **tactical_drafts.ALL}[name](model)
    objects = kit.build(model, 0.8, wear=0.5)
    skins = {"Trim": skin("Trim", 0.7, 0.55, 0.3), "Main": skin("Main", 0.0, 0.82, 0.35), "Shell": skin("Shell", 0.22, 0.64, 0.3), "Visor": skin("Visor", 0.8, 0.26, 0.0)}
    total = 0
    for each, obj in objects.items():
        info = model.meshes[each]
        pose(obj, info["limb"])
        obj.data.materials.append(skins.get(info["kind"], skins["Main"]))
        total += len(obj.data.polygons)
        if os.environ.get("LIST"):
            print("MESH %-40s %5d" % (each, len(obj.data.polygons)))
    print("TOTAL", name, len(objects), "meshes", total, "tris")

    body = bpy.data.materials.new("Body")
    body.use_nodes = True
    body.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.018, 0.02, 1)
    for limb, geo in kit.body_boxes().items():
        mesh = bpy.data.meshes.new(limb)
        mesh.from_pydata([kit.to_blender(*p) for p in geo.scale(0.97).p], [], geo.f)
        mesh.materials.append(body)
        obj = bpy.data.objects.new(limb, mesh)
        bpy.context.scene.collection.objects.link(obj)
        pose(obj, limb)

    scene = bpy.context.scene
    floor = bpy.data.meshes.new("Floor")
    floor.from_pydata([(-300, -300, -3.06), (300, -300, -3.06), (300, 300, -3.06), (-300, 300, -3.06)], [], [(0, 1, 2, 3)])
    stone = bpy.data.materials.new("Stone")
    stone.use_nodes = True
    stone.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.048, 0.05, 1)
    stone.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.75
    floor.materials.append(stone)
    scene.collection.objects.link(bpy.data.objects.new("Floor", floor))
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.13, 0.14, 0.165, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0

    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    scene.collection.objects.link(camera)
    scene.camera = camera
    lamps = []
    for spot, power, size, color in (((-6, 6, -6), 950, 3.2, (1, 0.93, 0.84)), ((7, 2, -5), 260, 5, (0.72, 0.82, 1)), ((5, 5, 6), 1000, 2.5, (0.8, 0.88, 1)), ((-6, 4, 6), 650, 2.5, (1, 0.86, 0.7))):
        light = bpy.data.lights.new("Light", "AREA")
        light.energy, light.size, light.color = power, size, color
        lamp = bpy.data.objects.new("Light", light)
        scene.collection.objects.link(lamp)
        lamps.append((lamp, spot))

    scene.render.engine = "CYCLES"
    scene.cycles.samples = int(os.environ.get("SAMPLES", 40))
    scene.cycles.use_denoising = True
    share = int(os.environ.get("SCALE", 100)) / 100
    wide, tall = round(SIZE[0] * share), round(SIZE[1] * share)
    scene.render.resolution_x, scene.render.resolution_y = wide, tall
    print("BUILT", round(time.time() - began, 1), "s, rendering on", use_graphics_card(scene))
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 1.15
    rows = []
    for view in views:
        eye, goal, width = VIEWS[view]
        if view in ("front", "back"):
            goal, width = TALL.get(name.split("_")[0], (goal, width))
        camera.location = kit.to_blender(*eye)
        camera.data.ortho_scale = width * max(1, SIZE[1] / SIZE[0])
        camera.rotation_euler = (Vector(kit.to_blender(*goal)) - camera.location).to_track_quat("-Z", "Y").to_euler()
        flip = -1 if view == "back" else 1  # the main light always comes from the camera's side
        for lamp, (x, y, z) in lamps:
            lamp.location = kit.to_blender(x * flip, y, z * flip)
            lamp.rotation_euler = (Vector((0, 0, 0)) - lamp.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = out + ".tmp.png"
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath, check_existing=False)
        rows.append(np.array(image.pixels[:]).reshape(tall, wide, 4))
        bpy.data.images.remove(image)
        os.remove(scene.render.filepath)
    joined = np.concatenate(rows[::-1], axis=0)
    image = bpy.data.images.new("Sheet", joined.shape[1], joined.shape[0])
    image.pixels.foreach_set(joined.astype(np.float32).ravel())
    image.filepath_raw, image.file_format = out, "PNG"
    image.save()
    print("WROTE", out, round(time.time() - began, 1), "s")


main()
