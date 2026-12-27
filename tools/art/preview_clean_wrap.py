"""Fit a clean-cut wrap to the existing doll for a Blender design study.

Use the Base Armor Fit file. Background export writes only to an external
OUTFIT_REVIEW_DIR. The interactive preview is temporary. Revert without saving.
"""
from math import sin, cos, tau
import os
from pathlib import Path
import sys

import bpy

assert Path(bpy.data.filepath).name == "Threadbound_Base_Armor_Fit.blend"
layer = bpy.context.scene.view_layers["A - Original pieces"]
bpy.context.window.view_layer = layer
rig = bpy.data.objects["Threadborne_Rig"]
original = bpy.data.objects["A - Original pieces, unified outfit"]
original.hide_set(True, view_layer=layer)
original.hide_render = True

# Linear colors. Only the folded collar gets a saturated accent.
palette = {
    "Slate wool": (.035, .034, .035),
    "Charcoal twill": (.021, .020, .021),
    "Binding": (.012, .011, .012),
    "Madder": (.247, .048, .021),
    "Deep madder": (.127, .025, .014),
}
vertices, faces, slots, weights = [], [], [], []
COUNT = 32


def tube(rows, material, skin, arm=0, incline=0, fold=0):
    """Loft a tailored section. Rows contain height, radii and two center offsets."""
    first = len(vertices)
    for row, (h, a, b, x, y) in enumerate(rows):
        for i in range(COUNT):
            angle = tau*i/COUNT
            u = x + a*cos(angle)
            v = y + b*sin(angle)
            # Vary only the broad folds. Leave both finished edges level.
            gather = fold*sin(3*angle + 5*h)*sin(row*3.141593/(len(rows)-1))
            point = (arm*(h+gather), u, v) if arm else (u, v, h + incline*u + gather)
            vertices.append(point)
            weights.append(skin(h))
            if row:
                j = first + (row-1)*COUNT + i
                k = first + (row-1)*COUNT + (i+1)%COUNT
                quad = (j, k, k+COUNT, j+COUNT)
                faces.append(quad[::-1] if arm == -1 else quad)
                slots.append(list(palette).index(material))


def blend(a, b, factor):
    t = min(1, max(0, factor))
    return {a: 1-t, b: t}


def torso(h):
    if h < 1.2:
        return blend("pelvis", "spine", (h-1.11)/.1)
    return blend("spine", "chest", (h-1.2)/.13)


# A closed seat, separate gathered legs and a short bloused shirt. The hem
# ends above the hip pivots so the raised knee does not pull a skirt across.
tube([(.906,.001,.001,0,0),(.933,.136,.076,0,-.007),(.976,.177,.116,0,0),
      (1.035,.185,.135,0,0),(1.11,.167,.128,0,0),(1.14,.13,.112,0,0)],
     "Charcoal twill", torso)
tube([(1.09,.144,.114,0,0),(1.15,.171,.133,0,0),(1.182,.183,.149,0,0),
      (1.206,.168,.144,0,0),(1.214,.158,.134,0,0),(1.24,.17,.141,0,0),
      (1.28,.157,.128,0,0),(1.38,.179,.139,0,.006),(1.46,.206,.148,0,.009),
      (1.51,.215,.142,0,.015),(1.555,.196,.121,0,.025),
      (1.59,.115,.097,0,.022),(1.6,.06,.065,0,.016)], "Slate wool", torso, fold=.022)
tube([(1.041,.174,.136,0,0),(1.062,.194,.152,0,0),(1.142,.178,.149,0,0),
      (1.154,.166,.136,0,0)], "Binding", torso, incline=.066)
tube([(1.061,.185,.149,0,0),(1.08,.197,.157,0,0),
      (1.129,.184,.152,0,0)], "Deep madder", torso, incline=-.164)
# Short doubled end of the waist tie at the left hip.
tube([(1.002,.028,.012,.129,-.093),(1.015,.038,.018,.126,-.109),
      (1.074,.046,.021,.095,-.139),(1.12,.034,.015,.072,-.143)],
     "Deep madder", torso, incline=-.17)
