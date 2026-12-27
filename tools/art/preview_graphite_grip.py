"""Fit the preview hands to the modular sword in Blender's Base Armor Fit scene.

Run in background mode on Threadbound_Base_Armor_Fit.blend. The hand edit is
an S-only set of skin transforms. No animation tracks or socket transforms
are changed. Distances below are millimetres in the exported rest space.
"""
import json
import os
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

# Carved segment axes on the installed hands. Each of the first two pieces
# carries its distal hinge. Seat the next segment over that hinge.
AXES = {
    "index": [(832,1490,16), (865,1488,20), (896,1487,25), (927,1492,31)],
    "middle": [(838,1490,-15), (872,1490,-15), (902,1488,-16), (934,1487,-19)],
    "ring": [(831,1490,-46), (861,1490,-50), (891,1488,-56), (919,1490,-64)],
    "pinky": [(807,1490,-69), (829,1488,-74), (853,1488,-86), (876,1491,-98)],
}
# Each target row starts at the base of the first wooden link. The grip is
# wider at the guard. Leave space at the pommel for the shorter fourth digit.
GRIP = {
    "index": [(-825,1512,19), (-826,1476,22), (-809,1448,23), (-779,1445,23)],
    "middle": [(-829,1511,-10), (-826,1474,-5), (-809,1447,-4), (-777,1448,-4)],
    "ring": [(-825,1511,-39), (-825,1477,-32), (-810,1449,-29), (-781,1453,-29)],
    "pinky": [(-819,1510,-58), (-825,1484,-53), (-821,1460,-51), (-797,1448,-51)],
}


def segment(start, end, a, b):
    direction = end-start
    target = b-a
    rotate = direction.rotation_difference(target).to_matrix()
    # Adjust length only. Preserve the carved cross section.
    scale = Matrix.Scale(target.length / direction.length, 3, direction.normalized())
    basis = rotate @ scale
    transform = basis.to_4x4()
    transform.translation = a - basis @ start
    return transform


def layout(rig):
    right = {}
    left = {}
    for finger, row in AXES.items():
        targets = list(map(Vector, GRIP[finger]))
        # The right tips sit several mm farther along the carved links.
        source = [Vector((-x,y,z)) for x,y,z in row]
        source[3].y = {"index":1492,"middle":1487,"ring":1490,"pinky":1494}[finger]
        for i in range(3):
            a, b = targets[i:i+2]
            if i:
                a -= (b-a).normalized() * (3 if i==1 else 8 if finger=="pinky" else 6)
            right[f"{finger}.0{i+1}.R"] = segment(source[i], source[i+1], a, b)

        # Use the saved fitting rig's knuckle sockets. The left hand stays
        # articulated, including the opening motion in the grapple clips.
        joint = rig.data.bones[finger+".01.L"].head_local
        origin = Vector((joint.x,joint.z,-joint.y))*1000
        origin.y -= 7
        left[finger] = (origin, list(map(Vector,row)))

    # Oppose the thumb from the wrist side of the grip. Keep the tip clear
    # of the guard rather than driving it through the hilt into the fingers.
    thumb = segment(Vector((-763,1516,22)), Vector((-837,1477,84)),
                    Vector((-741,1515,24)), Vector((-770,1432,25)))
    for i in range(1,4):
        right[f"thumb.0{i}.R"] = thumb.copy()
    right["thumb.03.R"].translation += Vector((1, 3, 1))
    return right, left


def export_fit():
    assert Path(bpy.data.filepath).name == "Threadbound_Base_Armor_Fit.blend"
    out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
    assert out.is_dir() and not out.is_relative_to(Path(__file__).resolve().parents[2])
    right, left = layout(bpy.data.objects["Threadborne_Rig"])

    def metres(v):
        return [round(value * .001, 7) for value in v]

    # Godot uses three basis columns and an origin in metres.
    result = {"grip": {}, "flex": {}, "thumb": metres((0, 7, -4))}
    for name, transform in right.items():
        basis = transform.to_3x3()
        assert .6 < basis.determinant() < 1.6
        axes = [[round(x, 8) for x in column] for column in basis.col]
        result["grip"][name] = axes + [metres(transform.translation)]
    for name, (anchor, chain) in left.items():
        result["flex"][name] = [metres(anchor)] + [metres(v) for v in chain]
    (out/"graphite-grip.json").write_text(json.dumps(result, indent=2)+"\n", encoding="utf8")


if __name__ == "__main__":
    export_fit()
