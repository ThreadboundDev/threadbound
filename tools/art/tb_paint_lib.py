"""Shared procedural shaders for the Blue gear paint passes.

Kept separate from paint_blue_chest.py so the delivered chest script keeps
working unchanged. Same palette as the chest pass so the set reads as one outfit.

Imported by tools/art/paint_blue_gear.py.
"""

import bpy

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
    "sole": (0x3A, 0x2A, 0x1E),
}

SEAM_ATTR = "tb_seam"


def srgb_to_linear(hex_rgb):
    def channel(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(channel(c) for c in hex_rgb) + (1.0,)


def col(name):
    return srgb_to_linear(SRGB[name])


def shade(rgba, factor):
    return tuple(min(1.0, max(0.0, c * factor)) for c in rgba[:3]) + (1.0,)


# --- shader helpers ----------------------------------------------------------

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
    """Dashed gold stitch following the tb_seam vertex mask."""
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


def leather_material(name, base="leather", dark="leather_dark", hi="leather_hi",
                     stitch=True, grain=320.0, tooling=42.0, rough=(0.46, 0.66)):
    mat, nt, bsdf = new_shader(name)
    vec = object_coords(nt)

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

    cell = nt.nodes.new("ShaderNodeTexVoronoi")
    cell.location = (-700, -40)
    cell.feature = "DISTANCE_TO_EDGE"
    cell.inputs["Scale"].default_value = tooling
    cell.inputs["Randomness"].default_value = 0.9
    nt.links.new(vec, cell.inputs["Vector"])
    pattern = nt.nodes.new("ShaderNodeValToRGB")
    pattern.location = (-500, -40)
    pattern.color_ramp.elements[0].position = 0.0
    pattern.color_ramp.elements[0].color = (0.72, 0.66, 0.6, 1.0)
    pattern.color_ramp.elements[1].position = 0.06
    pattern.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(cell.outputs["Distance"], pattern.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.location = (-200, 160)
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 0.55
    nt.links.new(ramp.outputs["Color"], mix.inputs[6])
    nt.links.new(pattern.outputs["Color"], mix.inputs[7])

    grain_n = nt.nodes.new("ShaderNodeTexVoronoi")
    grain_n.location = (-700, -320)
    grain_n.inputs["Scale"].default_value = grain
    nt.links.new(vec, grain_n.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.location = (140, -400)
    bump.inputs["Strength"].default_value = 0.20
    bump.inputs["Distance"].default_value = 0.0014
    nt.links.new(grain_n.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    rough_n = nt.nodes.new("ShaderNodeMapRange")
    rough_n.location = (140, -160)
    rough_n.inputs["To Min"].default_value = rough[0]
    rough_n.inputs["To Max"].default_value = rough[1]
    nt.links.new(var.outputs["Fac"], rough_n.inputs["Value"])
    nt.links.new(rough_n.outputs["Result"], bsdf.inputs["Roughness"])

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


def brass_material(name="TB_Brass"):
    mat, nt, bsdf = new_shader(name)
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


def sole_material(name="TB_Sole"):
    """Dark sole leather with a fine tread-texture bump."""
    mat, nt, bsdf = new_shader(name)
    vec = object_coords(nt)
    var = nt.nodes.new("ShaderNodeTexNoise")
    var.location = (-700, 240)
    var.inputs["Scale"].default_value = 26.0
    nt.links.new(vec, var.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (-500, 240)
    base_c = col("sole")
    ramp.color_ramp.elements[0].position = 0.32
    ramp.color_ramp.elements[0].color = shade(base_c, 0.82)
    ramp.color_ramp.elements[1].position = 0.76
    ramp.color_ramp.elements[1].color = shade(base_c, 1.22)
    nt.links.new(var.outputs["Fac"], ramp.inputs["Fac"])

    grain = nt.nodes.new("ShaderNodeTexVoronoi")
    grain.location = (-700, -320)
    grain.inputs["Scale"].default_value = 240.0
    nt.links.new(vec, grain.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.location = (140, -400)
    bump.inputs["Strength"].default_value = 0.3
    bump.inputs["Distance"].default_value = 0.0012
    nt.links.new(grain.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.92
    return mat


# --- role table --------------------------------------------------------------
# One entry per shell role used by paint_blue_gear.py. Names are item-neutral so
# a baked atlas and the .blend read the same way for every piece of the set.

def build_role(role):
    if role == "leather":
        return leather_material("TB_Leather_Brown")
    if role == "leather_dark":
        return leather_material("TB_Leather_Trim", base="leather_dark",
                                dark="leather_dark", hi="leather", stitch=False)
    if role == "wrap":
        # No two-sided lining here: the shin wrap is a spiral band whose inner
        # faces catch the light, and a Backfacing lining broke it into patches.
        return cloth_material("TB_Cloth_Wrap", "navy", sheen=0.14, stitch=True)
    if role == "ribbon":
        return cloth_material("TB_Ribbon_Navy", "navy", sheen=0.16, lining="cream",
                              stitch=True)
    if role == "navy":
        return cloth_material("TB_Cloth_Navy", "navy", sheen=0.12)
    if role == "underlap":
        return cloth_material("TB_Cloth_Underlap", "navy_dark", sheen=0.08)
    if role == "cream":
        return cloth_material("TB_Lining_Cream", "cream", sheen=0.1, rough=0.8)
    if role == "strap":
        return cloth_material("TB_Strap_Navy", "navy_dark", sheen=0.1, stitch=True)
    if role == "shaft":
        return leather_material("TB_Shaft_Leather", base="leather_dark",
                                dark="leather_dark", hi="leather", stitch=False,
                                grain=520.0, tooling=70.0, rough=(0.35, 0.5))
    if role == "brass":
        return brass_material()
    if role == "sole":
        return sole_material()
    raise SystemExit(f"unknown role {role!r}")


def compute_seam_mask(me, comp_of_vert, seam_components, attr_name=SEAM_ATTR):
    """1.0 on the seam band verts: material borders plus marked open hems."""
    edge_faces = {}
    for poly in me.polygons:
        for ek in poly.edge_keys:
            edge_faces.setdefault(ek, []).append(poly.index)
    border = set()
    for ek, faces in edge_faces.items():
        if len(faces) == 2:
            a, b = faces
            if me.polygons[a].material_index != me.polygons[b].material_index:
                border.update(ek)
        elif len(faces) == 1 and comp_of_vert[ek[0]] in seam_components:
            border.update(ek)
    attr = me.color_attributes.get(attr_name)
    if attr is None:
        attr = me.color_attributes.new(name=attr_name, type="FLOAT_COLOR", domain="POINT")
    for i in range(len(me.vertices)):
        v = 1.0 if i in border else 0.0
        attr.data[i].color = (v, v, v, 1.0)
    return len(border)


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
