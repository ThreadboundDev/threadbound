"""Paint and material the Blue Chest garment in Blender.

Assigns per-part materials to the imported Tripo mesh, builds procedural
leather / navy cloth / cream lining / brass shaders with dashed seam stitching,
saves an editable .blend and renders review views.

Run with Blender 5.2 --background --factory-startup --python
tools/art/paint_blue_chest.py -- <fbx> <out-dir> <blend-out>
"""

import math
import os
import sys

import bpy
from mathutils import Vector


# --- palette (sRGB hex, converted to linear for Principled inputs) -----------

SRGB = {
    "leather": (0x6B, 0x3B, 0x21),
    "leather_dark": (0x3E, 0x22, 0x12),
    "leather_hi": (0x8C, 0x53, 0x30),
    "navy": (0x2A, 0x34, 0x51),
    "navy_dark": (0x1E, 0x26, 0x3D),
    "navy_pants": (0x25, 0x2F, 0x45),
    "cream": (0xD8, 0xC2, 0x98),
    "brass": (0xC0, 0x8F, 0x45),
    "stitch": (0xD2, 0x9B, 0x4A),
}

# Connected components, largest first, as surveyed from the source FBX.
COMPONENT_ROLES = [
    "pants",        # 00 baggy legs, gathered at the ankle
    "leather",      # 01 vest shell including the two hip flaps
    "navy_under",   # 02 under-tunic band and placket visible at the opening
    "leather",      # 03 waist strap across the sash
    "collar",       # 04 standing collar
    "cuff",         # 05 cuff rim band, character right
    "cuff",         # 06 cuff rim band, character left
    "sash",         # 07 sash wrap, right half
    "sash",         # 08 sash wrap, left half
    "sleeve",       # 09 bell sleeve, character right
    "sleeve",       # 10 bell sleeve, character left
    "leather_dark", # 11 shoulder seam piping, character right
    "leather_dark", # 12 shoulder seam piping, character left
    "brass",        # 13 toggle clasp
    "brass",        # 14 toggle clasp
    "brass",        # 15 toggle clasp
    "sash",         # 16 hanging sash tail
    "leather_dark", # 17 back yoke seam
    "leather_dark", # 18 front placket seam
    "leather_dark", # 19 back diagonal seam, character left
    "leather_dark", # 20 back diagonal seam, character right
    "brass",        # 21 strap button
    "brass",        # 22 collar hook
    "leather_dark", # 23 collar detail tab
    "leather_dark", # 24 collar detail tab
    "leather_dark", # 25 placket detail
]

EXPECTED_VERTS = [
    6716, 2888, 2188, 1364, 1254, 973, 947, 873, 870, 757, 740, 579, 577,
    569, 565, 558, 550, 359, 317, 294, 293, 219, 211, 6, 6, 4,
]

SEAM_ATTR = "tb_seam"
SEAM_COMPONENTS = {1, 7, 8, 16}   # vest/flaps, sash halves and tail get hem stitching


