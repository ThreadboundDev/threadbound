"""Audit the wrist geometry of candidate doll blends and render close-ups.

For each blend: find the doll body mesh, put the rig in rest pose, report wrist
vertices, open boundary edges and loose/non-manifold counts in the wrist band,
then render the left and right wrist from two angles with flat Workbench shading.
Read-only; nothing is saved back into the blends.

Run with Blender 5.2 --background --factory-startup --python
tools/art/audit_doll_wrists.py -- <out-dir> <blend>...
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

WRIST_X = (0.62, 0.82)      # band around the wrist/palm, in metres on the doll
WRIST_Z = 1.30


def pick_doll():
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    named = [o for o in meshes if o.name == "Threadborne_Doll"]
    if named:
        return named[0]
    named = [o for o in meshes if "Doll" in o.name and "Covered" not in o.name]
    if named:
        return max(named, key=lambda o: len(o.data.vertices))
    return max(meshes, key=lambda o: len(o.data.vertices)) if meshes else None


def set_rest():
    for ob in bpy.data.objects:
        if ob.type == "ARMATURE":
            ob.data.pose_position = "REST"
    bpy.context.view_layer.update()


def audit(ob):
    me = ob.data
    pts = [ob.matrix_world @ v.co for v in me.vertices]
    out = []
    for side, sign in (("L", 1), ("R", -1)):
        sel = [i for i, p in enumerate(pts)
               if WRIST_X[0] < sign * p.x < WRIST_X[1] and p.z > WRIST_Z]
        if not sel:
            out.append(f"{side}: no wrist verts")
            continue
        sel_set = set(sel)
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        open_edges = 0
        nonmanifold = 0
        for edge in bm.edges:
            a, b = edge.verts[0].index, edge.verts[1].index
            if a not in sel_set and b not in sel_set:
                continue
            if len(edge.link_faces) == 1:
                open_edges += 1
            elif len(edge.link_faces) > 2:
                nonmanifold += 1
        loose = sum(1 for v in bm.verts if v.index in sel_set and not v.link_edges)
        bm.free()
        groups = {}
        for i in sel[:4000]:
            for g in me.vertices[i].groups:
                name = ob.vertex_groups[g.group].name
                groups[name] = groups.get(name, 0) + 1
        top = sorted(groups.items(), key=lambda kv: -kv[1])[:5]
        out.append(f"{side}: wrist verts={len(sel)} open_edges={open_edges} "
                   f"nonmanifold={nonmanifold} loose={loose} weights={top}")
    return out


def render(ob, out_dir, tag):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.display.shading.curvature_ridge_factor = 1.6
    scene.display.shading.curvature_valley_factor = 1.6
    scene.render.resolution_x = 760
    scene.render.resolution_y = 760
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("AuditWorld")
    scene.world.color = (0.16, 0.16, 0.18)

    if scene.camera is None:
        cam_data = bpy.data.cameras.new("AuditCam")
        cam_data.type = "ORTHO"
        cam = bpy.data.objects.new("AuditCam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
    cam = scene.camera

    for side, sign in (("L", 1), ("R", -1)):
        target = Vector((sign * 0.73, 0.0, 1.50))
        for view, yaw_deg, pitch_deg in (("front", 0.0, 0.0), ("inside", 62.0 * sign, 22.0)):
            yaw = math.radians(yaw_deg)
            pitch = math.radians(pitch_deg)
            direction = Vector((math.sin(yaw) * math.cos(pitch),
                                -math.cos(yaw) * math.cos(pitch),
                                math.sin(pitch)))
            cam.data.ortho_scale = 0.30
            cam.location = target + direction * 2.0
            cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(out_dir, f"{tag}_{side}_{view}.png")
            bpy.ops.render.render(write_still=True)
            print(f"wrote {scene.render.filepath}")


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    out_dir = os.path.abspath(argv[i + 1])
    os.makedirs(out_dir, exist_ok=True)
    for path in argv[i + 2:]:
        blend = os.path.abspath(path)
        tag = os.path.splitext(os.path.basename(blend))[0]
        print(f"\n===== {tag}")
        bpy.ops.wm.open_mainfile(filepath=blend, load_ui=False)
        set_rest()
        ob = pick_doll()
        if ob is None:
            print("  no mesh found")
            continue
        print(f"  mesh={ob.name} verts={len(ob.data.vertices)} "
              f"objects={len(bpy.data.objects)} "
              f"armatures={[o.name for o in bpy.data.objects if o.type == 'ARMATURE']}")
        for line in audit(ob):
            print(f"  {line}")
        render(ob, out_dir, tag)


main()
