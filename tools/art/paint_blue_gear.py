"""Paint and material the Blue gear set (boots, glove, staff) in Blender.

Same treatment as the Blue Chest: per-shell procedural materials from one
palette, dashed gold stitching on a tb_seam attribute, smart-projected UVs,
an editable .blend and review renders.

Run with Blender 5.2 --background --factory-startup --python
tools/art/paint_blue_gear.py -- <item> <fbx> <out-dir> <blend-out>
where <item> is boots | glove | staff.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tb_paint_lib as lib  # noqa: E402


# Shell roles, largest component first, as identified from the ID renders.
# `seam` lists the components whose open hems also get stitching; material
# borders are stitched on every component.
SPECS = {
    "boots": {
        "object": "Blue_Boots",
        "roles": ["leather", "wrap", "sole"],
        "expected": [13308, 6916, 5899],
        "seam": [0, 1],
        "views": [("front", 0, 0.0), ("side", 90, 0.0), ("three_quarter", 38, 12.0),
                  ("back", 180, 0.0)],
        "details": [("toe", 30, 0.42), ("cuff", 20, 0.5)],
    },
    "glove": {
        "object": "Blue_Glove",
        "roles": ["leather", "leather_dark", "strap", "cream", "brass",
                  "cream", "brass", "leather_dark", "brass", "brass", "brass"],
        "expected": [9298, 4271, 2454, 2314, 1923, 1312, 1054, 923, 605, 207, 128],
        "seam": [0],
        "views": [("front", 0, 0.0), ("side", 90, 0.0), ("three_quarter", 38, 12.0),
                  ("back", 180, 0.0)],
        "details": [("cuff", 15, 0.5), ("strap", 40, 0.45)],
        "notes": "#04 is the raised closure plate read as a brass medallion; "
                 "#05 is the inner sliver, kept cream so it reads as lining.",
    },
    "staff": {
        "object": "Blue_Staff",
        "roles": ["ribbon", "shaft", "brass", "brass", "brass", "brass", "brass"],
        "expected": [11651, 6897, 328, 292, 288, 286, 286],
        "seam": [0],
        "views": [("front", 0, 0.0), ("three_quarter", 38, 12.0), ("top", 0, 74.0)],
        "details": [("head", 25, 0.45), ("ribbon", 55, 0.6)],
    },
}


def bbox(ob):
    pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def look(cam, target, yaw_deg, pitch_deg, dist):
    yaw = math.radians(yaw_deg)
    pitch = math.radians(pitch_deg)
    direction = Vector((math.sin(yaw) * math.cos(pitch),
                        -math.cos(yaw) * math.cos(pitch),
                        math.sin(pitch)))
    cam.location = target + direction * dist
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()


def build_studio(center, span):
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Studio")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.04, 0.045, 0.055, 1)
    bg.inputs[1].default_value = 1.0

    cam_data = bpy.data.cameras.new("ReviewCam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("ReviewCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    radius = span * 2.2
    for name, offset, energy, size, tint in (
        ("Key", (2.4, -3.4, 3.0), 1100, 2.6, (1.0, 0.97, 0.92)),
        ("Fill", (-3.4, -2.2, 1.2), 380, 3.4, (0.85, 0.9, 1.0)),
        ("Rim", (-0.6, 3.6, 2.4), 800, 2.4, (0.9, 0.95, 1.0)),
        ("Bounce", (0.0, -2.0, -0.6), 120, 3.0, (1.0, 1.0, 1.0)),
    ):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy * max(0.35, span) ** 2
        ld.size = size * max(0.35, span)
        ld.color = tint
        lo = bpy.data.objects.new(name, ld)
        lo.location = center + Vector(offset) * radius
        lo.rotation_euler = ((center - lo.location)
                             .to_track_quat("-Z", "Y").to_euler())
        scene.collection.objects.link(lo)
    return cam


def render_views(ob, out_dir, spec):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 56
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 800
    scene.render.resolution_y = 800
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Punchy"
    except TypeError:
        scene.view_settings.view_transform = "AgX"

    lo, hi = bbox(ob)
    center = (lo + hi) * 0.5
    span = max(hi - lo)
    cam = build_studio(center, span)
    dist = span * 5.0

    for name, yaw, pitch in spec["views"]:
        cam.data.ortho_scale = span * 1.25
        look(cam, center, yaw, pitch, dist)
        scene.render.filepath = os.path.join(out_dir, f"paint_{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"wrote {scene.render.filepath}")

    for name, yaw, scale in spec["details"]:
        cam.data.ortho_scale = span * scale
        look(cam, center, yaw, 10.0, dist)
        scene.render.filepath = os.path.join(out_dir, f"detail_{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"wrote {scene.render.filepath}")


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    item = argv[i + 1]
    fbx = os.path.abspath(argv[i + 2])
    out_dir = os.path.abspath(argv[i + 3])
    blend_out = os.path.abspath(argv[i + 4])
    if item not in SPECS:
        raise SystemExit(f"unknown item {item!r}; pick one of {sorted(SPECS)}")
    spec = SPECS[item]
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(os.path.dirname(blend_out), exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    ob.name = spec["object"]
    ob.data.name = f"{spec['object']}_Mesh"
    me = ob.data

    comps = lib.components(me)
    sizes = [len(c) for c in comps]
    if sizes != spec["expected"]:
        raise SystemExit(f"{item}: component layout changed:\n got {sizes}\n"
                         f" exp {spec['expected']}")
    roles = spec["roles"]
    if len(roles) != len(comps):
        raise SystemExit(f"{item}: {len(roles)} roles for {len(comps)} components")
    print(f"{item}: {len(comps)} components, {sum(sizes)} verts verified")
    for idx, (size, role) in enumerate(zip(sizes, roles)):
        print(f"  #{idx:02d} {size:6d} verts -> {role}")

    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in me.polygons:
        poly.use_smooth = True

    comp_of_vert = {}
    for idx, group in enumerate(comps):
        for v in group:
            comp_of_vert[v] = idx

    # One material per distinct role, in role order, so slots stay comparable.
    me.materials.clear()
    slot_of = {}
    for role in dict.fromkeys(roles):
        slot_of[role] = len(me.materials)
        me.materials.append(lib.build_role(role))
    for poly in me.polygons:
        poly.material_index = slot_of[roles[comp_of_vert[poly.vertices[0]]]]

    seam_verts = lib.compute_seam_mask(me, comp_of_vert, set(spec["seam"]))
    print(f"seam band: {seam_verts} verts masked")

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0025)
    bpy.ops.object.mode_set(mode="OBJECT")
    print(f"uv layers: {[layer.name for layer in me.uv_layers]}")

    bpy.ops.wm.save_as_mainfile(filepath=blend_out)
    print(f"saved {blend_out}")

    render_views(ob, out_dir, spec)


main()
