"""
Turns a list of what Studio imported into src/shared/GearMeshes.luau.

	python table.py imported.txt ../build/Gear.json ../../src/shared/GearMeshes.luau

imported.txt has a line for each mesh, "M name id size x y z middle x y z", and
for each bone, "B name parent x y z r00,r01,...", all from the pivot of the model.
list_import.luau in this folder prints it. Sets that were not in the export keep the
lines they already have.
"""

import json
import re
import sys

source, listing, out = sys.argv[1:4]
expected = json.load(open(listing))
meshes, bones = {}, {}
for line in open(source, encoding="utf-8"):
    words = line.split()
    if words and words[0] == "M":
        meshes[words[1]] = {"id": words[2], "size": [float(w) for w in words[3:6]], "middle": [float(w) for w in words[6:9]]}
    elif words and words[0] == "B":
        bones[words[1]] = {"parent": words[2], "at": [float(w) for w in words[3:6]] + [float(w) for w in words[6].split(",")]}

problems = [name for name in expected if name not in meshes] + [name for name in meshes if name not in expected]
for name, mesh in meshes.items():
    for key in ("size", "middle"):
        gap = max(abs(a - b) for a, b in zip(mesh[key], expected[name][key]))
        if gap > 0.02:
            problems.append("%s %s is off by %.3f" % (name, key, gap))
print(len(meshes), "meshes,", len(bones), "bones, problems:", problems or "none")

short = lambda values: ", ".join(re.sub(r"^-0$", "0", ("%.4f" % v).rstrip("0").rstrip(".")) for v in values)
lines = [
    "-- Made by assets/blender/table.py from what Studio imported. Do not edit by hand.",
    "-- Each mesh is its asset id, its size, where its middle is from the middle of its",
    "-- limb, and its bones: { name, parent, where it is from the middle of the limb }.",
    "",
    "local vec = Vector3.new",
    "",
    "return {",
]
for name in sorted(meshes):
    mesh = meshes[name]
    lines.append('\t%s = { id = %s, size = vec(%s), at = vec(%s)%s' % (
        name, mesh["id"], short(mesh["size"]), short(mesh["middle"]), ", bones = {" if expected[name]["bones"] else " },"))
    if expected[name]["bones"]:
        for bone in expected[name]["bones"]:
            parent = bones[bone]["parent"]
            lines.append('\t\t{ "%s", %s, CFrame.new(%s) },' % (bone, '"%s"' % parent if parent in bones else "nil", short(bones[bone]["at"])))
        lines.append("\t} },")

# What the last table had of other sets.
new, keep = {name.split("_")[0] for name in expected}, False
for line in open(out, encoding="utf-8").read().split("\n"):
    start = re.match(r"\t([A-Za-z]+)_\w+ = \{", line)
    if start:
        keep = start[1] not in new
    if keep and line != "}" and line:
        lines.append(line)
lines.append("}")
open(out, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
