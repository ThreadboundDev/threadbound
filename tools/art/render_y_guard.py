"""Blender 5.2 Cycles study, one isolated Y pose or a 60 Hz capture sequence.

Generate pose.bin, pose.json and dyes.png with capture_y_guard.gd first.
Run in a factory-startup background Blender with GUARD_REVIEW_DIR set.
No fitting file is opened or saved. The dye projection is view dependent.
"""
import json
import os
import time
from pathlib import Path

import bpy
from mathutils import Vector
import numpy as np


work = Path(os.environ["GUARD_REVIEW_DIR"])
sequence = bool(os.getenv("GUARD_MOTION"))
start = int(os.getenv("GUARD_FIRST", "0"))
end = int(os.getenv("GUARD_END", "204"))
root = work/"poses"/f"{start:04d}" if sequence else work
meta = json.loads((root/"pose.json").read_text())
width, height = meta["w"], meta["h"]
samples = int(os.getenv("GUARD_SAMPLES", "64"))
assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
device_name = os.getenv("GUARD_HIP")
if device_name:
    pref = bpy.context.preferences.addons["cycles"].preferences
    pref.compute_device_type = "HIP"
    for device in pref.get_devices_for_type("HIP"):
        device.use = device.type == "HIP" and device_name in device.name
    assert any(dev.use for dev in pref.devices if dev.type == "HIP")
    scene.cycles.device = "GPU"
    scene.cycles.denoising_use_gpu = False
if sequence:
    scene.render.use_persistent_data = True
scene.cycles.samples = samples
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 4
scene.cycles.diffuse_bounces = 3
scene.cycles.glossy_bounces = 2
scene.cycles.sample_clamp_indirect = 2.0
scene.render.resolution_x, scene.render.resolution_y = width, height
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.file_format = "OPEN_EXR"
scene.render.image_settings.color_depth = "32"
bpy.ops.object.camera_add(location=(0, 0, 0))
camera = bpy.context.object
scene.camera = camera
camera.data.type = "ORTHO"
camera.data.ortho_scale = meta["height"]
scene.world = bpy.data.worlds.new("Cool bounce")
scene.world.color = (.23, .24, .31)


def area(name, location, size, energy, color):
    bpy.ops.object.light_add(type="AREA", location=location)
    ob = bpy.context.object
    ob.name = name
    ob.data.shape = "DISK"
    ob.data.size = size
    ob.data.energy = energy
    ob.data.color = color
    ob.rotation_euler = (Vector((0, -.3, -7))-ob.location).to_track_quat("-Z", "Y").to_euler()


area("Warm key", (-1.85, 2.8, -4.65), 1.38, 411, (1., .90, .77))
area("Porcelain fill", (2.3, .50, -5.4), 2.25, 124, (.82, .88, 1.))
area("Cool edge", (1.22, 1.7, -8.1), 1.05, 288, (.79, .88, 1.))
area("Floor return", (-.65, -2.5, -5.55), 1.8, 46, (1., .71, .49))
dyes = bpy.data.images.load(str(root/"dyes.png"))


def material(name, roughness, specular):
    mat = bpy.data.materials.new(name)
    tree = mat.node_tree
    link = tree.links.new
    new = tree.nodes.new
    shader = tree.nodes.get("Principled BSDF")
    coords = new("ShaderNodeTexCoord")
    pigment = new("ShaderNodeTexImage")
    pigment.image = dyes
    # Back-facing and occluded surfaces participate in the bounce light,
    # but do not pick up the pigment projected onto a different front face.
    link(coords.outputs["Window"], pigment.inputs["Vector"])
    rays = new("ShaderNodeLightPath")
    mix = new("ShaderNodeMixRGB")
    mix.inputs[1].default_value = (.19, .15, .12, 1.)
    link(rays.outputs["Is Camera Ray"], mix.inputs[0])
    link(pigment.outputs["Color"], mix.inputs[2])
    # Contact shading around the layered cloth, sockets and mask strap.
    cavity = new("ShaderNodeAmbientOcclusion")
    cavity.samples = 5
    cavity.inputs["Distance"].default_value = .064
    contact = new("ShaderNodeMixRGB")
    contact.blend_type = "MULTIPLY"
    contact.inputs[0].default_value = .52
    link(mix.outputs[0], contact.inputs[1])
    link(cavity.outputs["Color"], contact.inputs[2])
    link(contact.outputs[0], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Specular IOR Level"].default_value = specular
    return mat


paints = {
    1: material("Waxed wood", .59, .19),
    2: material("Linen", .88, .08),
    3: material("Porcelain", .34, .34),
    4: material("Oiled leather", .64, .16),
    5: material("Blade", .31, .45),
    6: material("Shield", .69, .17),
}


def category(part):
    if part == "ReviewCuffs":
        return 2
    if part == "Porcelain":
        return 3
    if "Sword" in part:
        return 5
    if "Shield" in part:
        return 6
    return 4 if part.startswith(("Base_", "Grapple")) else 1


surfaces = []


def build():
    with open(root/"pose.bin", "rb") as file:
        for name, count, size in meta["parts"]:
            pos = np.fromfile(file, "<f4", 3*count).reshape(-1, 3)
            normals = np.fromfile(file, "<f4", 3*count).reshape(-1, 3)
            faces = np.fromfile(file, "<u4", size).reshape(-1, 3)[:, ::-1]
            mesh = bpy.data.meshes.new(name)
            surfaces.append(mesh)
            mesh.from_pydata(pos.tolist(), [], faces.tolist())
            mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), dtype=bool))
            mesh.normals_split_custom_set_from_vertices(normals.tolist())
            obj = bpy.data.objects.new(name, mesh)
            obj.pass_index = category(name)
            mesh.materials.append(paints[obj.pass_index])
            scene.collection.objects.link(obj)
        assert not file.read(1)


