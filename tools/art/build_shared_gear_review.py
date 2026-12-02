"""Build the local shared-rig armor editing scene from the four fitted review files."""

import math
from pathlib import Path
import sys

import bpy
from mathutils import Quaternion, Vector


SETS = ("Base", "Blue", "Red", "Yellow")
CLIP = "Stowed | idle_4"
RIG_NAME = "Threadborne_Rig"

# Rigid shells and props keep the position/orientation established in the source review.
RIGID_ATTACHMENTS = {
    "Base_Bracer_L": "forearm.L",
    "Base_Bracer_R": "forearm.R",
    "Base_Sword": "pelvis",
    "Base_Shield": "chest",
    "Base_Rope": "pelvis",
    "Blue_Glove_L": "forearm.L",
    "Blue_Glove_R": "forearm.R",
    "Blue_Grapple": "pelvis",
    "Blue_Staff": "weapon_socket.R",
    "Red_Crown": "head",
    "Red_Gauntlet": "forearm.L",
    "Red_Grapple": "pelvis",
    "Red_Sword": "weapon_socket.R",
    "Yellow_Bracer_L": "forearm.L",
    "Yellow_Bracer_R": "forearm.R",
    "Yellow_Bow": "weapon_socket.L",
}


def smoothstep(value, start, end):
    t = min(1.0, max(0.0, (value - start) / (end - start)))
    return t * t * (3.0 - 2.0 * t)


def blend_weights(a, b, amount):
    result = {bone: weight * (1.0 - amount) for bone, weight in a.items()}
    for bone, weight in b.items():
        result[bone] = result.get(bone, 0.0) + weight * amount
    return result


def leg_weights(x, z):
    # Use the same knee transition on both legs, with a smooth seam at the center.
    shin = 1.0 - smoothstep(z, 0.59, 0.73)
    left = smoothstep(x, -0.06, 0.06)
    return {
        "thigh.L": left * (1.0 - shin),
        "shin.L": left * shin,
        "thigh.R": (1.0 - left) * (1.0 - shin),
        "shin.R": (1.0 - left) * shin,
    }


def fitting_weights(name, point):
    x, y, z = point
    side = "L" if x >= 0 else "R"
    if "_Boot_" in name:
        side = name[-1]
        shin = smoothstep(z, 0.12, 0.24)
        toe = (1.0 - smoothstep(y, -0.19, -0.10)) * (1.0 - smoothstep(z, 0.05, 0.11))
        foot = blend_weights({f"foot.{side}": 1.0}, {f"toe.{side}": 1.0}, toe)
        return blend_weights(foot, {f"shin.{side}": 1.0}, shin)
    if name == "Base_Cowl":
        neck = smoothstep(z, 1.40, 1.57)
        head = smoothstep(z, 1.54, 1.66)
        return blend_weights(blend_weights({"chest": 1.0}, {"neck": 1.0}, neck), {"head": 1.0}, head)
    if name == "Yellow_Hood":
        return blend_weights({"chest": 1.0}, {"head": 1.0}, smoothstep(z, 1.49, 1.67))
    if name == "Base_Pants":
        return blend_weights(leg_weights(x, z), {"pelvis": 1.0}, smoothstep(z, 0.78, 1.02))
    if name not in {"Base_Chest", "Blue_Chest", "Red_Chest", "Yellow_Robe"}:
        raise ValueError(f"No fitting weights defined for {name}")
    if name == "Red_Chest":
        # Keep the central lacquered plate rigid and let the lower skirt and pauldron follow.
        torso = blend_weights({"pelvis": 1.0}, {"chest": 1.0}, smoothstep(z, 0.98, 1.18))
        shoulder = smoothstep(abs(x), 0.16, 0.27) * smoothstep(z, 1.39, 1.53)
        return blend_weights(torso, {f"upper_arm.{side}": 1.0}, shoulder)
    torso = blend_weights({"pelvis": 1.0}, {"spine": 1.0}, smoothstep(z, 0.97, 1.20))
    torso = blend_weights(torso, {"chest": 1.0}, smoothstep(z, 1.19, 1.43))
    if name != "Base_Chest":
        torso = blend_weights(leg_weights(x, z), torso, smoothstep(z, 0.73, 1.00))
    sleeve = smoothstep(abs(x), 0.20, 0.35) * smoothstep(z, 1.35, 1.48)
    bend = smoothstep(abs(x), 0.40, 0.49)
    arm = blend_weights({f"upper_arm.{side}": 1.0}, {f"forearm.{side}": 1.0}, bend)
    return blend_weights(torso, arm, sleeve)


