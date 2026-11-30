"""Bake the painted Blue Chest to textures and export a runtime GLB.

Opens the painted .blend, bakes base colour / roughness / normal / metallic
from the procedural shaders into a 2K atlas, packs a glTF metallic-roughness
map, renders a baked-look check and writes a GLB.

Run with Blender 5.2 --background --factory-startup --python
tools/art/bake_blue_chest.py -- <painted.blend> <out-dir> <glb-out>
"""

import os
import struct
import sys
import zlib

import bpy
import numpy as np
from mathutils import Vector


RES = 2048


def activate_image_nodes(ob, image):
    for slot in ob.material_slots:
        mat = slot.material
        nt = mat.node_tree
        node = nt.nodes.get("BAKE_TARGET")
        if node is None:
            node = nt.nodes.new("ShaderNodeTexImage")
            node.name = "BAKE_TARGET"
            node.location = (-1200, 520)
        node.image = image
        # Blender 5.2 only accepts the bake target through nodes.active; touching
        # per-node selection here makes the bake silently skip the node.
        nt.nodes.active = node


def bake(scene, bake_type, image, **flags):
    activate_image_nodes(scene.objects["Blue_Chest"], image)
    bake_settings = scene.render.bake
    bake_settings.use_selected_to_active = False
    bake_settings.margin = 8
    try:
        bake_settings.margin_type = "ADJACENT_FACES"
    except (AttributeError, TypeError):
        pass
    for key in ("use_pass_direct", "use_pass_indirect", "use_pass_color"):
        if hasattr(bake_settings, key):
            setattr(bake_settings, key, flags.get(key, False))
    bpy.ops.object.bake(type=bake_type)
    print(f"baked {bake_type} -> {image.name}")


def metallic_bake(scene, ob, image):
    """Bake per-material metallic into an image by swapping in emitters."""
    saved = []
    for slot in ob.material_slots:
        mat = slot.material
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        surface = out.inputs["Surface"]
        from_socket = surface.links[0].from_socket if surface.is_linked else None
        metal = bsdf.inputs["Metallic"].default_value
        emit = nt.nodes.new("ShaderNodeEmission")
        emit.name = "METAL_EMIT"
        emit.inputs["Color"].default_value = (metal, metal, metal, 1.0)
        emit.inputs["Strength"].default_value = 1.0
        saved.append((nt, out, from_socket, emit))
        for link in list(surface.links):
            nt.links.remove(link)
        nt.links.new(emit.outputs["Emission"], surface)

    bake(scene, "EMIT", image)

    for nt, out, from_socket, emit in saved:
        surface = out.inputs["Surface"]
        for link in list(surface.links):
            nt.links.remove(link)
        nt.nodes.remove(emit)
        if from_socket is not None:
            nt.links.new(from_socket, surface)
    print(f"metallic range baked from {len(saved)} materials")


def save_image(image, path):
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    print(f"saved {path}")


def write_png(path, rgb):
    """Minimal 8-bit RGB PNG writer (top-down rows), no external dependencies."""
    h, w, _ = rgb.shape
    raw = b"".join(b"\x00" + rgb[y].tobytes() for y in range(h))

    def chunk(tag, data):
        body = struct.pack(">I", len(data)) + tag + data
        return body + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 6))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as handle:
        handle.write(png)
    print(f"saved {path}")


def pack_metallic_roughness(rough_img, metal_img, out_path):
    def pixels(img):
        w, h = img.size
        buf = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(buf)   # a plain list round-trip silently drops 2K data
        return buf.reshape(h, w, 4)

    rough = pixels(rough_img)
    metal = pixels(metal_img)
    h, w = rough.shape[:2]
    for name, arr in (("roughness", rough), ("metallic", metal)):
        print(f"{name} baked channels: R {arr[..., 0].mean():.3f} G {arr[..., 1].mean():.3f} "
              f"B {arr[..., 2].mean():.3f} (R range {arr[..., 0].min():.3f}..{arr[..., 0].max():.3f})")

    orm = np.full((h, w, 3), 255, dtype=np.uint8)          # R: unused occlusion
    orm[..., 1] = np.clip(rough[..., 0] * 255.0, 0, 255).astype(np.uint8)
    orm[..., 2] = np.clip(metal[..., 0] * 255.0, 0, 255).astype(np.uint8)
    write_png(out_path, orm[::-1])                          # Blender pixels are bottom-up
    return orm