def update_pose():
    assert json.loads((root/"pose.json").read_text()) == meta
    dyes.filepath = str(root/"dyes.png")
    dyes.reload()
    with open(root/"pose.bin", "rb") as file:
        for mesh, (_, count, size) in zip(surfaces, meta["parts"], strict=True):
            pos = np.fromfile(file, "<f4", 3*count)
            normals = np.fromfile(file, "<f4", 3*count).reshape(-1, 3)
            file.seek(size*4, 1)
            mesh.vertices.foreach_set("co", pos)
            mesh.update()
            mesh.normals_split_custom_set_from_vertices(normals.tolist())
        assert not file.read(1)


def geometry_pass():
    # Camera-space normal XY and linear depth packed with a material ID.
    # A separate single center sample preserves hard depth breaks for ink.
    mat = bpy.data.materials.new("Ink guides")
    tree = mat.node_tree
    tree.nodes.clear()
    new = tree.nodes.new
    link = tree.links.new

    def mad(source, factor, add):
        node = new("ShaderNodeMath")
        node.operation = "MULTIPLY_ADD"
        link(source, node.inputs[0])
        node.inputs[1].default_value = factor
        node.inputs[2].default_value = add
        return node.outputs[0]

    geom = new("ShaderNodeNewGeometry")
    normal = new("ShaderNodeSeparateXYZ")
    position = new("ShaderNodeSeparateXYZ")
    link(geom.outputs["Normal"], normal.inputs[0])
    link(geom.outputs["Position"], position.inputs[0])
    combined = new("ShaderNodeCombineXYZ")
    for i in [0, 1]:
        link(mad(normal.outputs[i], .5, .5), combined.inputs[i])
    depth = new("ShaderNodeMath")
    depth.operation = "ADD"
    link(mad(position.outputs["Z"], .33, 2.81), depth.inputs[0])
    link(new("ShaderNodeObjectInfo").outputs["Object Index"], depth.inputs[1])
    link(depth.outputs[0], combined.inputs[2])
    emit = new("ShaderNodeEmission")
    link(combined.outputs[0], emit.inputs["Color"])
    link(emit.outputs[0], new("ShaderNodeOutputMaterial").inputs["Surface"])
    return mat


def use_guides(mat):
    scene.view_layers[0].material_override = mat
    scene.cycles.samples = 1
    scene.cycles.use_denoising = False
    scene.cycles.use_adaptive_sampling = False
    scene.render.filter_size = .12


def render(name):
    scene.render.filepath = str(root/(name+".exr"))
    bpy.ops.render.render(write_still=True)


def align_projection(y):
    # The live display can apply a vertical grounding correction between
    # skeleton sampling and drawing. Match the actual dye camera, preserving
    # world lighting, skinning and the spacing between every rigid part.
    low, high = np.inf, -np.inf
    with open(root/"pose.bin", "rb") as file:
        for _, count, size in meta["parts"]:
            pts = np.fromfile(file, "<f4", count*3).reshape(-1, 3)
            file.seek(count*12, 1)
            visible = pts[np.fromfile(file, "<u4", size), 1]
            low, high = min(low, visible.min()), max(high, visible.max())
    scale = height/meta["height"]
    bottom = low*scale + height/2 - y.min()
    top = high*scale + height/2 - (y.max()+1)
    if abs(top-bottom) > 2.0:
        raise ValueError(f"Pose and dye silhouettes disagree at {root}")
    offset = (bottom+top)*.5
    camera.location.y = offset/scale if abs(offset) > .9 else 0.


