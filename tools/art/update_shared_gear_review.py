"""Align the local outfit review and render comparisons using its painted materials.

Run with Blender in background mode on Threadborne_Gear_Fitting.blend.
Pass -- --apply once to update that working file and --renders DIRECTORY for
comparison images. A subsequent run without --apply audits the saved state.
"""

import argparse
from array import array
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree


SETS = ("Base", "Blue", "Red", "Yellow")
HEAD_TORSO = "Head + Torso"
GLOVES = "Gloves"
BOOTS = "Boots"
PROPS = "Props"
BOOT_RIM = 0.49
CUFF_START = 0.455
CUFF_END = 0.702
READY = "gear_slot_fit_review"
BODY_NAMES = {
    "Base": {"Base_Chest", "Base_Cowl", "Base_Pants"},
    "Blue": {"Blue_Chest"},
    "Red": {"Red_Chest", "Red_Crown"},
    "Yellow": {"Yellow_Robe", "Yellow_Hood"},
}
CLIPS = ("Stowed | idle_4", "Stowed | run_1", "Review | slash_1")
ANGLES = {"front": (0, -1), "back": (0, 1), "three-quarter": (0.72, -0.69)}
MIXES = (
    ("Blue", "Yellow", "Red"),
    ("Yellow", "Red", "Base"),
    ("Base", "Blue", "Yellow"),
    ("Red", "Base", "Blue"),
)


def percentile(values, fraction):
    values = sorted(values)
    return values[round((len(values) - 1) * fraction)]


def world_vertices(obj, transform=None):
    transform = obj.matrix_world if transform is None else transform
    return [transform @ v.co for v in obj.data.vertices]


def band_center(points, axis, center, width, transverse):
    band = section(points, axis, center, width)
    return Vector(tuple(
        (percentile([p[i] for p in band], 0.02) + percentile([p[i] for p in band], 0.98)) / 2
        for i in transverse
    ))


def section(points, axis, center, width):
    band = [p for p in points if abs(p[axis] - center) < width]
    if not band:
        raise ValueError(f"No geometry in the band at {center:.3f}")
    return band


