"""Blender preview of Outfit A. Run on the fitting file, never save over the source.

The interactive pass works on a mesh copy. For a temporary GLB, run in
background with OUTFIT_REVIEW_DIR pointing outside the game checkout.
Set OUTFIT_VARIANT=charcoal for the closer-fitting grey trial.
"""
import os
from pathlib import Path
import sys

import bpy
import bmesh


CHARCOAL = os.getenv("OUTFIT_VARIANT") == "charcoal"


def ease(x):
    x = min(1, max(0, x))
    return x*x*(3-2*x)


def cloth(name, rgb, sash=False):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Roughness"].default_value = 1
    if sash:
        # One swatch across the joined wraps. UV stays bound to the rest pose.
        image = bpy.data.images.new(name + " and madder", width=8, height=512)
        pixels = []
        for row in range(512):
            z = (row+.5)/256
            color = rgb
            if 1.052 <= z <= 1.169:
                color = (.42, .092, .023) if z < 1.155 else (.73, .235, .041)
                if CHARCOAL:
                    color = (.16, .054, .018) if z < 1.155 else (.37, .143, .045)
            pixels.extend([*(1.055*c**(1/2.4)-.055 for c in color), 1]*8)
        image.colorspace_settings.name = "sRGB"
        image.pixels[:] = pixels
        image.file_format = "PNG"
        image.pack()
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        mat.node_tree.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    return mat


def tailor_charcoal(mesh, tunic):
    # Draw each leg toward its own center, leaving the hip seam in place.
    shorts = {i for p in mesh.polygons if p.material_index == 3 for i in p.vertices}
    for i in shorts:
        v = mesh.vertices[i].co
        taper = ease((1.035-v.z)/.20)*(.3+.7*ease((v.z-.69)/.13))
        axis = .127 if v.x > 0 else -.127
        v.x += (axis-v.x)*.19*taper*ease(abs(v.x)/.065)
        v.y += (-.021-v.y)*.13*taper
    for i in tunic:
        v = mesh.vertices[i].co
        hem = ease((1.09-v.z)/.21)
        v.x *= 1-.165*hem
        v.y *= 1-.095*hem
        v.z += .042*hem
        # Taper just below the collar and again beyond the shoulder cap.
        waist = ease((v.z-1.02)/.14)*ease((1.405-v.z)/.12)
        v.x *= 1-.04*waist
        v.y *= 1-.025*waist
        sleeve = ease((abs(v.x)-.274)/.125)
        v.y *= 1-.19*sleeve
        v.z += (1.458-v.z)*.17*sleeve
    mesh.materials[0] = cloth("Warm charcoal", (.023, .020, .018), True)
    mesh.materials[2] = cloth("Graphite collar", (.015, .013, .012))
    mesh.materials[3] = cloth("Soft black", (.011, .010, .009))


def fit(obj):
    obj.data = obj.data.copy()
    mesh = obj.data
    assert len(mesh.vertices) == 85439 and len(mesh.materials) == 4
    # Ease short, sharp folds. Keep armature groups and all motion correctives.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    verts = [v for v in bm.verts if not v.is_boundary and v.co.z < 1.38]
    for _ in range(4):
        bmesh.ops.smooth_vert(bm, verts=verts, factor=.38,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(mesh)
    bm.free()
    tunic = {i for p in mesh.polygons if p.material_index == 0 for i in p.vertices}
    # Give the sleeve cap clearance over the wooden joint through rotation.
    for i in tunic:
        v = mesh.vertices[i].co
        cap = ease((abs(v.x)-.115)/.09)*ease((.405-abs(v.x))/.10)*ease((v.z-1.29)/.095)
        v.y *= 1+.115*cap
        v.z += (v.z-1.47)*.105*cap
        hem = ease((1.075-v.z)/.21)
        v.x *= 1-.08*hem
        v.y *= 1-.055*hem
        v.z += .019*hem
        # Take some volume out of the wide cuffs without moving the shoulder.
        cuff = ease((abs(v.x)-.255)/.16)
        v.y *= 1-.065*cuff
        v.z += (1.458-v.z)*.045*cuff
    if CHARCOAL:
        tailor_charcoal(mesh, tunic)
    else:
        mesh.materials[0] = cloth("Indigo tunic", (.026, .046, .094), True)
        mesh.materials[2] = cloth("Folded collar", (.018, .029, .065))
        mesh.materials[3] = cloth("Ink shorts", (.016, .024, .048))
    for layer in mesh.uv_layers:
        for loop in mesh.loops:
            layer.data[loop.index].uv = (.5, mesh.vertices[loop.vertex_index].co.z/2)
    mesh.update()


assert Path(bpy.data.filepath).name == "Threadbound_Base_Armor_Fit.blend"
layer = bpy.context.scene.view_layers["A - Original pieces"]
bpy.context.window.view_layer = layer
outfit = bpy.data.objects["A - Original pieces, unified outfit"]
fit(outfit)
if bpy.app.background:
    out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
    assert out.is_dir() and not out.is_relative_to(Path(__file__).resolve().parents[2])
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import export_base_outfit_b as exporter

    bpy.context.window.view_layer = layer
    exporter.LAYER = layer
    for modifier in list(outfit.modifiers):
        if modifier.type == "DISPLACE":
            outfit.modifiers.remove(modifier)
    outfit.data.validate(clean_customdata=False)
    bpy.context.view_layer.update()
    exporter.apply_budget(outfit, .55)
    outfit.data.validate(clean_customdata=False)
    exporter.export_item(exporter.RIG.data, [outfit], out/("charcoal.glb" if CHARCOAL else "indigo.glb"))
