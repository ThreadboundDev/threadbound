"""Gather the painted Blue set and the wooden mannequin into one Blender scene.

Appends the current modular wooden doll (mesh + rig) and the painted chest,
boots, glove and staff, each in its own collection, laid out in a row beside the
doll so they can be fitted by hand. Nothing is fitted, parented or skinned.

Run with Blender 5.2 --background --factory-startup --python
tools/art/assemble_blue_set.py -- <out-blend>
"""

import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

# The fixed base body: the November 7 shared-hands repair, which is the source the
# fitted Base/Blue gear blends take their doll from. It is the naked wooden body with
# welded wrists (zero non-manifold edges there), 44,082 verts on a 62-bone rig at rest.
#
# Not used, and why:
# - Threadborne_Doll_GameReady.blend: full body but the wrists are unwelded (10 left /
#   23 right non-manifold edges; palm and fingers float as separate capsules).
# - Threadborne_Doll_Modular.blend: hip band and hands stripped into Doll_Covered_*
#   meshes, so it is a partial body, not a mannequin.
MANNEQUIN = os.path.join(ROOT, "LocalOnly/Equipment/FeedbackReview2026_11_07/Shared_Hands_Repair.blend")
MANNEQUIN_SKIP = ("Threadborne_Sword", "Threadborne_Shield_Combined_Test", "Icosphere")
MANNEQUIN_SKIP_PREFIX = ("Base_Grapple_Braided_Strand",)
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


def append_mannequin(path):
    """Append only the doll body and its rig, never the sword/shield props."""
    path = os.path.abspath(path)
    if not os.path.isfile(path):
        raise SystemExit(f"missing blend: {path}")
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        wanted = [n for n in src.objects
                  if n not in MANNEQUIN_SKIP
                  and not n.startswith(MANNEQUIN_SKIP_PREFIX)]
        dst.objects = wanted
    scene = bpy.context.scene
    loaded = [ob for ob in dst.objects if ob is not None]
    keep = [ob for ob in loaded
            if ob.type == "ARMATURE" or ob.name.startswith("Threadborne_Doll")]
    for ob in loaded:
        if ob not in keep:
            print(f"  dropping mannequin prop {ob.name}")
            bpy.data.objects.remove(ob, do_unlink=True)
    for ob in keep:
        if ob.name not in scene.collection.objects:
            scene.collection.objects.link(ob)
    return keep


def world_bbox(ob):
    bpy.context.view_layer.update()   # location edits do not refresh matrix_world by themselves
    pts = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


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

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    # Wooden mannequin: the live modular body and its rig, nothing else.
    doll = append_mannequin(MANNEQUIN)
    doll_mesh = next(ob for ob in doll if ob.type == "MESH")
    print(f"mannequin loads: {[(ob.type, ob.name) for ob in doll]}")
    # The source blend keeps the doll in a pose; fitting needs the rest body.
    for ob in doll:
        if ob.type == "ARMATURE":
            ob.data.pose_position = "REST"
    bpy.context.view_layer.update()
    print(f"mannequin: {doll_mesh.name} verts={len(doll_mesh.data.vertices)} "
          f"materials={[m.name if m else None for m in doll_mesh.data.materials]}")
    lo, hi = world_bbox(doll_mesh)
    print(f"mannequin bbox z {lo.z:.3f}..{hi.z:.3f}")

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
              f"materials={[m.name if m else None for m in ob.data.materials]}")

    scene.world = bpy.data.worlds.new("AssemblyStudio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.05, 0.055, 0.065, 1)
    bg.inputs[1].default_value = 1.0

    every = [doll_mesh] + placed
    los = [world_bbox(ob)[0] for ob in every]
    his = [world_bbox(ob)[1] for ob in every]
    lo = Vector((min(p.x for p in los), min(p.y for p in los), min(p.z for p in los)))
    hi = Vector((max(p.x for p in his), max(p.y for p in his), max(p.z for p in his)))
    center = (lo + hi) * 0.5
    span = max(hi - lo)
    print(f"scene bbox {tuple(round(v, 2) for v in lo)}..{tuple(round(v, 2) for v in hi)}")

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

    # Wrist close-ups, so the joint the mannequin was chosen for can be checked.
    scene.render.resolution_x = 760
    scene.render.resolution_y = 760
    wrist_z = (lo.z + hi.z) * 0.5
    for side, sign in (("L", 1), ("R", -1)):
        target = doll_mesh.matrix_world @ Vector((sign * 0.73, 0.0, 1.50))
        for view, yaw_deg, pitch_deg in (("front", 0.0, 0.0), ("inside", 62.0 * sign, 22.0)):
            yaw = math.radians(yaw_deg)
            pitch = math.radians(pitch_deg)
            direction = Vector((math.sin(yaw) * math.cos(pitch),
                                -math.cos(yaw) * math.cos(pitch),
                                math.sin(pitch)))
            cam.data.ortho_scale = 0.30
            cam.location = target + direction * 2.0
            cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(out_dir, f"wrist_{side}_{view}.png")
            bpy.ops.render.render(write_still=True)
            print(f"wrote {scene.render.filepath}")


main()
