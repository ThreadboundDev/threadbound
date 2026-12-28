"""Bake cloth occlusion and signed curvature for the W/X/Y live review.

Run with Blender in background factory mode. Read the exported jointed.glb
without re-importing it, so split UVs keep the exact vertex order Godot uses.
"""
import json
from math import cos, pi, sin, sqrt
from pathlib import Path
import struct

from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np


def read_cloth(path):
    raw = path.read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+length])
    prim = doc["meshes"][0]["primitives"][0]

    def read(index):
        desc = doc["accessors"][index]
        view = doc["bufferViews"][desc["bufferView"]]
        assert "byteStride" not in view and "sparse" not in desc
        dtype = {5123: "<u2", 5125: "<u4", 5126: "<f4"}[desc["componentType"]]
        width = {"VEC3": 3, "SCALAR": 1}[desc["type"]]
        start = 28 + length + view.get("byteOffset", 0) + desc.get("byteOffset", 0)
        return np.frombuffer(raw, dtype, width*desc["count"], start).reshape(-1, width)

    attrs = prim["attributes"]
    return read(attrs["POSITION"]), read(attrs["NORMAL"]), read(prim["indices"]).reshape(-1, 3)


def bake(points, normals, faces):
    # Stitch split UVs for the curvature estimate. Weight by direction rather
    # than edge length to avoid dark wedges at long, thin triangles.
    tree = BVHTree.FromPolygons(points.tolist(), faces.tolist(), all_triangles=True)
    verts, ids = np.unique(points, axis=0, return_inverse=True)
    ids = ids.ravel()
    tri = ids[faces]
    edges = np.vstack([tri[:, (0, 1)], tri[:, (1, 2)], tri[:, (2, 0)]])
    first, last = np.unique(np.vstack([edges, edges[:, ::-1]]), axis=0).T
    direction = verts[last]-verts[first]
    direction /= np.maximum(.00001, np.linalg.norm(direction, axis=1, keepdims=True))
    mean = np.zeros_like(verts)
    np.add.at(mean, first, direction)
    mean /= np.maximum(1, np.bincount(first, minlength=len(verts)))[:, None]
    bends = np.sum(mean[ids]*normals, axis=1)
    cavity = np.clip(bends*4.8, 0, 1)
    ridge = np.clip(-bends*3.3, 0, 1)
    # Short cosine-weighted rays. Ignore distant limbs across the rest pose.
    samples = 40
    offsets = []
    for i in range(samples):
        r = sqrt((i+.5)/samples)
        angle = i*pi*(3-sqrt(5))
        offsets.append((r*cos(angle), r*sin(angle), sqrt(1-r*r)))
    occlusion = []
    for p, normal in zip(points, normals):
        n = Vector(normal).normalized()
        tangent = n.orthogonal().normalized()
        bitangent = n.cross(tangent)
        start = Vector(p)+n*.0014
        shadow = 0.
        for x, y, z in offsets:
            dist = tree.ray_cast(start, tangent*x+bitangent*y+n*z, .068)[3]
            if dist is not None:
                shadow += 1-dist/.068
        occlusion.append(shadow/samples)
    channels = np.column_stack((occlusion, cavity, ridge, np.ones(len(points))))
    return np.round(channels*255).astype(np.uint8)


if __name__ == "__main__":
    lab = Path(__file__).resolve().parents[2]/"docs/verification/player-look-lab"
    data = bake(*read_cloth(lab/"jointed.glb"))
    # A compact linear RGBA lookup, one texel per original vertex.
    print("Fold channels", data.shape, np.percentile(data, [20, 50, 75, 90, 99], axis=0))
    (lab/"jointed-folds.bin").write_bytes(data.tobytes())
