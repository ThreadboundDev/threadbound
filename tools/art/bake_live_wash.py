"""Bake one ambient visibility value per vertex, independent of UV seams or frames.

Run in Blender background with GUARD_REVIEW_DIR set to the motion study.
Read posed geometry only. No camera images or animation data go into the lookup.
"""
import json
import os
import sys
from pathlib import Path

from mathutils.bvhtree import BVHTree
import numpy as np

root = Path(os.environ["GUARD_REVIEW_DIR"])/"poses"
output = Path(__file__).resolve().parents[2]/"docs/verification/player-look-lab/live-wash.bin"


def geometry(frame):
    folder = root/f"{frame:04d}"
    parts = json.loads((folder/"pose.json").read_text())["parts"]
    points, normals, triangles, offsets = [], [], [], {}
    start = 0
    with open(folder/"pose.bin", "rb") as src:
        for name, size, count in parts:
            if name.startswith("@MeshInstance"):
                name = "OpenDoll"
            key = f"{name}/{size}/{count}"
            assert key not in offsets
            offsets[key] = start
            points.append(np.fromfile(src, "<f4", 3*size).reshape(-1, 3))
            normals.append(np.fromfile(src, "<f4", 3*size).reshape(-1, 3))
            triangles.append(start+np.fromfile(src, "<u4", count).reshape(-1, 3))
            start += size
        assert not src.read(1)
    return np.vstack(points), np.vstack(normals), np.vstack(triangles), offsets


def sample(frame):
    xyz, n, faces, offsets = geometry(frame)
    tree = BVHTree.FromPolygons(xyz.tolist(), faces.tolist(), all_triangles=True)
    # Cosine-weighted hemisphere. A small bias avoids hits on the source triangle.
    t = np.cross(n, np.where(abs(n[:, 2:3]) < .85, [0, 0, 1], [1, 0, 0]))
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1.e-6)
    b = np.cross(n, t)
    origin = (xyz + .0012*n).tolist()
    distance = .105
    total = 24
    values = np.zeros(len(xyz))
    for k in range(total):
        u = (k+.5)/total
        a = 2.399963*(k+frame)
        directions = (t*np.cos(a)+b*np.sin(a))*np.sqrt(u) + n*np.sqrt(1.-u)
        def cast():
            for pt, ray in zip(origin, directions.tolist()):
                hit = tree.ray_cast(pt, ray, distance)[3]
                yield 0. if hit is None else 1.-hit/distance
        values += np.fromiter(cast(), float, count=len(xyz))
    values /= total
    # Diffuse across one-ring neighbors without welding articulation boundaries.
    i, j = faces.ravel(), np.roll(faces, 1, axis=1).ravel()
    degree = np.bincount(i, minlength=len(xyz))
    for _ in range(2):
        values = (.65*values + .35*np.bincount(i, values[j], minlength=len(xyz))/np.maximum(1, degree))
    print(frame, len(values), np.percentile(values,[10,50,90]), flush=True)
    return values, offsets



def overhead(frame):
    """Estimate light blocked by other folds, the waistband and pouch."""
    xyz, n, faces, offsets = geometry(frame)
    key, = [k for k in offsets if k.startswith("ReviewCuffs/")]
    start, count = offsets[key], int(key.split("/")[1])
    cloth = slice(start, start+count)
    # Exclude other meshes so crossing the sword or hands leaves no imprint.
    faces = faces[(faces[:, 0] >= start) & (faces[:, 0] < start+count)]-start
    p, normals = xyz[cloth], n[cloth]
    tree = BVHTree.FromPolygons(p.tolist(), faces.tolist(), all_triangles=True)
    origin = (p+.0015*normals).tolist()
    shade = np.zeros(count)
    # Rays span overhead and the sides. Count short hits more heavily.
    total = 32
    for k in range(total):
        angle = 2.399963*k
        r = np.sqrt((k+.5)/total)
        ray = np.array([np.cos(angle)*r, np.sqrt(1-r*r), np.sin(angle)*r])
        d = np.fromiter((tree.ray_cast(pt, ray, .145)[3] or .145 for pt in origin), float, count)
        # Reduce back-facing self-intersections on vertical and downward folds.
        weight = np.clip((normals@ray+.30)*2., 0., 1.)
        shade += weight*(1.-d/.145)
    return shade/total


def bake_overhead():
    layers = np.stack([overhead(frame) for frame in (18, 96, 115, 154, 174)])
    # Keep a common soft shadow and leave temporary overlaps to live depth.
    shaded = np.median(layers, axis=0)*.72 + np.min(layers, axis=0)*.28
    print("Overhead contact", len(shaded), np.percentile(shaded, [10, 25, 50, 75, 90]))
    output.with_name("deep-ink.bin").write_bytes(np.rint(255*shaded).astype("u1").tobytes())


if "--deep" in sys.argv:
    bake_overhead()
    sys.exit(0)


passes = [sample(i) for i in (18, 96, 174)]
assert all(p[1] == passes[0][1] for p in passes)
ao = np.stack([p[0] for p in passes])
# Reject temporary contact such as a wrist crossing the torso.
persistent = .70*np.min(ao, axis=0)+.30*np.mean(ao, axis=0)
# The rear planks have no UVs. Use two extra bytes per plank vertex to
# register brushwork and a soft shadow under the fixed forearm straps.
xyz, _, _, offsets = geometry(18)
def part(prefix):
    key, = [k for k in offsets if k.startswith(prefix+"/")]
    return xyz[offsets[key]:offsets[key]+int(key.split("/")[1])]


def center(name):
    pt = part(name)
    return .5*(pt.max(axis=0)+pt.min(axis=0))


origin = center("Shield_Back_Board_05")
right = center("Shield_Back_Board_10")-center("Shield_Back_Board_00")
right /= np.linalg.norm(right)
up = center("Shield_elbow_anchor")-center("Shield_elbow_anchor_001")
up -= right*np.dot(up,right)
up /= np.linalg.norm(up)
channels = [persistent]
for key, start in list(offsets.items()):
    if not key.startswith("Shield_Back_Board_"):
        continue
    pts = part(key.split("/")[0])-origin
    offsets[key+":uv"] = sum(map(len, channels))
    channels.extend([.5+pts@right/.51, .5+pts@up/.51])
with output.open("wb") as dst:
    dst.write((json.dumps(offsets, sort_keys=True)+"\n").encode())
    dst.write(np.rint(np.clip(np.concatenate(channels), 0, 1)*255).astype("u1").tobytes())
