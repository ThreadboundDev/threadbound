"""Silhouette survey of a Tripo gear export's connected components.

Prints, per connected component, vertex count, world bounding box, centroid and
two ASCII occupancy maps (front x/z and side y/z) framed to that component, so
parts can be identified from shape rather than colour. Read-only.

Run with Blender 5.2 --background --factory-startup --python
tools/art/survey_gear_parts.py -- <fbx> [min-verts] [max-parts]
"""

import sys

import bpy

GRID_W, GRID_H = 34, 20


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


def occupancy(points, ax, ay):
    lo_x = min(p[ax] for p in points)
    hi_x = max(p[ax] for p in points)
    lo_y = min(p[ay] for p in points)
    hi_y = max(p[ay] for p in points)
    span_x = max(hi_x - lo_x, 1e-6)
    span_y = max(hi_y - lo_y, 1e-6)
    grid = [[" "] * GRID_W for _ in range(GRID_H)]
    for p in points:
        gx = int((p[ax] - lo_x) / span_x * (GRID_W - 1))
        gy = int((p[ay] - lo_y) / span_y * (GRID_H - 1))
        grid[GRID_H - 1 - gy][gx] = "#"
    return ["  |" + "".join(row) + "|" for row in grid]


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    fbx = argv[i + 1]
    min_verts = int(argv[i + 2]) if len(argv) > i + 2 else 40
    max_parts = int(argv[i + 3]) if len(argv) > i + 3 else 16

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    me = ob.data
    ws = [ob.matrix_world @ v.co for v in me.vertices]
    comps = components(me)

    print(f"object={ob.name!r} verts={len(me.vertices)} polys={len(me.polygons)} "
          f"components={len(comps)}")
    print(f"overall dims={tuple(round(d, 3) for d in ob.dimensions)} "
          f"loc={tuple(round(v, 3) for v in ob.location)}")
    print("component sizes:", [len(c) for c in comps][:40])

    shown = 0
    for idx, group in enumerate(comps):
        if len(group) < min_verts or shown >= max_parts:
            continue
        shown += 1
        pts = [ws[v] for v in group]
        xs = [p.x for p in pts]
        ys = [p.y for p in pts]
        zs = [p.z for p in pts]
        print(f"\n=== #{idx:02d} verts={len(group)} "
              f"x={min(xs):+.3f}..{max(xs):+.3f} y={min(ys):+.3f}..{max(ys):+.3f} "
              f"z={min(zs):+.3f}..{max(zs):+.3f} "
              f"c=({sum(xs)/len(pts):+.3f},{sum(ys)/len(pts):+.3f},{sum(zs)/len(pts):+.3f})")
        print(" front x/z:")
        for line in occupancy(pts, 0, 2):
            print(line)
        print(" side y/z:")
        for line in occupancy(pts, 1, 2):
            print(line)


main()