def smooth_between(value, low, high):
    t = min(1, max(0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def apply_world_vertices(obj, points):
    to_local = obj.matrix_world.inverted()
    assert obj.data.users == 1, obj.name
    for vertex, point in zip(obj.data.vertices, points, strict=True):
        vertex.co = to_local @ point
    obj.data.update()


def bone_head(rig, name):
    return rig.matrix_world @ rig.data.bones[name].head_local


def face_indices(mesh, attribute):
    values = array("i", [0]) * len(mesh.polygons)
    mesh.polygons.foreach_get(attribute, values)
    return values


def topology_digest(mesh):
    vertices = array("i", [0]) * len(mesh.loops)
    mesh.loops.foreach_get("vertex_index", vertices)
    digest = hashlib.sha256(vertices.tobytes())
    digest.update(face_indices(mesh, "loop_total").tobytes())
    return len(mesh.vertices), digest.hexdigest()


def rebuild_paint_maps(builder_path):
    # The legacy UV-checker render stripped face indices when it cleared the
    # material slots. Replay the original painters on scratch FBX imports.
    spec = importlib.util.spec_from_file_location("gear_review_builder", builder_path)
    builder = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(builder)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    maps = {}
    for outfit in SETS:
        roles = builder.lib.RoleSet(outfit)
        config = builder.SPECS[outfit]
        report = {"pieces": [], "_geometry": []}
        collection = builder.lib.new_collection(f"Paint Recovery | {outfit}")
        for piece in config["gear"]:
            builder.build_piece(piece, roles, report, collection)
        for piece in config["props"]:
            builder.build_prop(piece, roles, report, collection)
        for obj in collection.objects:
            maps[obj.name] = (
                topology_digest(obj.data),
                [slot.material.name for slot in obj.material_slots],
                face_indices(obj.data, "material_index"),
                [(p.center.copy(), p.area, p.loop_total) for p in obj.data.polygons],
            )
    return maps, builder.PAINTERS["red_sword"]


def restore_paint_maps(maps, red_sword_painter):
    for name, (digest, materials, indices, faces) in maps.items():
        obj = bpy.data.objects[name]
        slots = {slot.material.name: index for index, slot in enumerate(obj.material_slots)}
        assert set(materials) == slots.keys(), (name, materials, slots)
        assert len(obj.data.vertices) == digest[0], name
        if name == "Red_Sword" and len(obj.data.polygons) != len(faces):
            # The saved sword has different face splits. Its original paint
            # rule only uses normalized local X, so it applies to either split.
            x_min = min(v.co.x for v in obj.data.vertices)
            width = max(v.co.x for v in obj.data.vertices) - x_min
            restored = array("i", (
                slots[f"TBRed_{red_sword_painter((p.center.x - x_min) / width, 0, 0, 0)}"]
                for p in obj.data.polygons
            ))
        else:
            assert len(obj.data.polygons) == len(faces), name
            if topology_digest(obj.data) != digest:
                indices = match_face_geometry(obj.data, faces, indices, name)
            remap = [slots[mat] for mat in materials]
            restored = array("i", (remap[i] for i in indices))
        obj.data.polygons.foreach_set("material_index", restored)
        obj.data.update()
    print(f"Restored original paint roles on {len(maps)} shared review meshes.")


def match_face_geometry(mesh, faces, indices, name):
    # FBX cleanup can order faces differently across imports. Match by local
    # face geometry and require coincident candidates to agree on the paint role.
    tree = KDTree(len(faces))
    for index, (center, _, _) in enumerate(faces):
        tree.insert(center, index)
    tree.balance()
    result = array("i")
    for face in mesh.polygons:
        roles = {
            indices[index] for _, index, _ in tree.find_range(face.center, 0.00004)
            if face.loop_total == faces[index][2]
            and math.isclose(face.area, faces[index][1], rel_tol=0.01, abs_tol=1e-9)
        }
        if len(roles) != 1:
            _, best, distance = tree.find(face.center)
            raise ValueError(
                f"{name} face {face.index} has {len(roles)} paint matches "
                f"(nearest {distance:.6g} m, area {face.area:.6g} vs {faces[best][1]:.6g})."
            )
        result.append(roles.pop())
    return result


def align_boot(obj, rig):
    side = obj.name[-1]
    points = world_vertices(obj)
    rim = max(p.z for p in points)
    ankle = bone_head(rig, f"foot.{side}")
    knee = bone_head(rig, f"shin.{side}")
    rim_target = ankle.lerp(knee, (BOOT_RIM - ankle.z) / (knee.z - ankle.z))
    ankle_delta = ankle.xy - band_center(points, 2, ankle.z, 0.025, (0, 1))
    rim_delta = rim_target.xy - band_center(points, 2, rim - 0.025, 0.025, (0, 1))
    # Open-sided scans lack the back half of a cuff. Keep the front panel in
    # front of the wooden shin even when the scan's bounding center sits forward.
    ankle_front = percentile([p.y for p in section(points, 2, ankle.z, 0.025)], 0.02)
    rim_front = percentile([p.y for p in section(points, 2, rim - 0.025, 0.025)], 0.02)
    ankle_delta.y = min(ankle_delta.y, ankle.y - 0.12 - ankle_front)
    rim_delta.y = min(rim_delta.y, rim_target.y - 0.11 - rim_front)
    for point in points:
        z = point.z
        offset = ankle_delta.lerp(rim_delta, smooth_between(z, ankle.z, rim))
        point.x += offset.x
        # Blend the shaft correction out through the toe and sole.
        heel = smooth_between(point.y, -0.23, -0.04)
        point.y += offset.y * max(heel, smooth_between(z, 0.07, ankle.z - 0.025))
        if z > ankle.z:
            point.z = ankle.z + (z - ankle.z) * (BOOT_RIM - ankle.z) / (rim - ankle.z)
    apply_world_vertices(obj, points)


def align_glove(obj, rig):
    side = "L" if obj.name == "Red_Gauntlet" else obj.name[-1]
    sign = 1 if side == "L" else -1
    points = world_vertices(obj)
    longitudinal = [p.x * sign for p in points]
    start, end = (percentile(longitudinal, q) for q in (0.02, 0.98))
    elbow = bone_head(rig, f"forearm.{side}")
    wrist = bone_head(rig, f"hand.{side}")
    inner = band_center(points, 0, sign * (start + 0.024), 0.016, (1, 2))
    outer = band_center(points, 0, sign * (end - 0.019), 0.016, (1, 2))
    for point in points:
        t = (point.x * sign - start) / (end - start)
        offset = elbow.yz.lerp(wrist.yz, t) - inner.lerp(outer, t)
        point.x = sign * (CUFF_START + t * (CUFF_END - CUFF_START))
        point.y += offset.x
        point.z += offset.y
    apply_world_vertices(obj, points)


def fit_blue_sleeve(obj):
    # Keep the lined sleeve's slight underlap at the inner cuff.
    points = world_vertices(obj)
    for point in points:
        if abs(point.x) > 0.36 and 1.32 < point.z < 1.66:
            point.x *= 1 - 0.022 * smooth_between(abs(point.x), 0.36, 0.469)
    apply_world_vertices(obj, points)


def collection_name(outfit, slot):
    return f"{outfit} | {slot}"


def update_outfit(outfit, rig):
    bpy.context.window.view_layer = bpy.context.scene.view_layers[outfit]
    bpy.context.view_layer.update()
    parent = bpy.data.collections[f"Armor | {outfit}"]
    wearables = parent.children[collection_name(outfit, "Wearables")]
    props = parent.children[collection_name(outfit, PROPS)]
    wearables.name = collection_name(outfit, HEAD_TORSO)
    gloves = bpy.data.collections.new(collection_name(outfit, GLOVES))
    boots = bpy.data.collections.new(collection_name(outfit, BOOTS))
    for slot in (gloves, boots):
        parent.children.link(slot)
    for obj in list(wearables.objects):
        if obj.name in BODY_NAMES[outfit]:
            if obj.name == "Blue_Chest":
                fit_blue_sleeve(obj)
            continue
        if "_Boot_" in obj.name:
            align_boot(obj, rig)
            slot = boots
        elif any(tag in obj.name for tag in ("_Bracer_", "_Glove_", "_Gauntlet")):
            align_glove(obj, rig)
            slot = gloves
        elif obj.name.endswith("_Grapple"):
            slot = props
        else:
            raise ValueError(f"Unexpected piece: {obj.name}")
        slot.objects.link(obj)
        wearables.objects.unlink(obj)


def set_mix(layer, body, gloves, boots):
    selections = {HEAD_TORSO: body, GLOVES: gloves, BOOTS: boots, PROPS: body}
    root = layer.layer_collection
    for outfit in SETS:
        parent = root.children[f"Armor | {outfit}"]
        parent.exclude = False
        for slot, selected in selections.items():
            parent.children[collection_name(outfit, slot)].exclude = outfit != selected
    bpy.context.view_layer.update()


def set_pose(scene, rig, clip=None, position=0):
    if clip is None:
        rig.data.pose_position = "REST"
        clip = CLIPS[0]
    else:
        rig.data.pose_position = "POSE"
    action = bpy.data.actions[clip]
    rig.animation_data.action = action
    rig.animation_data.action_slot = next(
        (slot for slot in action.slots if rig.name in slot.name_display), action.slots[0]
    )
    scene.frame_start, scene.frame_end = map(round, action.frame_range)
    scene.frame_set(round(scene.frame_start + position * (scene.frame_end - scene.frame_start)))


def set_review_view(scene):
    bpy.context.window.view_layer = scene.view_layers["Base"]
    camera = scene.camera
    point_camera(camera, ANGLES["three-quarter"])
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_location = Vector((0, 0, 0.96))
                space.region_3d.view_rotation = camera.rotation_euler.to_quaternion()
                space.region_3d.view_distance = 3.4
                space.shading.type = "MATERIAL"
                space.overlay.show_overlays = False


def point_camera(camera, direction):
    aim = Vector((0, 0, 0.96))
    camera.location = aim + Vector((*direction, 0.07)).normalized() * 8
    camera.rotation_euler = (aim - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 2.63


def check_mix(scene):
    layer = scene.view_layers["Custom Mix"]
    bpy.context.window.view_layer = layer
    # Each torso is tried with every glove and every boot set.
    for body in SETS:
        for offset, gloves in enumerate(SETS):
            boots = SETS[(SETS.index(body) + offset) % len(SETS)]
            set_mix(layer, body, gloves, boots)
            for outfit in SETS:
                visible_body = {name for name in BODY_NAMES[outfit] if name in layer.objects}
                assert visible_body == (BODY_NAMES[outfit] if outfit == body else set()), visible_body
            for slot, outfit in ((GLOVES, gloves), (BOOTS, boots), (PROPS, body)):
                for candidate in SETS:
                    slot_objects = bpy.data.collections[collection_name(candidate, slot)].objects
                    assert all((obj.name in layer.objects) == (candidate == outfit) for obj in slot_objects)
    set_mix(layer, "Base", "Base", "Base")


def audit(scene, rig):
    report = {}
    rest_points = {}
    for outfit in SETS:
        layer = scene.view_layers[outfit]
        bpy.context.window.view_layer = layer
        bpy.context.view_layer.update()
        depsgraph = bpy.context.evaluated_depsgraph_get()
        results = report[outfit] = {"gloves": {}, "boots": {}, "shader_slots": {}}
        rest_points[outfit] = {}
        for slot in (HEAD_TORSO, GLOVES, BOOTS, PROPS):
            for obj in bpy.data.collections[collection_name(outfit, slot)].objects:
                assert obj.name in layer.objects, obj.name
                assert any(m.type == "ARMATURE" and m.object == rig for m in obj.modifiers), obj.name
                assert all(s.material and s.material.node_tree for s in obj.material_slots), obj.name
                assigned_slots = set(face_indices(obj.data, "material_index"))
                assert len(assigned_slots) == len(obj.material_slots), (obj.name, assigned_slots)
                results["shader_slots"][obj.name] = [s.material.name for s in obj.material_slots]
                points = world_vertices(obj, obj.evaluated_get(depsgraph).matrix_world)
                rest_points[outfit][obj.name] = points[0]
                if slot == BOOTS:
                    sole, rim = min(p.z for p in points), max(p.z for p in points)
                    assert abs(sole) < 1e-4 and abs(rim - BOOT_RIM) < 1e-4, obj.name
                    results["boots"][obj.name] = [round(sole, 3), round(rim, 3)]
                elif slot == GLOVES:
                    limits = [percentile([abs(p.x) for p in points], q) for q in (0.02, 0.98)]
                    assert math.dist(limits, (CUFF_START, CUFF_END)) < 1e-4, (obj.name, limits)
                    results["gloves"][obj.name] = [round(v, 3) for v in limits]
        assert set(BODY_NAMES[outfit]) == {obj.name for obj in bpy.data.collections[collection_name(outfit, HEAD_TORSO)].objects}
    for outfit, rest in rest_points.items():
        check_motion(scene, rig, scene.view_layers[outfit], rest)
    check_mix(scene)
    return report


def check_motion(scene, rig, layer, rest):
    bpy.context.window.view_layer = layer
    objects = [layer.objects[name] for name in rest]
    for clip in CLIPS:
        for position in (0.2, 0.5, 0.8):
            set_pose(scene, rig, clip, position)
            depsgraph = bpy.context.evaluated_depsgraph_get()
            for obj in objects:
                posed = obj.evaluated_get(depsgraph)
                point = posed.matrix_world @ posed.data.vertices[0].co
                distance = (point - rest[obj.name]).length
                assert math.isfinite(distance) and distance < 3, (obj.name, clip, distance)
                if position == 0.5:
                    assert distance > 1e-4, (obj.name, clip)
    set_pose(scene, rig)


def render_review(scene, rig, folder):
    folder.mkdir(parents=True, exist_ok=True)
    scene.render.resolution_x = 530
    scene.render.resolution_y = 500
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True

    def render(name, angle):
        point_camera(scene.camera, ANGLES[angle])
        scene.render.filepath = str(folder / f"{name}.png")
        bpy.ops.render.render(write_still=True)

    for outfit in SETS:
        bpy.context.window.view_layer = scene.view_layers[outfit]
        set_pose(scene, rig)
        for angle in ANGLES:
            render(f"{outfit}_{angle}", angle)
        for clip, name in zip(CLIPS, ("idle", "run", "slash"), strict=True):
            set_pose(scene, rig, clip, 0.5)
            render(f"{outfit}_{name}", "three-quarter")
    layer = scene.view_layers["Custom Mix"]
    bpy.context.window.view_layer = layer
    for body, gloves, boots in MIXES:
        set_mix(layer, body, gloves, boots)
        set_pose(scene, rig, CLIPS[0], 0.5)
        render(f"Mix_{body}_{gloves}_{boots}", "three-quarter")


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--apply", action="store_true")
    args.add_argument("--from-checkpoint", type=Path)
    args.add_argument("--recover-paint", action="store_true")
    args.add_argument("--renders", type=Path)
    args.add_argument("--report", type=Path)
    options = args.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    working_file = Path(bpy.data.filepath)
    assert working_file.name == "Threadborne_Gear_Fitting.blend"
    if (options.from_checkpoint or options.recover_paint) and not options.apply:
        args.error("--from-checkpoint and --recover-paint require --apply")
    maps = {}
    if options.recover_paint:
        maps, red_sword_painter = rebuild_paint_maps(working_file.parent / "tools" / "build_review_set.py")
    if options.from_checkpoint or maps:
        bpy.ops.wm.open_mainfile(filepath=str((options.from_checkpoint or working_file).resolve()))
    scene = bpy.context.scene
    rig = bpy.data.objects["Threadborne_Rig"]
    set_pose(scene, rig)
    if options.apply:
        assert not scene.get(READY), "This file already has the shared fit adjustment."
        if maps:
            restore_paint_maps(maps, red_sword_painter)
        for outfit in SETS:
            update_outfit(outfit, rig)
        scene[READY] = "Torso and head switch together. Opening heights checked in Rest Position."
    report = audit(scene, rig)
    if options.report:
        options.report.parent.mkdir(parents=True, exist_ok=True)
        options.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if options.apply:
        set_review_view(scene)
        if bpy.context.preferences.filepaths.save_version == 0:
            bpy.context.preferences.filepaths.save_version = 1
        bpy.ops.wm.save_as_mainfile(filepath=str(working_file))
    if options.renders:
        render_review(scene, rig, options.renders.resolve())
    print("Verified four outfits, sixteen mixed combinations, and three clips per outfit.")


if __name__ == "__main__":
    main()