def set_border():
    # Restrict ray tracing to the visible subject plus padding for the
    # denoiser. Window coordinates and the full 1600 x 1800 output remain fixed.
    data = np.empty(width*height*4, np.float32)
    dyes.pixels.foreach_get(data)
    y, x = np.where(data.reshape(height, width, 4)[:, :, 3] > 0.)
    align_projection(y)
    r = scene.render
    r.use_border = True
    r.use_crop_to_border = False
    r.border_min_x = max(0, x.min()-32)/width
    r.border_max_x = min(width, x.max()+32)/width
    r.border_min_y = max(0, y.min()-32)/height
    r.border_max_y = min(height, y.max()+32)/height


def render_pair(guide):
    if sequence:
        set_border()
    scene.view_layers[0].material_override = None
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.use_denoising = True
    scene.render.filter_size = 1.5
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_depth = "32"
    render("beauty")
    use_guides(guide)
    render("guides")


def pixels(name):
    image = bpy.data.images.load(str(root/(name+".exr")))
    rgba = np.empty((height, width, 4), dtype=np.float32)
    image.pixels.foreach_get(rgba.ravel())
    bpy.data.images.remove(image)
    return rgba


def png(name, color, coverage):
    image = bpy.data.images.new(name, width, height, alpha=True, float_buffer=True)
    rgba = np.zeros((height, width, 4), dtype=np.float32)
    rgba[:, :, :3] = color*coverage[:, :, None]
    rgba[:, :, 3] = coverage
    image.pixels.foreach_set(rgba.ravel())
    image.update()
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_depth = "8"
    output = work/"prints"/(root.name+".png") if sequence else root/(name+".png")
    image.save_render(str(output), scene=scene)
    bpy.data.images.remove(image)


def band(x, a, b):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def shift(values, offset):
    return np.roll(values, offset, (0, 1))


neighbours = [(0, 1), (1, 0), (-1, 0), (0, -1)]


def broaden(field, amount=1):
    for _ in range(amount):
        field = np.maximum.reduce([field] + [shift(field, d) for d in neighbours])
    return field


def soften(field):
    return (field*4+sum(shift(field, d) for d in neighbours))*.125


def brush_strokes(shape, seed):
    # Anisotropic pen pressure. Long marks and shorter flecks share the
    # diagonal of the light. Keep the pigment stable across repeated bakes.
    rng = np.random.default_rng(seed)
    h, w = shape
    y, x = np.mgrid[:h, :w].astype(np.float32)
    def paper(a, b, skew):
        u = (x+skew*y)/a
        v = (y-skew*x)/b
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        tx, ty = band(u-i, 0, 1), band(v-j, 0, 1)
        grain = rng.random((1024, 1024), dtype=np.float32)-.5
        def row(k):
            return (1-tx)*grain[k%1024, i%1024]+tx*grain[k%1024, (i+1)%1024]
        return (1-ty)*row(j)+ty*row(j+1)
    return (.74*paper(18, 2.4, .43)+.62*paper(6, 1.2, .45)+.38*paper(28, 8, -.31)).astype(np.float32)


