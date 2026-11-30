"""Render a Tripo gear export with one flat colour per connected component.

Three orientations of the same mesh side by side, plus a printed legend, so
parts can be identified by shape. Read-only: imports, renders, never saves.

Run with Blender 5.2 --background --factory-startup --python
tools/art/id_render_gear.py -- <fbx> <out-png>
"""

import math
import os
import sys

import bpy
from mathutils import Vector


# Distinct, readable hues for flat Workbench shading.
HUES = [
    (0.92, 0.26, 0.20), (0.20, 0.55, 0.92), (0.95, 0.78, 0.18),
    (0.28, 0.80, 0.42), (0.75, 0.32, 0.86), (0.20, 0.82, 0.82),
    (0.95, 0.50, 0.16), (0.62, 0.62, 0.70), (0.86, 0.20, 0.52),
    (0.45, 0.86, 0.30), (0.36, 0.36, 0.85), (0.90, 0.90, 0.30),
    (0.50, 0.90, 0.90), (0.80, 0.60, 0.95), (0.30, 0.60, 0.40),
    (0.70, 0.45, 0.30),
]
NAMES = [
    "red", "blue", "yellow", "green", "purple", "cyan", "orange", "grey",
    "pink", "lime", "indigo", "olive", "aqua", "lavender", "forest", "brown",
]


def components(me):
    adj = {i: set() for i in range(len(me.vertices))}
    for e in me.edges:
        a, b = e.vertices
        adj[a].add(b)
        adj[b].add(a)
    seen = set()
    comps = []
    for start in range(len(me.vertices)):
        if start in seen:
            continue
        stack = [start]
        seen.add(start)
        group = []
        while stack:
            v = stack.pop()
            group.append(v)
            for nb in adj[v]:
                if nb not in seen:
                    seen.add(nb)
                    stack.append(nb)
        comps.append(group)
    comps.sort(key=len, reverse=True)
    return comps


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    fbx = os.path.abspath(argv[i + 1])
    out_png = os.path.abspath(argv[i + 2])

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    me = ob.data
    comps = components(me)

    comp_of_vert = {}
    for idx, group in enumerate(comps):
        for v in group:
            comp_of_vert[v] = idx

    colors = [HUES[k % len(HUES)] for k in range(len(comps))]
    attr = me.color_attributes.new(name="part_id", type="FLOAT_COLOR", domain="CORNER")
    for poly in me.polygons:
        c = colors[comp_of_vert[poly.vertices[0]]]
        for li in poly.loop_indices:
            attr.data[li].color = (c[0], c[1], c[2], 1.0)

    print(f"components={len(comps)} verts={len(me.vertices)}")
    for idx, group in enumerate(comps):
        pts = [me.vertices[v].co for v in group]
        xs = [p.x for p in pts]
        ys = [p.y for p in pts]
        zs = [p.z for p in pts]
        name = NAMES[idx % len(NAMES)]
        print(f"#{idx:02d} {name:9s} verts={len(group):6d} "
              f"x={min(xs):+.3f}..{max(xs):+.3f} y={min(ys):+.3f}..{max(ys):+.3f} "
              f"z={min(zs):+.3f}..{max(zs):+.3f}")

    # Three orientations of the same mesh, laid out side by side.
    span = max(ob.dimensions)
    copies = []
    for k, (label, rot_z) in enumerate((("front", 0.0), ("side", math.pi / 2), ("q34", math.radians(38)))):
        dup = ob.copy()
        dup.data = ob.data.copy()
        dup.name = f"view_{label}"
        dup.rotation_euler = (0.0, 0.0, rot_z)
        dup.location = (k * span * 1.15, 0.0, 0.0)
        bpy.context.scene.collection.objects.link(dup)
        copies.append(dup)
    ob.hide_render = True
    ob.hide_viewport = True

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_object_outline = False
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 800
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("IdWorld")
    scene.world.color = (0.12, 0.12, 0.14)

    cam_data = bpy.data.cameras.new("IdCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = span * 3.6
    cam = bpy.data.objects.new("IdCam", cam_data)
    cam.location = (span * 1.15, -6.0, span * 0.5)
    cam.rotation_euler = (math.radians(90), 0.0, 0.0)
    scene.collection.objects.link(cam)
    scene.camera = cam

    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"wrote {out_png}")


main()
