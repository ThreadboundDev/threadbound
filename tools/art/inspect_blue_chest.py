"""Inspect the imported Blue Chest FBX and print a survey.

Read-only: imports into an empty scene, reports, never saves.

Run with Blender 5.2 --background --factory-startup --python
tools/art/inspect_blue_chest.py -- <path-to-fbx>
"""

import sys
import os

import bpy


def main() -> None:
    argv = sys.argv
    fbx_path = argv[argv.index("--") + 1] if "--" in argv else None
    if not fbx_path or not os.path.isfile(fbx_path):
        raise SystemExit(f"missing FBX: {fbx_path}")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx_path)

    print("\n=== OBJECTS ===")
    for ob in bpy.data.objects:
        print(f"{ob.type:9s} | {ob.name!r} | parent={ob.parent.name if ob.parent else None}")
        if ob.type == "MESH":
            me = ob.data
            print(f"          verts={len(me.vertices)} polys={len(me.polygons)}")
            print(f"          uv_layers={[l.name for l in me.uv_layers]}")
            print(f"          color_attrs={[a.name for a in me.color_attributes]}")
            print(f"          materials={[m.name if m else None for m in me.materials]}")
            print(f"          dims={tuple(round(d, 3) for d in ob.dimensions)}")
            print(f"          loc={tuple(round(v, 3) for v in ob.location)}")
            print(f"          shape_keys={me.shape_keys.key_blocks.keys() if me.shape_keys else None}")

    print("\n=== MATERIALS ===")
    for mat in bpy.data.materials:
        print(f"{mat.name!r} use_nodes={mat.use_nodes} users={mat.users}")
        if mat.use_nodes:
            for node in mat.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    base = tuple(round(c, 3) for c in node.inputs["Base Color"].default_value)
                    rough = round(node.inputs["Roughness"].default_value, 3)
                    metal = round(node.inputs["Metallic"].default_value, 3)
                    print(f"    principled base={base} rough={rough} metal={metal}")
                elif node.type == "TEX_IMAGE":
                    print(f"    image={node.image.name if node.image else None} "
                          f"size={tuple(node.image.size) if node.image else None}")
                else:
                    print(f"    {node.type} {node.name!r}")

    print("\n=== IMAGES ===")
    for img in bpy.data.images:
        print(f"{img.name!r} size={tuple(img.size)} filepath={img.filepath!r} packed={bool(img.packed_file)}")

    print("\n=== ARMATURES ===")
    for arm in bpy.data.armatures:
        print(f"{arm.name!r} bones={len(arm.bones)}")


main()
