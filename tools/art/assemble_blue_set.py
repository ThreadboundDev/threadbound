"""Gather the painted Blue set and the character master into one fitting scene.

Opens `ArtSource/Player/Blender/Threadbound_Character_Master.blend` — the approved
wooden character, with its corrected wrist joints, rigid finger sections, one rig
and the whole action library — strips the sword, shield and mount props, then
appends the painted chest, boots, glove and staff in a row beside her, each in its
own collection. Nothing is fitted, parented or skinned.

Run with Blender 5.2 --background --python
tools/art/assemble_blue_set.py -- <out-blend>
"""

import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

# The character master: the approved body and rig, and the only base body gear sets
# should be fitted against. 17,338-vert doll plus 48 rigid finger sections on a
# 62-bone rig, rest pose at the standard height.
#
# Not used, and why:
# - Threadborne_Doll_GameReady.blend / Threadbound_Base_Armor_Fit.blend: the forearm
#   ends in an open ragged edge under the palm and the joint is not seated; that is
#   the "broken wrist" look.
# - FeedbackReview2026_11_07/Shared_Hands_Repair.blend: welded, but it is the
#   maker's hand repair on a 44,082-vert body at a different height, not the
#   character.
# - Threadborne_Doll_Modular.blend: hip band and hands stripped into Doll_Covered_*
#   meshes, so it is a partial body, not a mannequin.
MASTER = os.path.join(ROOT, "ArtSource/Player/Blender/Threadbound_Character_Master.blend")
KEEP_BODY = ("Threadborne_Doll", "Threadborne_Rig")
KEEP_COLLECTIONS = ("Rigid wooden finger sections", "Aligned carved stitches")
PARTS = [
    ("BlueChest", "LocalOnly/Equipment/BlueChest/Blue_Chest_Painted.blend", "Blue_Chest"),
    ("BlueBoots", "LocalOnly/Equipment/BlueBoots/Blue_Boots_Painted.blend", "Blue_Boots"),
    ("BlueGloves", "LocalOnly/Equipment/BlueGloves/Blue_Glove_Painted.blend", "Blue_Glove"),
    ("BlueStaff", "LocalOnly/Equipment/BlueStaff/Blue_Staff_Painted.blend", "Blue_Staff"),
]


def append_objects(blend_path, names):
    path = os.path.abspath(blend_path)
    if not os.path.isfile(path):
        raise SystemExit(f"missing blend: {path}")
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        available = set(src.objects)
        missing = [n for n in names if n not in available]
        if missing:
            raise SystemExit(f"{os.path.basename(path)}: missing objects {missing}")
        dst.objects = [n for n in names]
    scene = bpy.context.scene
    loaded = [ob for ob in dst.objects if ob is not None]
    for ob in loaded:
        if ob.name not in scene.collection.objects:
            scene.collection.objects.link(ob)
    return loaded


def open_master(path):
    """Open the character master and delete everything that is not the body itself."""
    path = os.path.abspath(path)
    if not os.path.isfile(path):
        raise SystemExit(f"missing blend: {path}")
    bpy.ops.wm.open_mainfile(filepath=path, load_ui=False)

    keep = set(KEEP_BODY) | {ob.name for ob in bpy.data.objects if ob.name in KEEP_BODY}
    for coll_name in KEEP_COLLECTIONS:
        coll = bpy.data.collections.get(coll_name)
        if coll is None:
            raise SystemExit(f"{os.path.basename(path)}: missing collection {coll_name!r}")
        keep |= {ob.name for ob in coll.objects}
    for ob in bpy.data.objects:
        if ob.parent and ob.parent.name in KEEP_BODY:
            keep.add(ob.name)

    dropped = []
    for ob in list(bpy.data.objects):
        if ob.name not in keep:
            dropped.append(ob.name)
            bpy.data.objects.remove(ob, do_unlink=True)
    print(f"kept {len(keep)} objects, dropped {len(dropped)} "
          f"(e.g. {dropped[:6]}{' ...' if len(dropped) > 6 else ''})")

    for coll in list(bpy.data.collections):
        if coll.name not in KEEP_COLLECTIONS:
            bpy.data.collections.remove(coll)

    arm = bpy.data.objects["Threadborne_Rig"]
    arm.data.pose_position = "REST"     # fitting pose; the action stays in the file
    bpy.context.view_layer.update()

    doll = bpy.data.objects["Threadborne_Doll"]
    fingers = bpy.data.collections[KEEP_COLLECTIONS[0]].objects
    print(f"doll: {len(doll.data.vertices)} verts, {len(fingers)} finger sections, "
          f"rig {arm.name} {len(arm.data.bones)} bones at rest, "
          f"actions {len(bpy.data.actions)}")
    return doll, arm


def world_bbox(ob):
    bpy.context.view_layer.update()   # location edits do not refresh matrix_world by themselves
    pts = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def body_bbox(arm, doll):
    """Bbox over the doll and every finger part, not just the torso mesh."""
    pts = []
    bpy.context.view_layer.update()
    members = [doll] + list(bpy.data.collections[KEEP_COLLECTIONS[0]].objects)
    for ob in members:
        if ob.type != "MESH":
            continue
        for v in ob.data.vertices:
            pts.append(ob.matrix_world @ v.co)
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def group_center(ob, name):
    group = ob.vertex_groups.get(name)
    if group is None:
        return None
    pts = []
    for v in ob.data.vertices:
        for g in v.groups:
            if g.group == group.index and g.weight > 0.5:
                pts.append(ob.matrix_world @ v.co)
                break
    if not pts:
        return None
    return sum(pts, Vector()) / len(pts)