def compose():
    beauty = pixels("beauty")
    guides = pixels("guides")
    coverage = beauty[:, :, 3]
    lit = beauty[:, :, :3]/np.maximum(coverage[:, :, None], .01)
    part = np.floor(guides[:, :, 2]).astype(int)
    z = (guides[:, :, 2]-part-.5)/.33
    nx, ny = (guides[:, :, i]*2-1 for i in range(2))
    print("Pass", np.unique(part, return_counts=True), np.percentile(lit[coverage>.99], [10,50,90,99], axis=0))
    # Roll off the key and rim before the Standard sRGB display transform.
    exposed = lit * np.array([.54, .59, .65], dtype=np.float32)
    graded = np.minimum(exposed,.51)+.475*(1.-np.exp(-np.maximum(exposed-.51,0.)/.475))

    # Work on the occupied region of the camera, preserving the exact full-frame
    # origin and alpha. All derivatives are from the rendered geometry guides.
    rows, cols = np.nonzero(coverage)
    roi = (slice(rows.min()-16, rows.max()+17), slice(cols.min()-16, cols.max()+17))
    part, z, nx, ny = (a[roi] for a in (part, z, nx, ny))
    rgb = graded[roi]
    inside = part > 0
    marks = brush_strokes(part.shape, 821)
    nz = np.sqrt(np.clip(1.-nx*nx-ny*ny, 0., 1.))
    cut = np.zeros_like(nx)
    fold = np.zeros_like(nx)
    for step in neighbours:
        other = shift(part, step)
        dz = abs(z-shift(z, step))
        boundary = (part != other) & (other > 0)
        gap = band(dz, .012, .048)*(other > 0)
        turn = 1.-nx*shift(nx,step)-ny*shift(ny,step)-nz*shift(nz,step)
        cut = np.maximum(cut, np.maximum(boundary, gap))
        fold = np.maximum(fold, band(turn, .079, .40)*(other > 0))

    # Retain the same weapon separation in both treatments. The normal Godot
    # composite supplies the outer perimeter of the entire figure in both.
    behind = np.zeros_like(nx)
    for code, radius in [(5, 4), (6, 3)]:
        # Ink may spread onto surfaces behind the weapon, never over the fingers.
        weapon = part == code
        front_z = broaden(np.where(weapon, z, -5.), radius)
        behind = np.maximum(behind, (~weapon)*inside*band(front_z-z, -.006, .018))
    weapon_pen = soften(behind)[:, :, None]
    pen_color = np.array([.008, .004, .008], dtype=np.float32)
    clean = graded.copy()
    clean[roi] = rgb*(1.-weapon_pen)+pen_color*weapon_pen
    if not sequence:
        png("cycles", clean, coverage)

    # Push cool reflected shadows and carve lit planes out of the ray-traced
    # result. Compress broad midtones into wash values with feathered borders.
    lum = np.maximum(rgb @ np.array([.213, .715, .072], dtype=np.float32), .001)
    value = np.sqrt(lum)
    relief = value-soften(soften(soften(value)))
    tone = np.clip(value+marks*.043+relief*.43, 0., 1.)
    wash = .032+.145*band(tone,.08,.16)+.12*band(tone,.20,.29)+.14*band(tone,.30,.39)
    wash += .146*band(tone,.43,.53)+.175*band(tone,.58,.72)+.225*band(tone,.77,.95)
    amount = np.where(part == 3, .14, .55)
    density = tone*(1.-amount)+wash*amount
    color = rgb * np.clip(density*density/lum, .32, 1.8)[:, :, None]
    cool = np.array([.63, .72, .87])
    light = np.array([1.09, 1.12, 1.13])
    color *= cool+(light-cool)*band(tone,.18,.70)[:, :, None]
    color[part == 3] = rgb[part == 3]*np.array([1., .94, .85])
    color[part == 1] *= .94
    color += (.135*band(marks+relief,.24,.52)*band(tone,.36,.94))[:, :, None]
    # A broken line where smooth forms bend away and a crisp line at overlaps.
    pressure = np.clip(.54-.26*ny+.22*nx+.34*marks,.12,.96)
    edge = np.maximum(cut, fold*.73)
    soft = soften(edge)
    fine = np.maximum(soft,broaden(soft)*pressure*.85)
    line = np.maximum(fine, band(.35+.16*marks-nz, .01,.31)*.78)
    # Retain narrow brass fasteners, grip and coil detail. A lighter
    # weight on fine hardware keeps neighboring contours from filling in.
    small = (part == 4) | (part == 5) | (part == 6)
    line *= np.where(small, .67, .91)
    line = np.maximum(line, weapon_pen[:, :, 0]) * inside
    line = np.clip(line*1.28, 0., .985)[:, :, None]
    illustration = graded.copy()
    illustration[roi] = color*(1.-line)+pen_color*line
    png("print", illustration, coverage)


if sequence:
    (work/"prints").mkdir(exist_ok=True)
compose_only = bool(os.getenv("GUARD_COMPOSE_ONLY"))
passes_only = bool(os.getenv("GUARD_PASSES_ONLY"))
if not compose_only:
    build()
    guide = geometry_pass()
for frame in range(start, end if sequence else start+1):
    if sequence:
        root = work/"poses"/f"{frame:04d}"
        if passes_only and (root/"passes.done").exists():
            continue
        needed = "passes.done" if compose_only else "dyes.png"
        for retry in range(1200):
            if (root/needed).exists():
                break
            time.sleep(.25)
        else:
            raise TimeoutError(root)
    if not compose_only:
        if frame != start:
            update_pose()
        render_pair(guide)
        if sequence:
            (root/'passes.done').touch()
    if not passes_only:
        compose()
    print("Rendered", frame, flush=True)