tube([(1.056,.036,.017,.082,-.142),(1.092,.047,.027,.081,-.145),
      (1.13,.031,.02,.079,-.138)], "Madder", torso, incline=.075)

# Layered scarf folds with a diagonal lower edge, no contrast piping.
tube([(1.446,.155,.119,0,.014),(1.49,.199,.159,0,.006),
      (1.536,.201,.156,0,.015),(1.58,.159,.13,0,.022)],
     "Deep madder", torso, incline=.19)
tube([(1.487,.183,.145,0,.019),(1.54,.203,.17,0,.012),
      (1.574,.186,.16,0,.011),(1.61,.152,.138,0,.015),
      (1.631,.115,.115,0,.018),(1.607,.069,.076,0,.022)],
     "Madder", torso, incline=-.095)

for sign, side in [(1, "L"), (-1, "R")]:
    def leg(h):
        return blend("thigh."+side, "pelvis", (h-.966)/.143)

    def sleeve(h):
        return blend("chest", "upper_arm."+side, (h-.132)/.094)

    tube([(.724,.07,.076,sign*.12,-.017),(.766,.088,.088,sign*.12,-.017),
          (.789,.105,.11,sign*.118,-.016),(.827,.116,.117,sign*.114,-.012),
          (.85,.111,.107,sign*.112,-.012),(.869,.112,.116,sign*.112,-.01),
          (.94,.112,.124,sign*.104,-.01),(1.016,.105,.121,sign*.095,-.005),
          (1.065,.079,.103,sign*.09,0),(1.093,.044,.06,sign*.087,0)],
         "Charcoal twill", leg, fold=.021)
    tube([(.724,.057,.062,sign*.12,-.017),(.729,.082,.085,sign*.12,-.017),
          (.765,.091,.094,sign*.12,-.017),(.774,.086,.091,sign*.12,-.017)],
         "Binding", leg)
    tube([(.105,.064,.065,.023,1.512),(.16,.099,.093,.022,1.51),
          (.221,.103,.104,.021,1.502),(.271,.096,.092,.022,1.504),
          (.3,.093,.098,.025,1.502),(.324,.082,.082,.023,1.497),
          (.339,.088,.089,.023,1.497),(.375,.076,.079,.021,1.492),
          (.399,.056,.056,.019,1.49)], "Slate wool", sleeve, arm=sign, fold=.011)
    tube([(.36,.075,.078,.022,1.494),(.365,.084,.085,.022,1.494),
          (.402,.082,.08,.022,1.49),(.41,.051,.05,.02,1.49)],
         "Binding", sleeve, arm=sign)

mesh = bpy.data.meshes.new("Clean wrap")
mesh.from_pydata(vertices, [], faces)
assert not mesh.validate()
mesh.update()
obj = bpy.data.objects.new("Clean wrap", mesh)
original.users_collection[0].objects.link(obj)
obj.parent = rig
for name, rgb in palette.items():
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.roughness = 1
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = 1
    mesh.materials.append(mat)
for face, slot in zip(mesh.polygons, slots):
    face.material_index = slot
    face.use_smooth = True
groups = {}
for index, values in enumerate(weights):
    for bone, value in values.items():
        if value <= 0:
            continue
        assert rig.data.bones.get(bone)
        if bone not in groups:
            groups[bone] = obj.vertex_groups.new(name=bone)
        groups[bone].add([index], value, "REPLACE")
obj.modifiers.new("Doll", "ARMATURE").object = rig
bpy.context.view_layer.update()

if bpy.app.background:
    out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
    assert out.is_dir() and not out.is_relative_to(Path(__file__).resolve().parents[2])
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import export_base_outfit_b as exporter

    bpy.context.window.view_layer = layer
    exporter.LAYER = layer
    exporter.export_item(rig.data, [obj], out/"wrap.glb")
