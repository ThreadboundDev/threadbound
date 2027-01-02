"""Blender --background --factory-startup --python-exit-code 1 --python tools/art/bake_rising_slash.py

Use the fitted doll's wrist constraints and grip. The source file is read only.
Keys are ticks of the 60 Hz attack clock, including the two skipped on relaunch.
Coordinates are metres, Z up, -Y forward. Angles are degrees.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import export_neutral_air as export

# Pelvis height, advance, hip pitch, chest pitch, gaze, hip and shoulder yaw.
# Settle over the shield leg. The hips reverse before the shoulders and the
# sword arm carries on after the ribs open.
BODY = [
    (0, .87, .00,  5,  10,   4, -13, -23),
    (2, .77, .07, 13,  27,  12, -24, -50),
    (3, .63, .15, 19,  46,  18, -21, -61),
    (4, .66, .17, 16,  41,   1, -10, -43),
    (5, .81, .14,  8,  24, -13,   5, -14),
    (7, .95, .09, -2,   3, -30,  16,  28),
    (9, .99, .05, -7, -13, -44,  30,  56),
    (12,.99, .02, -5, -18, -51,  39,  68),
    (15,.97, .00,  2,  -8, -35,  42,  71),
    (19,.94, .00, 10,  14,   1,  27,  42),
    (22,.93, .00,  6,  13,   8,   3,   4),
    (25,.94, .00,  2,   8,   5, -11, -21),
]
# Wrist XYZ, blade pitch from horizontal (+up), depth, shield wrist XYZ.
# Keep the point low on first contact and drive the guard past the face.
HANDS = [
    (0, -.27,-.35,1.16,  48, -.10,  .18,-.55,1.25),
    (2, -.39,-.01,1.00,  -7, -.37,  .10,-.73,1.13),
    (3, -.41, .06, .86, -30, -.26,  .08,-.81,1.05),
    (4, -.34,-.20, .77, -37, -.39,  .16,-.81, .99),
    (5, -.22,-.47, .91, -33, -.46,  .36,-.64, .96),
    (6, -.19,-.59,1.11, -17, -.40,  .45,-.39, .99),
    (7, -.14,-.64,1.32,   4, -.36,  .44,-.16,1.02),
    (8, -.11,-.62,1.54,  29, -.27,  .40, .04,1.03),
    (9, -.10,-.52,1.77,  55, -.15,  .32, .22,1.05),
    (10,-.10,-.38,1.91,  76,  .00,  .25, .37,1.08),
    (12,-.07,-.16,2.01,  95, -.04,  .15, .48,1.07),
    (14,-.08,-.05,1.99, 105, -.07,  .12, .48,1.02),
    (17,-.11,-.20,1.89, 103, -.15,  .17, .38, .99),
    (20,-.23,-.57,1.60,  83, -.23,  .32, .06, .97),
    (23,-.31,-.47,1.25,  46, -.16,  .30,-.34,1.10),
    (25,-.26,-.36,1.18,  37, -.09,  .19,-.49,1.23),
]
# Lift the lead knee while leaving a long line through the rear toe.
# Thigh flexion + lower-leg angle from vertical for R, then L.
LEGS = [
    (0, 17, 55, 57, 23), (3, 29, 86, 93, 21), (4, 29, 85, 92, 25),
    (5, 14, 61, 69, 25), (7,-12, 32, 53, 18), (10,-24, 24, 78, 18),
    (14,-17, 16, 87, 18), (19,  5, 25, 75, 27), (25, 34, 57, 49, 17),
]


def at(keys, tick):
    """Linear between authored beats. Every tick is baked before export."""
    for a, b in zip(keys, keys[1:]):
        if tick <= b[0]:
            t = (tick - a[0]) / (b[0] - a[0])
            return [x + (y - x) * t for x, y in zip(a[1:], b[1:])]
    raise ValueError(tick)


def turn(axis, angle):
    return Matrix.Rotation(math.radians(angle), 3, axis)


def rotate(pitch, yaw, roll=0):
    return turn("X", pitch) @ turn("Z", yaw) @ turn("Y", roll)


def pose(bone, rotation, position=None):
    result = (rotation @ bone.bone.matrix_local.to_3x3()).to_4x4()
    result.translation = bone.head if position is None else Vector(position)
    bone.matrix = result
    bpy.context.view_layer.update()


def plant(bones, side, sign):
    # Solve against the actual joint centers. The shin and thigh mesh
    # endpoints differ slightly from their child bone origins.
    thigh, shin, foot = (bones[n + side] for n in ("thigh.", "shin.", "foot."))
    upper = shin.bone.head_local - thigh.bone.head_local
    lower = foot.bone.head_local - shin.bone.head_local
    reach = Vector((sign * .21, -sign * .285, .173)) - thigh.head
    axis = reach.normalized()
    along = (upper.length_squared - lower.length_squared + reach.length_squared) / (2 * reach.length)
    pole = Vector((sign * .36, -1, 0))
    bend = (pole - axis * pole.dot(axis)).normalized()
    knee = axis * along + bend * math.sqrt(upper.length_squared - along ** 2)
    pose(thigh, upper.rotation_difference(knee).to_matrix())
    pose(shin, lower.rotation_difference(reach - knee).to_matrix())
    pose(foot, rotate(0, sign * 15))


def grip(bones, aim):
    forearm = bones["WristSeat.R"].head - bones["forearm.R"].head
    x = -aim.normalized()
    y = (forearm - x * forearm.dot(x)).normalized()
    # The hilt axis in the doll's palm is slightly off the local X axis.
    basis = Matrix((x, y, x.cross(y))).transposed() @ turn("Y", 6.28)
    bones["Sword"].rotation_quaternion = basis.to_quaternion()
    # Let the shield follow the bracer. A world-up constraint flips at
    # full extension when the left arm sweeps back past the hip.
    bones["Guide"].rotation_quaternion = bones["forearm.L"].matrix.to_quaternion()


def sample(bones, tick, airborne):
    height, advance, hip, chest, head, yaw, twist = at(BODY, tick)
    tr, sr, tl, sl = at(LEGS, tick)
    x, y, z, pitch, depth, sx, sy, sz = at(HANDS, tick)
    # An airborne gather folds around the hips instead of driving into a floor.
    lift = max(0, .94 - height) if airborne else 0
    pose(bones["pelvis"], rotate(hip, yaw), (0, -advance, height + lift))
    pose(bones["spine"], rotate((hip + chest) / 2, (yaw + twist) / 2))
    pose(bones["chest"], rotate(chest, twist))
    # Elevate the sword shoulder through the strike.
    shrug, = at([(0, 0), (5, 0), (9, 16), (13, 24), (17, 16), (23, 0), (25, 0)], tick)
    pose(bones["clavicle.R"], rotate(chest, twist, shrug))
    pose(bones["neck"], rotate((chest + head) / 2, twist * .6))
    pose(bones["head"], rotate(head, twist * .22))
    for side, sign, thigh, shin in (("R", -1, tr, sr), ("L", 1, tl, sl)):
        if tick <= 4 and not airborne:
            plant(bones, side, sign)
        else:
            pose(bones["thigh." + side], rotate(-thigh, sign * 8, -sign * 10))
            pose(bones["shin." + side], rotate(shin, sign * 6, -sign * 7))
            pose(bones["foot." + side], rotate(29 + shin * .4 - thigh * .27, sign * 11))
    bones["Right elbow"].location = (-.81, .19, height + lift + .2)
    bones["Left elbow"].location = (.78, .17, height + lift + .22)
    bones["Sword"].location = (x, y, z + lift)
    bones["Guide"].location = (sx, sy, sz + lift)
    bpy.context.view_layer.update()
    angle = math.radians(pitch)
    grip(bones, Vector((depth, -math.cos(angle), math.sin(angle))))
    bpy.context.view_layer.update()


def bake():
    if not bpy.app.background:
        raise RuntimeError("Use background Blender to protect the open session.")
    bpy.ops.wm.open_mainfile(filepath=str(export.SOURCE))
    rig = bpy.data.objects["Threadborne_Rig"]
    # Use the same finger pose even when an older comparison take is open.
    rig.animation_data.action = bpy.data.actions[export.ACTION]
    bpy.context.scene.frame_set(1)
    rig.animation_data.action = None
    bones = rig.pose.bones
    for constraint in bones["Guide"].constraints:
        constraint.influence = 0
    for airborne, label in ((False, "rise_ground"), (True, "rise_air")):
        export.write_clip(rig, lambda frame: sample(bones, frame - 1, airborne),
                          export.OUTPUT.with_name(label + ".tres"), 26, label)


if __name__ == "__main__":
    bake()
