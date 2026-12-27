"""Fit the November blank once to the modular doll, in the head's local space.

Run on Blank_Porcelain_Mask.blend in Blender background mode. Render the
loomed-paint.svg UV artwork at 2048 square to paint.png in OUTFIT_REVIEW_DIR.
The external GLB is rigid. Parent its root to head with identity local transform.
"""
import json
import os
from pathlib import Path
import struct
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np


def head_surface(path):
    # Read the rest mesh and the actual head inverse bind. No animation, scene
    # placement or camera transforms belong in this fitting step.
    data = path.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])

    def read(index):
        desc = doc["accessors"][index]
        view = doc["bufferViews"][desc["bufferView"]]
        assert "byteStride" not in view and "sparse" not in desc
        dtype = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[desc["componentType"]]
        width = {"VEC3": 3, "VEC4": 4, "MAT4": 16, "SCALAR": 1}[desc["type"]]
        pos = 28 + size + view.get("byteOffset", 0) + desc.get("byteOffset", 0)
        return np.frombuffer(data, dtype, width*desc["count"], pos).reshape(-1, width)

    node = next(n for n in doc["nodes"] if n.get("name") == "Threadborne_Doll")
    skin = doc["skins"][node["skin"]]
    joint = next(i for i, j in enumerate(skin["joints"]) if doc["nodes"][j]["name"] == "head")
    bind = read(skin["inverseBindMatrices"])[joint].reshape(4, 4)
    prim = doc["meshes"][node["mesh"]]["primitives"][0]
    attr = prim["attributes"]
    positions = read(attr["POSITION"])
    local = np.column_stack((positions, np.ones(len(positions)))) @ bind
    on_head = np.any((read(attr["JOINTS_0"]) == joint) & (read(attr["WEIGHTS_0"]) > .99), axis=1)
    faces = read(prim["indices"]).reshape(-1, 3)
    faces = faces[on_head[faces].all(axis=1)]
    assert len(faces) > 500
    return BVHTree.FromPolygons(local[:, :3].tolist(), faces.tolist(), all_triangles=True)


def fit(shell, head, strapped=False, tailored=False):
    # Blender (x, y, z) maps to GLTF (x, z, -y). Original ring depths
    # distinguish the painted front, rolled lip and inner surface of the blank.
    assert len(shell.data.vertices) == 642 and shell["attachment_bone"] == "head"
    assert shell.data.uv_layers.active.name == "Paint"
    distances = []
    for vertex in shell.data.vertices:
        x, y, z = vertex.co
        x *= .855
        z = .103 + .85*(z-.100)
        hit = head.ray_cast(Vector((x, z, .4)), Vector((0, 0, -1)))[0]
        assert hit is not None
        depth = -y
        # The first seven rings are the outer paint surface. Leave an
        # uninterrupted bevel, then bury the return lip in the wooden head.
        if vertex.index <= 280:
            offset = .0055 + .0065 * (depth-.0962)/.0599
        elif vertex.index <= 400:
            offset = (.0015, -.0020, -.0035)[(vertex.index-281)//40]
        else:
            offset = -.0035 + .010 * (depth-.0909)/.0612
        if strapped:
            # Half the buried return depth, an exposed bevel and a raised front.
            if vertex.index <= 280:
                offset += .013
            elif vertex.index <= 400:
                offset = (.013, .005, -.00175)[(vertex.index-281)//40]
            else:
                offset += .00175
        if tailored:
            # Lean the chin away from the wooden jaw. The return still seats
            # in the face while a small shadow line separates the two.
            point = max(0, 1-z/.11)**2
            if vertex.index <= 320:
                offset += .015*point
                z -= .008*point
            elif vertex.index <= 360:
                offset += .006*point
                z -= .003*point
        vertex.co = (x, -hit.z-offset, z)
        distances.append(offset)
    shell.data.update()
    assert min(distances[:281]) > .005
    print("Front clearance", min(distances[:281]), "return inset", -min(distances))


assert bpy.app.background
root = Path(__file__).resolve().parents[2]
out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
assert out.is_dir() and not out.is_relative_to(root)
assert Path(bpy.data.filepath).name == "Blank_Porcelain_Mask.blend"
obj = bpy.data.objects["Blank Porcelain Mask"]
tailored = os.getenv("MASK_VARIANT") == "tailored"
strapped = tailored or os.getenv("MASK_VARIANT") == "strapped"
head = head_surface(root/"Assets/Threadborne/Player/LocalDoll/threadborne_doll_modular.glb")
fit(obj, head, strapped, tailored)
mat = obj.active_material
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.load(str(out/"paint.png"))
if strapped:
    sys.path.insert(0, str(Path(__file__).parent))
    from preview_porcelain_band import add_band
    add_band(obj, head, tex.image, out/"palette.png", tailored)
    tex.image = bpy.data.images.load(str(out/"palette.png"))
mat.node_tree.links.new(tex.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out/("tailored.glb" if tailored else "strapped.glb" if strapped else "loomed.glb")), use_selection=True,
                          export_format="GLB", export_extras=True, export_animations=False)
