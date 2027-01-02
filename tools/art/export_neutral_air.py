"""Bake the saved Neutral_Air action, including its arm IK, without saving the .blend.

From the project root run Blender in background mode with
--factory-startup --python-exit-code 1 --python tools/art/export_neutral_air.py
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "ArtSource/Player/Blender/ManualAttacks/Neutral_Air.blend"
OUTPUT = ROOT / "Src/Characters/Player/Animations/neutral_air.tres"
FIRST, LAST, FPS = 1, 49, 60
ACTION = "NAir | Draw - Lift - Chop"
# Match PlayerLive3DVisual.MASTER_WRIST_SEATS. The doll's ball centers are
# offset from the hand bone origins. Godot solves these positions at runtime.
WRIST_SEATS = {
    "L": (Vector((-0.013156, -0.002788, 0.026796)), Vector((-0.006148, 0.255651, -0.010572))),
    "R": (Vector((0.013163, -0.003584, 0.026722)), Vector((0.004329, 0.268128, -0.026755))),
}


def bake():
    if not bpy.app.background:
        raise RuntimeError("Run in background mode to leave the open Blender session untouched.")
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
    scene = bpy.context.scene
    rig = bpy.data.objects["Threadborne_Rig"]
    if rig.animation_data.action.name != ACTION or scene.render.fps != FPS:
        raise ValueError("Expected the 60 fps neutral air action on Threadborne_Rig.")
    if rig.animation_data.action.frame_range[1] < LAST:
        raise ValueError("The spin needs the falling recovery through frame 49.")
    write_clip(rig, scene.frame_set, OUTPUT, LAST, "Neutral air")


def write_clip(rig, sample, output, last, label):
    """Bake a pose callback on the fitted rig, checking both wrist pivots."""
    # The master and the modular doll share local joint frames. Convert only
    # the root from Blender's Z-up coordinates. Keep fitted rest offsets.
    up = Matrix.Rotation(-math.pi / 2, 4, "X")
    rotations = {}
    hips = []
    for frame in range(FIRST, last + 1):
        sample(frame)
        evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        for side, (ball, socket) in WRIST_SEATS.items():
            center = evaluated.pose.bones["hand." + side].matrix @ ball
            seat = evaluated.pose.bones["forearm." + side].matrix @ socket
            if (center - seat).length > 0.0001:
                raise ValueError(f"Wrist {side} unseated at frame {frame}. Check the wrist constraints.")
        for bone in evaluated.pose.bones:
            if bone.name != "root" and (not bone.parent or "_target." in bone.name):
                continue
            if bone.name == "Pommel" or bone.name.startswith(("WristSeat.", "WristOffset.")):
                continue
            local = (bone.parent.matrix.inverted() if bone.parent else up) @ bone.matrix
            q = local.to_quaternion().normalized()
            keys = rotations.setdefault(bone.name, [])
            if keys and q.dot(keys[-1]) < 0:
                q.negate()
            keys.append(q)
            if bone.name == "pelvis":
                hips.append(local.translation.copy())

    lines = ['[gd_resource type="Animation" format=3]', '', '[resource]',
             f'resource_name = "{label}"', f'length = {(last-FIRST)/FPS:g}']
    tracks = [("pelvis", "position_3d", hips)]
    for name, values in rotations.items():
        if all(abs(values[0].dot(q)) > 0.9999999 for q in values):
            values = values[:1]
        tracks.append((name, "rotation_3d", [(q.x, q.y, q.z, q.w) for q in values]))
    for i, (name, kind, frames) in enumerate(tracks):
        prefix = f"tracks/{i}/"
        data = [v for j, values in enumerate(frames) for v in (j/FPS, 1, *values)]
        if not all(math.isfinite(v) for v in data):
            raise ValueError(f"Invalid pose on {name}")
        keys = ", ".join(f"{v:.8g}" for v in data)
        lines.extend(prefix + value for value in (
            f'type = "{kind}"', 'imported = true', 'enabled = true',
            f'path = NodePath("Threadborne_Rig/Skeleton3D:{name}")',
            'interp = 1', 'loop_wrap = false', f'keys = PackedFloat32Array({keys})'))
    output.write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
    print(f"{label} | {len(tracks)} tracks | {output}")


if __name__ == "__main__":
    bake()
