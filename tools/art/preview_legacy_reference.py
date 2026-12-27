"""Non-destructive Reference fitting study for Threadbound_Base_Armor_Fit.blend.
Set OUTFIT_REVIEW_DIR to an external scratch directory for a temporary GLB.
"""
import os
from pathlib import Path
import sys

import bpy
import bmesh


def smooth(t):
    t = max(0., min(1., t))
    return t*t*(3.-2.*t)


def sections(mesh):
    # The unrigged reference includes the older head, hands and joint pieces.
    # Use connected islands, guarding against a different source revision.
    parents = list(range(len(mesh.vertices)))

    def root(i):
        while i != parents[i]:
            parents[i] = parents[parents[i]]
            i = parents[i]
        return i

    for edge in mesh.edges:
        i, j = map(root, edge.vertices)
        parents[i] = j
    islands = {}
    for i in range(len(parents)):
        islands.setdefault(root(i), []).append(i)
    ordered = sorted(islands.values(), key=len, reverse=True)
    selected = [ordered[i] for i in (0, 1, 8, 10, 12)]
    assert list(map(len, selected)) == [4657, 4253, 530, 375, 374]
    return selected


def fit(obj):
    groups = {}
    keep = set()
    for section, indices in enumerate(sections(obj.data)):
        keep.update(indices)
        for i in indices:
            v = obj.data.vertices[i].co
            x, y, z = v
            a = abs(x)
            side = "L" if x > 0 else "R"
            v.z += .94
            if section == 1:
                # Align the sleeves with the new upper-arm sockets. Keep the
                # outer cowl clear of the doll's neck as the head turns.
                sleeve = smooth((a-.155)/.115)*smooth((.665-z)/.083)
                v.z += .023*sleeve - .019*smooth((z-.56)/.15)
                v.y = y*1.10 - .013*sleeve
                v.x *= 1.025
                spine = smooth((1.352-v.z)/.137)*(1-sleeve)*.4
                weights = {"chest": 1-sleeve-spine, "spine": spine, "upper_arm."+side: sleeve}
            elif section == 0:
                # Follow the thigh on each side of the split panels, blend into
                # the shin at the actual knee, and tuck the ankle under the boot.
                v.z += .016*smooth((z+.23)/.34)
                lower = smooth((.96-v.z)/.20)
                v.y = y*(1.06+.09*lower) - .012 - .016*lower
                v.x *= 1.045
                leg = smooth((1.112-v.z)/.187)
                left = smooth((x+.042)/.084)
                shin = smooth((.735-v.z)/.137)
                weights = {"pelvis": 1-leg, "thigh.L": leg*(1-shin)*left,
                           "thigh.R": leg*(1-shin)*(1-left), "shin."+side: shin}
            else:
                # Belt and pouch remain rigid around the pelvis.
                v.z += .014
                v.x *= 1.055
                v.y = y*1.13-.01
                spine = .32*smooth((v.z-1.10)/.14)
                weights = {"pelvis": 1-spine, "spine": spine}
            for name, weight in weights.items():
                if weight < .00001:
                    continue
                if name not in groups:
                    assert rig.data.bones.get(name)
                    groups[name] = obj.vertex_groups.new(name=name)
                groups[name].add([i], weight, "REPLACE")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    # Height was applied in mesh space before skinning.
    obj.location = (0, 0, 0)
    obj.parent = rig
    obj.modifiers.new("Doll", "ARMATURE").object = rig


source = Path(bpy.data.filepath)
assert source.name == "Threadbound_Base_Armor_Fit.blend"
reference = source.parents[1]/"Gear-FBX-Handoff/Blender/Threadborne_Gear_Fitting.blend"
layer = bpy.context.scene.view_layers["A - Original pieces"]
bpy.context.window.view_layer = layer
rig = bpy.data.objects["Threadborne_Rig"]
original = bpy.data.objects["A - Original pieces, unified outfit"]
with bpy.data.libraries.load(str(reference), link=False) as (available, request):
    request.objects = ["Base_LegacyOutfit_Reference"]
obj = request.objects[0]
assert obj and not obj.vertex_groups
original.users_collection[0].objects.link(obj)
original.hide_set(True, view_layer=layer)
original.hide_render = True
obj.hide_viewport = False
obj.hide_render = False
fit(obj)
bpy.context.view_layer.update()
if bpy.app.background:
    out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
    assert out.is_dir() and not out.is_relative_to(Path(__file__).resolve().parents[2])
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import export_base_outfit_b as exporter
    bpy.context.window.view_layer = layer
    exporter.LAYER = layer
    exporter.export_item(rig.data, [obj], out/"reference.glb")
