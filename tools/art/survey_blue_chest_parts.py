"""Text silhouette survey of the Blue Chest's connected components.

For each component print an ASCII front (x/z) occupancy map plus depth stats,
so parts can be identified without relying on colour alone. Read-only.

Run with Blender 5.2 --background --factory-startup --python
tools/art/survey_blue_chest_parts.py -- <fbx> [min-verts]
"""

import sys

import bpy


W, H = 44, 30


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
        comps.append(set(group))
    comps.sort(key=len, reverse=True)
    return comps


def main() -> None:
    argv = sys.argv
    fbx = argv[argv.index("--") + 1]
    min_verts = int(argv[argv.index("--") + 2]) if len(argv) > argv.index("--") + 2 else 100

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    me = ob.data
    ws = [ob.matrix_world @ v.co for v in me.vertices]

    x0, x1 = -0.36, 0.36
    z0, z1 = 0.0, 1.0
    comps = components(me)
    for idx, group in enumerate(comps):
        if len(group) < min_verts:
            continue
        pts = [ws[v] for v in group]
        grid = [[" "] * W for _ in range(H)]
        for p in pts:
            gx = int((p.x - x0) / (x1 - x0) * (W - 1))
            gz = int((p.z - z0) / (z1 - z0) * (H - 1))
            if 0 <= gx < W and 0 <= gz < H:
                grid[H - 1 - gz][gx] = "#"
        print(f"\n=== #{idx:02d} verts={len(group)} "
              f"x={min(p.x for p in pts):+.3f}..{max(p.x for p in pts):+.3f} "
              f"y={min(p.y for p in pts):+.3f}..{max(p.y for p in pts):+.3f} "
              f"z={min(p.z for p in pts):.3f}..{max(p.z for p in pts):.3f} "
              f"cx={sum(p.x for p in pts)/len(pts):+.3f} cz={sum(p.z for p in pts)/len(pts):.3f}")
        for row in grid:
            print("  |" + "".join(row) + "|")


main()