def move_to(ob, target):
    """Shift an object so the centre of its world bbox lands on `target`."""
    lo, hi = world_bbox(ob)
    ob.location += Vector(target) - (lo + hi) * 0.5
    bpy.context.view_layer.update()


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    out_blend = os.path.abspath(argv[i + 1])
    os.makedirs(os.path.dirname(out_blend), exist_ok=True)

    doll, arm = open_master(MASTER)
    scene = bpy.context.scene   # open_mainfile replaces the scene datablock

    lo, hi = body_bbox(arm, doll)
    print(f"body bbox x {lo.x:.3f}..{hi.x:.3f} z {lo.z:.3f}..{hi.z:.3f} "
          f"(height {hi.z - lo.z:.3f} m)")

    cursor_x = hi.x + 0.30
    mid_z = (lo.z + hi.z) * 0.5
    placed = []
    for folder, blend, object_name in PARTS:
        loaded = append_objects(os.path.join(ROOT, blend), [object_name])
        ob = loaded[0]
        lo_p, hi_p = world_bbox(ob)
        move_to(ob, (cursor_x + (hi_p.x - lo_p.x) * 0.5, 0.0, mid_z))
        cursor_x += (hi_p.x - lo_p.x) + 0.30
        collection = bpy.data.collections.new(folder)
        scene.collection.children.link(collection)
        for coll in list(ob.users_collection):
            coll.objects.unlink(ob)
        collection.objects.link(ob)
        placed.append(ob)
        print(f"{folder}: {ob.name} verts={len(ob.data.vertices)} "
              f"dims={tuple(round(v, 3) for v in ob.dimensions)} "
              f"materials={[m.name if m else None for m in ob.data.materials]}")

    scene.world = bpy.data.worlds.new("AssemblyStudio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.05, 0.055, 0.065, 1)
    bg.inputs[1].default_value = 1.0

    every = [doll] + list(bpy.data.collections[KEEP_COLLECTIONS[0]].objects) + placed
    los = [world_bbox(ob)[0] for ob in every if ob.type == "MESH"]
    his = [world_bbox(ob)[1] for ob in every if ob.type == "MESH"]
    lo_s = Vector((min(p.x for p in los), min(p.y for p in los), min(p.z for p in los)))
    hi_s = Vector((max(p.x for p in his), max(p.y for p in his), max(p.z for p in his)))
    center = (lo_s + hi_s) * 0.5
    span = max(hi_s - lo_s)
    print(f"scene bbox {tuple(round(v, 2) for v in lo_s)}..{tuple(round(v, 2) for v in hi_s)}")

    for name, offset, energy, size in (
        ("Key", (1.6, -2.4, 2.1), 900, 2.2),
        ("Fill", (-2.4, -1.8, 0.9), 320, 3.0),
        ("Rim", (-0.4, 2.6, 1.8), 700, 2.0),
    ):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy * max(0.5, span) ** 2
        ld.size = size * max(0.5, span)
        lo_l = bpy.data.objects.new(name, ld)
        lo_l.location = center + Vector(offset) * span
        lo_l.rotation_euler = ((center - lo_l.location).to_track_quat("-Z", "Y").to_euler())
        scene.collection.objects.link(lo_l)

    cam_data = bpy.data.cameras.new("AssemblyCam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("AssemblyCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    bpy.ops.wm.save_as_mainfile(filepath=out_blend)
    print(f"saved {out_blend}")

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 750
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Punchy"
    except TypeError:
        scene.view_settings.view_transform = "AgX"

    out_dir = os.path.dirname(out_blend)
    for name, yaw_deg in (("assembly_front", 0.0), ("assembly_three_quarter", 32.0)):
        yaw = math.radians(yaw_deg)
        direction = Vector((math.sin(yaw), -math.cos(yaw), 0.18)).normalized()
        cam.data.ortho_scale = span * 1.08
        cam.location = center + direction * span * 4.0
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(out_dir, f"{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"wrote {scene.render.filepath}")

    # Wrist close-ups, aimed at the hand bone groups so they land on the joint itself.
    scene.render.resolution_x = 760
    scene.render.resolution_y = 760
    for side, group in (("L", "hand.L"), ("R", "hand.R")):
        target = group_center(doll, group)
        if target is None:
            print(f"  no {group} weights; skipping the wrist close-up")
            continue
        sign = 1 if side == "L" else -1
        print(f"wrist {side} target {tuple(round(v, 3) for v in target)}")
        for view, yaw_deg, pitch_deg in (("front", 0.0, 0.0), ("inside", 62.0 * sign, 22.0)):
            yaw = math.radians(yaw_deg)
            pitch = math.radians(pitch_deg)
            direction = Vector((math.sin(yaw) * math.cos(pitch),
                                -math.cos(yaw) * math.cos(pitch),
                                math.sin(pitch)))
            cam.data.ortho_scale = 0.34
            cam.location = target + direction * 2.0
            cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(out_dir, f"wrist_{side}_{view}.png")
            bpy.ops.render.render(write_still=True)
            print(f"wrote {scene.render.filepath}")


main()