def bind_mesh(obj, rig):
    world = obj.matrix_world.copy()
    bone = RIGID_ATTACHMENTS.get(obj.name)
    if bone:
        assert rig.data.bones[bone].use_deform
        obj.vertex_groups.new(name=bone).add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    else:
        groups = {}
        for vertex in obj.data.vertices:
            weights = fitting_weights(obj.name, world @ vertex.co)
            active_weights = [(name, weight) for name, weight in weights.items() if weight > 0.0001]
            total = sum(weight for _, weight in active_weights)
            for name, weight in active_weights:
                if name not in groups:
                    assert rig.data.bones[name].use_deform
                    groups[name] = obj.vertex_groups.new(name=name)
                groups[name].add([vertex.index], weight / total, "REPLACE")
    obj.parent = rig
    obj.matrix_parent_inverse = rig.matrix_world.inverted()
    obj.matrix_basis = world
    modifier = obj.modifiers.new("Threadborne | review weights", "ARMATURE")
    modifier.object = rig
    modifier.use_deform_preserve_volume = True


def load_sets(root, scene, rig):
    sets = {}
    for name in SETS:
        if name == "Base":
            objects = [bpy.data.collections[key] for key in ("Gear", "Props")]
        else:
            path = root / name / f"{name}_Review.blend"
            with bpy.data.libraries.load(str(path)) as (_, target):
                target.collections = ["Gear", "Props"]
            objects = target.collections
        outfit = bpy.data.collections.new(f"Armor | {name}")
        scene.collection.children.link(outfit)
        sets[name] = outfit
        for label, collection in zip(("Wearables", "Props"), objects):
            collection.name = f"{name} | {label}"
            if scene.collection.children.get(collection.name):
                scene.collection.children.unlink(collection)
            outfit.children.link(collection)
            collection.hide_render = False
            collection.hide_viewport = False
            bpy.context.view_layer.update()
            for obj in collection.objects:
                if obj.type != "MESH" or obj.vertex_groups or any(m.type == "ARMATURE" for m in obj.modifiers):
                    raise ValueError(f"Unexpected source object: {obj.name}")
                obj.hide_render = False
                obj.hide_viewport = False
                bind_mesh(obj, rig)
    return sets


def setup_layers(scene, sets, rig):
    layers = list(scene.view_layers)
    first = layers[0]
    first.name = "Base"
    for layer in layers[1:]:
        scene.view_layers.remove(layer)
    for label in (*SETS, "Custom Mix", "Bare Doll"):
        layer = first if label == "Base" else scene.view_layers.new(label)
        root = layer.layer_collection
        layer.use = True
        for name, outfit in sets.items():
            node = root.children[outfit.name]
            if label == "Custom Mix":
                for child in node.children:
                    child.exclude = name != "Base"
            else:
                node.exclude = name != label
        if root.children.get("Reference"):
            root.children["Reference"].exclude = True
        layer.objects.active = rig
        for obj in layer.objects:
            obj.hide_set(False, view_layer=layer)
            obj.select_set(obj == rig, view_layer=layer)
    bpy.context.window.view_layer = first


def setup_workspace(scene, rig):
    scene.name = "Threadborne Gear Fitting"
    scene.render.fps = 30
    scene.render.use_single_layer = True
    scene.frame_start, scene.frame_end = (int(v) for v in bpy.data.actions[CLIP].frame_range)
    rig.animation_data.action = bpy.data.actions[CLIP]
    rig.animation_data.action_slot = bpy.data.actions[CLIP].slots[0]
    rig.data.pose_position = "REST"
    scene.frame_set(scene.frame_start)
    for marker in list(scene.timeline_markers):
        scene.timeline_markers.remove(marker)
    scene.timeline_markers.new("Idle preview | switch rig to Pose Position", frame=0)
    for screen in bpy.data.screens:
        for area in screen.areas:
            space = area.spaces.active
            if area.type == "VIEW_3D":
                space.region_3d.view_rotation = Quaternion((1, 0, 0), math.pi / 2)
                space.region_3d.view_location = Vector((0, 0, 0.96))
                space.region_3d.view_distance = 3.65
                space.region_3d.view_perspective = "ORTHO"
                space.overlay.show_extras = False
                space.overlay.show_floor = False
                space.overlay.show_axis_x = False
                space.overlay.show_axis_y = False
                space.shading.type = "SOLID"
                space.shading.color_type = "MATERIAL"
            if area.type == "PROPERTIES":
                space.context = "DATA"
            if area.type == "OUTLINER":
                space.show_restrict_column_enable = True
    if bpy.data.workspaces.get("Layout"):
        bpy.context.window.workspace = bpy.data.workspaces["Layout"]


def main():
    root = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    output = root / "Threadborne_Gear_Fitting.blend"
    if output.exists():
        raise FileExistsError(f"Keep the working edit. Move it aside before rebuilding: {output}")
    bpy.ops.wm.open_mainfile(filepath=str(root / "Base" / "Base_Review.blend"))
    scene = bpy.context.scene
    rig = bpy.data.objects[RIG_NAME]
    rig.data.pose_position = "REST"
    sets = load_sets(root, scene, rig)
    setup_layers(scene, sets, rig)
    setup_workspace(scene, rig)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(output))


if __name__ == "__main__":
    main()