def srgb_to_linear(hex_rgb):
    def channel(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(channel(c) for c in hex_rgb) + (1.0,)


def col(name):
    return srgb_to_linear(SRGB[name])


def shade(rgba, factor):
    return tuple(min(1.0, max(0.0, c * factor)) for c in rgba[:3]) + (1.0,)


# --- scene helpers -----------------------------------------------------------

def components(me):
    adj = {i: set() for i in range(len(me.vertices))}
    for e in me.edges:
        a, b = e.vertices
        adj[a].add(b)
        adj[b].add(a)
    seen = set()
    comps = []
    for start in range(len(me.vertices)):
        if start in seen:
            continue
        stack = [start]
        seen.add(start)
        group = []
        while stack:
            v = stack.pop()
            group.append(v)
            for nb in adj[v]:
                if nb not in seen:
                    seen.add(nb)
                    stack.append(nb)
        comps.append(group)
    comps.sort(key=len, reverse=True)
    return comps


def new_shader(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (700, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (380, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat, nt, bsdf


def object_coords(nt):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    tc.location = (-1000, 0)
    return tc.outputs["Object"]


def add_stitch(nt, bsdf, base_socket, vec, dash_scale=130.0, intensity=0.7):
    """Dashed gold stitch line following the tb_seam vertex mask."""
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.location = (-620, -560)
    attr.attribute_name = SEAM_ATTR
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    sep.location = (-430, -560)
    nt.links.new(attr.outputs["Color"], sep.inputs["Color"])

    band = nt.nodes.new("ShaderNodeMapRange")
    band.location = (-240, -560)
    band.inputs["From Min"].default_value = 0.88
    band.inputs["From Max"].default_value = 1.0
    band.clamp = True
    nt.links.new(sep.outputs[0], band.inputs["Value"])

    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.location = (-620, -760)
    noise.inputs["Scale"].default_value = dash_scale
    noise.inputs["Detail"].default_value = 0.5
    nt.links.new(vec, noise.inputs["Vector"])
    dash = nt.nodes.new("ShaderNodeMapRange")
    dash.location = (-240, -760)
    dash.inputs["From Min"].default_value = 0.47
    dash.inputs["From Max"].default_value = 0.50
    dash.clamp = True
    nt.links.new(noise.outputs["Fac"], dash.inputs["Value"])

    mul = nt.nodes.new("ShaderNodeMath")
    mul.location = (-40, -640)
    mul.operation = "MULTIPLY"
    mul.use_clamp = True
    nt.links.new(band.outputs["Result"], mul.inputs[0])
    nt.links.new(dash.outputs["Result"], mul.inputs[1])

    scale = nt.nodes.new("ShaderNodeMath")
    scale.location = (140, -640)
    scale.operation = "MULTIPLY"
    scale.use_clamp = True
    scale.inputs[1].default_value = intensity
    nt.links.new(mul.outputs["Value"], scale.inputs[0])

    mix = nt.nodes.new("ShaderNodeMix")
    mix.location = (240, -260)
    mix.data_type = "RGBA"
    mix.blend_type = "MIX"
    nt.links.new(scale.outputs["Value"], mix.inputs["Factor"])
    nt.links.new(base_socket, mix.inputs[6])
    mix.inputs[7].default_value = col("stitch")
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    return mix


def leather_material(name="TB_Leather_Brown", base="leather", dark="leather_dark",
                     hi="leather_hi", stitch=True):
    mat, nt, bsdf = new_shader(name)
    vec = object_coords(nt)

    # Tonal variation across the hide.
    var = nt.nodes.new("ShaderNodeTexNoise")
    var.location = (-700, 240)
    var.inputs["Scale"].default_value = 11.0
    var.inputs["Detail"].default_value = 6.0
    nt.links.new(vec, var.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (-500, 240)
    ramp.color_ramp.elements[0].position = 0.34
    ramp.color_ramp.elements[0].color = col(dark)
    ramp.color_ramp.elements[1].position = 0.74
    ramp.color_ramp.elements[1].color = col(hi)
    nt.links.new(var.outputs["Fac"], ramp.inputs["Fac"])

    # Tooled scrollwork: fine distorted cells, only a whisper of darkening.
    tooling = nt.nodes.new("ShaderNodeTexVoronoi")
    tooling.location = (-700, -40)
    tooling.feature = "DISTANCE_TO_EDGE"
    tooling.inputs["Scale"].default_value = 42.0
    tooling.inputs["Randomness"].default_value = 0.9
    nt.links.new(vec, tooling.inputs["Vector"])
    pattern = nt.nodes.new("ShaderNodeValToRGB")
    pattern.location = (-500, -40)
    pattern.color_ramp.elements[0].position = 0.0
    pattern.color_ramp.elements[0].color = (0.72, 0.66, 0.6, 1.0)
    pattern.color_ramp.elements[1].position = 0.06
    pattern.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(tooling.outputs["Distance"], pattern.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.location = (-200, 160)
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 0.55
    nt.links.new(ramp.outputs["Color"], mix.inputs[6])
    nt.links.new(pattern.outputs["Color"], mix.inputs[7])

    # Fine grain bump.
    grain = nt.nodes.new("ShaderNodeTexVoronoi")
    grain.location = (-700, -320)
    grain.inputs["Scale"].default_value = 320.0
    nt.links.new(vec, grain.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.location = (140, -400)
    bump.inputs["Strength"].default_value = 0.20
    bump.inputs["Distance"].default_value = 0.0014
    nt.links.new(grain.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    rough = nt.nodes.new("ShaderNodeMapRange")
    rough.location = (140, -160)
    rough.inputs["To Min"].default_value = 0.46
    rough.inputs["To Max"].default_value = 0.66
    nt.links.new(var.outputs["Fac"], rough.inputs["Value"])
    nt.links.new(rough.outputs["Result"], bsdf.inputs["Roughness"])

    if stitch:
        add_stitch(nt, bsdf, mix.outputs[2], vec)
    else:
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    return mat


def cloth_material(name, base, sheen=0.12, rough=0.88, lining=None, stitch=False):
    mat, nt, bsdf = new_shader(name)
    vec = object_coords(nt)

    var = nt.nodes.new("ShaderNodeTexNoise")
    var.location = (-700, 240)
    var.inputs["Scale"].default_value = 15.0
    var.inputs["Detail"].default_value = 5.0
    nt.links.new(vec, var.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (-500, 240)
    base_c = col(base)
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[0].color = shade(base_c, 0.84)
    ramp.color_ramp.elements[1].position = 0.76
    ramp.color_ramp.elements[1].color = shade(base_c, 1.14)
    nt.links.new(var.outputs["Fac"], ramp.inputs["Fac"])

    color_out = ramp.outputs["Color"]
    if lining:
        back = nt.nodes.new("ShaderNodeNewGeometry")
        back.location = (-700, -40)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.location = (-200, 160)
        mix.data_type = "RGBA"
        nt.links.new(back.outputs["Backfacing"], mix.inputs["Factor"])
        nt.links.new(ramp.outputs["Color"], mix.inputs[6])
        lining_ramp = nt.nodes.new("ShaderNodeValToRGB")
        lining_ramp.location = (-500, -40)
        lining_c = col(lining)
        lining_ramp.color_ramp.elements[0].position = 0.28
        lining_ramp.color_ramp.elements[0].color = shade(lining_c, 0.9)
        lining_ramp.color_ramp.elements[1].position = 0.78
        lining_ramp.color_ramp.elements[1].color = lining_c
        nt.links.new(var.outputs["Fac"], lining_ramp.inputs["Fac"])
        nt.links.new(lining_ramp.outputs["Color"], mix.inputs[7])
        color_out = mix.outputs[2]

    # Woven micro-structure.
    weave = nt.nodes.new("ShaderNodeTexNoise")
    weave.location = (-700, -320)
    weave.inputs["Scale"].default_value = 1100.0
    weave.inputs["Detail"].default_value = 2.0
    nt.links.new(vec, weave.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.location = (140, -400)
    bump.inputs["Strength"].default_value = 0.14
    bump.inputs["Distance"].default_value = 0.0006
    nt.links.new(weave.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Sheen Weight"].default_value = sheen
    if sheen:
        bsdf.inputs["Sheen Tint"].default_value = col("cream")

    if stitch:
        add_stitch(nt, bsdf, color_out, vec)
    else:
        nt.links.new(color_out, bsdf.inputs["Base Color"])
    return mat


def brass_material():
    mat, nt, bsdf = new_shader("TB_Brass")
    vec = object_coords(nt)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.location = (-700, -40)
    noise.inputs["Scale"].default_value = 90.0
    nt.links.new(vec, noise.inputs["Vector"])
    rough = nt.nodes.new("ShaderNodeMapRange")
    rough.location = (-300, -60)
    rough.inputs["To Min"].default_value = 0.24
    rough.inputs["To Max"].default_value = 0.42
    nt.links.new(noise.outputs["Fac"], rough.inputs["Value"])
    nt.links.new(rough.outputs["Result"], bsdf.inputs["Roughness"])
    bsdf.inputs["Base Color"].default_value = col("brass")
    bsdf.inputs["Metallic"].default_value = 0.85
    return mat


def build_materials():
    return {
        "leather": leather_material(),
        "leather_dark": leather_material("TB_Leather_Trim", base="leather_dark",
                                         dark="leather_dark", hi="leather", stitch=False),
        "navy_under": cloth_material("TB_Cloth_Underlap", "navy_dark", sheen=0.08),
        "sash": cloth_material("TB_Cloth_Sash", "navy", sheen=0.16, stitch=True),
        "sleeve": cloth_material("TB_Cloth_Sleeve", "navy", sheen=0.14, lining="cream"),
        "collar": cloth_material("TB_Cloth_Collar", "navy_dark", sheen=0.12, lining="cream"),
        "cuff": cloth_material("TB_Lining_Cream", "cream", sheen=0.1, rough=0.8),
        "pants": cloth_material("TB_Cloth_Pants", "navy_pants", sheen=0.1, rough=0.92),
        "brass": brass_material(),
    }


def compute_seam_mask(me, comp_of_vert):
    """1.0 on verts of the seam band: material borders plus marked open hems."""
    edge_faces = {}
    for poly in me.polygons:
        for ek in poly.edge_keys:
            edge_faces.setdefault(ek, []).append(poly.index)
    border = set()
    for ek, faces in edge_faces.items():
        if len(faces) == 2:
            if me.polygons[faces[0]].material_index != me.polygons[faces[1]].material_index:
                border.update(ek)
        elif len(faces) == 1 and comp_of_vert[ek[0]] in SEAM_COMPONENTS:
            border.update(ek)
    ring = set(border)
    attr = me.color_attributes.get(SEAM_ATTR)
    if attr is None:
        attr = me.color_attributes.new(name=SEAM_ATTR, type="FLOAT_COLOR", domain="POINT")
    for i in range(len(me.vertices)):
        v = 1.0 if i in ring else 0.0
        attr.data[i].color = (v, v, v, 1.0)
    return len(border), len(ring)


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    fbx, out_dir, blend_out = (os.path.abspath(argv[i + 1]), os.path.abspath(argv[i + 2]),
                               os.path.abspath(argv[i + 3]))
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(os.path.dirname(blend_out), exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    ob.name = "Blue_Chest"
    ob.data.name = "Blue_Chest_Mesh"
    me = ob.data

    comps = components(me)
    sizes = [len(c) for c in comps]
    if sizes != EXPECTED_VERTS:
        raise SystemExit(f"component layout changed:\n got {sizes}\n exp {EXPECTED_VERTS}")
    print(f"components verified: {len(comps)} parts, {sum(sizes)} verts")

    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in me.polygons:
        poly.use_smooth = True

    comp_of_vert = {}
    role_of_comp = []
    for idx, group in enumerate(comps):
        role_of_comp.append(COMPONENT_ROLES[idx])
        for v in group:
            comp_of_vert[v] = idx

    mats = build_materials()
    me.materials.clear()
    slot_of = {}
    for key, mat in mats.items():
        slot_of[key] = len(me.materials)
        me.materials.append(mat)
    for poly in me.polygons:
        poly.material_index = slot_of[role_of_comp[comp_of_vert[poly.vertices[0]]]]

    border, ring = compute_seam_mask(me, comp_of_vert)
    print(f"seam band: {border} border verts, {ring} verts masked")

    # UVs for baking and for any later texture work.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0025)
    bpy.ops.object.mode_set(mode="OBJECT")
    print(f"uv layers: {[l.name for l in me.uv_layers]}")

    bpy.ops.wm.save_as_mainfile(filepath=blend_out)
    print(f"saved {blend_out}")

    render_review(ob, out_dir)


def render_review(ob, out_dir):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 56
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 640
    scene.render.resolution_y = 880
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Punchy"
    except TypeError:
        scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("Studio")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.04, 0.045, 0.055, 1)
    bg.inputs[1].default_value = 1.0

    cam_data = bpy.data.cameras.new("ReviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 1.16
    cam = bpy.data.objects.new("ReviewCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    for name, loc, energy, size, tint in (
        ("Key", (2.4, -3.4, 3.0), 1100, 2.6, (1.0, 0.97, 0.92)),
        ("Fill", (-3.4, -2.2, 1.2), 380, 3.4, (0.85, 0.9, 1.0)),
        ("Rim", (-0.6, 3.6, 2.4), 800, 2.4, (0.9, 0.95, 1.0)),
        ("Bounce", (0.0, -2.0, -0.6), 120, 3.0, (1.0, 1.0, 1.0)),
    ):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.size = size
        ld.color = tint
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0.62)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    for name, ang, scale, height in (
        ("front", 0, 1.16, 0.5),
        ("three_quarter", 35, 1.2, 0.5),
        ("back", 180, 1.16, 0.5),
        ("chest_detail", 12, 0.46, 0.74),
        ("flap_detail", 28, 0.34, 0.55),
    ):
        a = math.radians(ang)
        cam_data.ortho_scale = scale
        cam.location = Vector((math.sin(a) * 4.0, -math.cos(a) * 4.0, height))
        cam.rotation_euler = (math.radians(90), 0.0, a)
        scene.render.filepath = os.path.join(out_dir, f"paint_{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"wrote {scene.render.filepath}")


main()