def verify_baked_material(me):
    """Fail loudly if the exported material lost its textures or UVs."""
    problems = []
    if not me.uv_layers:
        problems.append("no UV layer")
    if len(me.materials) != 1:
        problems.append(f"expected 1 baked material, found {len(me.materials)}")
    else:
        mat = me.materials[0]
        images = [n.image for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"]
        if len(images) != 3:
            problems.append(f"expected 3 texture nodes, found {len(images)}")
        for img in images:
            if img is None or img.size[0] == 0:
                problems.append("empty texture node")
            else:
                print(f"material texture: {img.name} {tuple(img.size)}")
    loose = [p.index for p in me.polygons if p.material_index != 0]
    if loose:
        problems.append(f"{len(loose)} faces off the baked material")
    if problems:
        raise SystemExit("baked material check failed: " + "; ".join(problems))
    print(f"baked material check passed: {len(me.polygons)} faces, "
          f"{len(me.uv_layers)} UV layer")


def build_baked_material(base_img, orm_img, normal_img):
    mat = bpy.data.materials.new("TB_BlueChest_Baked")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (600, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (300, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = base_img
    tex.location = (-400, 200)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    orm = nt.nodes.new("ShaderNodeTexImage")
    orm.image = orm_img
    orm.location = (-400, -100)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    sep.location = (-100, -100)
    nt.links.new(orm.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

    nm = nt.nodes.new("ShaderNodeTexImage")
    nm.image = normal_img
    nm.location = (-400, -400)
    nrm = nt.nodes.new("ShaderNodeNormalMap")
    nrm.location = (-100, -400)
    nt.links.new(nm.outputs["Color"], nrm.inputs["Color"])
    nt.links.new(nrm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def setup_studio(scene):
    """The painted .blend stores no lights or camera, so build a review studio."""
    if scene.camera is None:
        cam_data = bpy.data.cameras.new("BakedCam")
        cam_data.type = "ORTHO"
        cam = bpy.data.objects.new("BakedCam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
    if scene.world is None:
        scene.world = bpy.data.worlds.new("BakedStudio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.04, 0.045, 0.055, 1)
    bg.inputs[1].default_value = 1.0
    for name, loc, energy, size, tint in (
        ("Key", (2.4, -3.4, 3.0), 1100, 2.6, (1.0, 0.97, 0.92)),
        ("Fill", (-3.4, -2.2, 1.2), 380, 3.4, (0.85, 0.9, 1.0)),
        ("Rim", (-0.6, 3.6, 2.4), 800, 2.4, (0.9, 0.95, 1.0)),
        ("Bounce", (0.0, -2.0, -0.6), 120, 3.0, (1.0, 1.0, 1.0)),
    ):
        if bpy.data.objects.get(name):
            continue
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.size = size
        ld.color = tint
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0.62)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)


def render_check(scene, out_path):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.render.resolution_x = 640
    scene.render.resolution_y = 880
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Punchy"
    except TypeError:
        scene.view_settings.view_transform = "AgX"
    setup_studio(scene)
    cam = scene.camera
    cam.data.ortho_scale = 1.16
    cam.location = Vector((0, -4.0, 0.5))
    cam.rotation_euler = (1.5707963, 0, 0)
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print(f"wrote {out_path}")


def render_sleeve_check(scene, out_path):
    """Close view into a bell sleeve, to see what the interior reads as once baked."""
    cam = scene.camera
    cam.data.ortho_scale = 0.42
    cam.location = Vector((-1.1, -3.6, 0.92))
    cam.rotation_euler = (Vector((-0.18, 0.0, 0.84)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x = 640
    scene.render.resolution_y = 640
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print(f"wrote {out_path}")


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    blend, out_dir, glb_out = (os.path.abspath(argv[i + 1]), os.path.abspath(argv[i + 2]),
                               os.path.abspath(argv[i + 3]))
    tex_dir = os.path.join(out_dir, "textures")
    os.makedirs(tex_dir, exist_ok=True)
    os.makedirs(os.path.dirname(glb_out), exist_ok=True)

    bpy.ops.wm.open_mainfile(filepath=blend)
    ob = bpy.data.objects["Blue_Chest"]
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)

    me = ob.data
    if not me.uv_layers:
        raise SystemExit("source has no UVs; run the paint pass first")

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4

    images = {}
    for name in ("base", "rough", "normal", "metal"):
        img = bpy.data.images.new(f"TB_BlueChest_{name}", width=RES, height=RES,
                                  alpha=False, float_buffer=False, is_data=name != "base")
        if name != "base":
            img.colorspace_settings.name = "Non-Color"
        images[name] = img

    bake(scene, "DIFFUSE", images["base"], use_pass_color=True)
    bake(scene, "ROUGHNESS", images["rough"])
    bake(scene, "NORMAL", images["normal"])
    metallic_bake(scene, ob, images["metal"])

    base_path = os.path.join(tex_dir, "blue_chest_basecolor.png")
    normal_path = os.path.join(tex_dir, "blue_chest_normal.png")
    orm_path = os.path.join(tex_dir, "blue_chest_orm.png")
    save_image(images["base"], base_path)
    save_image(images["normal"], normal_path)
    pack_metallic_roughness(images["rough"], images["metal"], orm_path)

    # Build the exported material from the files on disk so the GLB embeds
    # exactly the textures that were reviewed.
    base_tex = bpy.data.images.load(base_path)
    normal_tex = bpy.data.images.load(normal_path)
    normal_tex.colorspace_settings.name = "Non-Color"
    orm_tex = bpy.data.images.load(orm_path)
    orm_tex.colorspace_settings.name = "Non-Color"

    baked = build_baked_material(base_tex, orm_tex, normal_tex)
    me.materials.clear()
    me.materials.append(baked)
    for poly in me.polygons:
        poly.material_index = 0

    verify_baked_material(me)
    render_check(scene, os.path.join(out_dir, "baked_front.png"))
    render_sleeve_check(scene, os.path.join(out_dir, "baked_sleeve.png"))

    bpy.ops.export_scene.gltf(
        filepath=glb_out,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_image_format="AUTO",
        export_texture_dir="",
    )
    size = os.path.getsize(glb_out)
    print(f"exported {glb_out} ({size / 1024:.0f} KB)")


main()
