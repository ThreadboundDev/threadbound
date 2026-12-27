"""Non-destructive Reference fitting study for Threadbound_Base_Armor_Fit.blend.
Set OUTFIT_REVIEW_DIR to an external scratch directory for a temporary GLB.
Set OUTFIT_VARIANT=midnight for the clean cut or live for the stitched preview.
Use jointed for rolled cuffs and a collar dye mask.
"""
import os
from pathlib import Path
import sys

import bpy
import bmesh


def smooth(t):
    t = max(0., min(1., t))
    return t*t*(3.-2.*t)


def islands_by_size(mesh):
    # The unrigged reference includes the older head, hands and joint pieces.
    # Use connected islands, guarding against a different source revision.
    parents = list(range(len(mesh.vertices)))

    def root(i):
        while i != parents[i]:
            parents[i] = parents[parents[i]]
            i = parents[i]
        return i

    for edge in mesh.edges:
        i, j = map(root, edge.vertices)
        parents[i] = j
    islands = {}
    for i in range(len(parents)):
        islands.setdefault(root(i), []).append(i)
    return sorted(islands.values(), key=len, reverse=True)


def sections(mesh):
    ordered = islands_by_size(mesh)
    selected = [ordered[i] for i in (0, 1, 8, 10, 12)]
    assert list(map(len, selected)) == [4657, 4253, 530, 375, 374]
    return selected


def tailor(obj, keep, parts):
    """Make a clean, flat-color copy of K for the masked sprite trial."""
    from math import cos, sin, pi

    # The original scratchy trim is in both the albedo and the silhouette.
    # Keep the upper garment, waist wrap and pouches. Recut below the belt.
    palette = {
        "Midnight": (.046, .075, .153),
        "Ink": (.015, .025, .055),
        "Trousers": (.027, .044, .093),
        "Fold": (.066, .104, .190),
        "Sash": (.205, .080, .036),
        "Pouch": (.130, .054, .024),
    }
    mesh = obj.data
    mesh.materials.clear()
    for name, color in palette.items():
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*color, 1)
        mat.roughness = 1
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value = (*color, 1)
        node.inputs["Roughness"].default_value = 1
        mesh.materials.append(mat)
    while mesh.uv_layers:
        mesh.uv_layers.remove(mesh.uv_layers[0])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    upper = set(parts[1])
    belt = set(parts[2])
    keep.difference_update(parts[0])
    for face in bm.faces:
        i = face.verts[0].index
        face.material_index = 0 if i in upper else 4 if i in belt else 5
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
    for v in bm.verts:
        if v.link_faces[0].material_index == 5:
            v.co.z += .016
            v.co.y *= 1.05
    shirt = [v for v in bm.verts if v.link_faces[0].material_index == 0]
    for _ in range(5):
        bmesh.ops.smooth_vert(bm, verts=shirt, factor=.46, use_axis_x=True,
                              use_axis_y=True, use_axis_z=True)
    # Replace both frayed ends with a single rolled edge clear of the elbow.
    for sign in (1, -1):
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                               plane_co=(sign*.319, 0, 0), plane_no=(sign, 0, 0),
                               clear_outer=True)
    # Preserve the sculpted diagonal fold as one continuous surface.
    # Its shadow defines the seam without adding piping or a texture.
    for face in bm.faces:
        if face.material_index:
            continue
        x, y, z = face.calc_center_median()
        if z > 1.49 and abs(x) < .165:
            face.material_index = 3

    deform = bm.verts.layers.deform.active
    bones = {g.name: g.index for g in obj.vertex_groups}

    def loft(rows, side, style):
        """Drape the split panels independently so a lifted knee carries one side."""
        prev = []
        panel = style == "panel"
        arm = style == "cuff"
        suffix = ".L" if side > 0 else ".R"
        for row, (h, rx, ry, cx, cy, slot) in enumerate(rows):
            ring = []
            for j in range(33 if panel else 32):
                angle = j*pi/16
                if panel:
                    slit = .055 + .23*smooth((1.09-h)/.26)
                    angle = -pi/2 + slit + j*(pi-2*slit)/32
                x = cx + rx*cos(angle)
                y = cy + ry*sin(angle)
                if arm:
                    pos = (side*h, x, y)
                    weights = {"upper_arm"+suffix: 1}
                else:
                    rise = .025*sin(angle) if .49 < h < .79 else 0
                    if panel:
                        rise = (.026*sin(2*angle)-.014*cos(angle))*smooth((1.06-h)/.22)
                    pos = (side*x, y, h + rise)
                    thigh = smooth((1.112-h)/.187)
                    shin = smooth((.735-h)/.137)
                    weights = {"pelvis": 1-thigh, "thigh"+suffix: thigh-shin, "shin"+suffix: shin}
                v = bm.verts.new(pos)
                for bone, w in weights.items():
                    if w > 0:
                        v[deform][bones[bone]] = w
                ring.append(v)
            if row:
                for j in range(32):
                    k = (j+1) % len(ring)
                    quad = (prev[j], prev[k], ring[k], ring[j])
                    f = bm.faces.new(quad if side > 0 else quad[::-1])
                    f.material_index = slot
            prev = ring

    for side in (-1, 1):
        # Height, section radii, center offsets and material of the preceding span.
        loft([(.295,.078,.081,.025,1.488,0),(.321,.086,.090,.025,1.488,0),
              (.334,.091,.092,.025,1.488,0),(.352,.089,.088,.025,1.488,1),
              (.359,.059,.061,.025,1.488,1)], side, "cuff")
        loft([(.35,.058,.056,.137,-.003,2),(.437,.079,.075,.131,-.011,2),
              (.477,.086,.088,.131,-.012,1),(.498,.085,.085,.130,-.017,1),
              (.54,.099,.106,.125,-.018,2),(.595,.089,.09,.121,-.021,2),
              (.642,.095,.101,.121,-.026,2),(.723,.108,.12,.118,-.023,2),
              (.816,.101,.115,.115,-.016,2),(.92,.114,.122,.099,-.007,2),
              (1.01,.105,.115,.077,0,2),(1.16,.072,.088,.071,0,2)],
             side, "trousers")
        loft([(.824,.255,.191,0,-.013,0),(.848,.253,.189,0,-.013,1),
              (.92,.227,.172,0,-.01,0),(1.02,.196,.152,0,-.006,0),
              (1.115,.160,.133,0,-.006,0),(1.161,.146,.120,0,-.006,0)],
             side, "panel")

    for face in bm.faces:
        face.smooth = True
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()


def add_stitch_uv(mesh):
    """Carry R's seam coordinates into the live preview before skinning."""
    import numpy as np
    from preview_leather_stitches import seam_coordinates

    # The two largest connected pieces are cloth. Reserve a marker outside
    # the seam range for the sash and pouches.
    cloth = np.zeros(len(mesh.vertices), dtype=bool)
    for piece in islands_by_size(mesh)[:2]:
        cloth[piece] = True
    if len(mesh.loops) != 3*len(mesh.polygons):
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
    # Drop duplicate faces revealed by triangulating the original garment.
    mesh.validate()
    mesh.update()
    assert cloth.sum() == 4657 + 4253
    assert len(mesh.uv_layers) == 1 and len(mesh.loops) == 3*len(mesh.polygons)
    ids = np.array([loop.vertex_index for loop in mesh.loops]).reshape(-1, 3)
    rest = np.array([(v.co.x, v.co.z, -v.co.y) for v in mesh.vertices])
    uv = seam_coordinates(rest[ids])
    uv[~cloth[ids[:, 0]]] = (0, -8)
    layer = mesh.uv_layers.new(name="Seams", do_init=False)
    layer.data.foreach_set("uv", uv.ravel())
    mesh.uv_layers.active_index = 0
    mesh.uv_layers[0].active_render = True


def cut_for_joints(obj):
    """Roll the sleeves and trouser hems clear of the wooden hinges."""
    from math import cos, sin, pi

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for point, normal in [((0, 0, .766), (0, 0, -1)),
                          ((.330, 0, 0), (1, 0, 0)), ((-.330, 0, 0), (-1, 0, 0))]:
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                               plane_co=point, plane_no=normal, clear_outer=True)
    deform = bm.verts.layers.deform.active
    seam = bm.loops.layers.uv["Seams"]
    for v in bm.verts:
        x, y, z = v.co
        # Gather the fabric inside the binding, keeping the split panels free.
        if z < .795:
            w = smooth((.795-z)/.028)
            cx = .113 if x > 0 else -.113
            v.co.x = cx + (x-cx)*(1-.29*w)
            v.co.y = -.018 + (y+.018)*(1-.29*w)
        if abs(x) > .305:
            w = smooth((abs(x)-.305)/.024)
            v.co.z = 1.488 + (z-1.488)*(1-.34*w)
            v.co.y = .021 + (y-.021)*(1-.34*w)
    for side, suffix in [(-1, ".R"), (1, ".L")]:
        for arm in [False, True]:
            group = obj.vertex_groups[("upper_arm" if arm else "thigh")+suffix].index
            previous = []
            # Closed turned edge, a narrow ochre welt and a deep inner hem.
            for offset, radius, marker in [(0, .58, 0), (0, .91, 11), (.006, .99, 11),
                                            (.013, 1, 10), (.042, 1.04, 9), (.047, 1.01, 11),
                                            (.045, .55, 11), (0, .58, 11)]:
                ring = []
                for j in range(40):
                    a = j*pi/20
                    if arm:
                        pos = (side*(.350-offset), .021+.095*radius*cos(a), 1.488+.094*radius*sin(a))
                    else:
                        pos = (side*(.113+.098*radius*cos(a)), -.018+.104*radius*sin(a), .737+offset)
                    v = bm.verts.new(pos)
                    v[deform][group] = 1
                    ring.append(v)
                if previous:
                    for j in range(40):
                        f = bm.faces.new([previous[j-1], previous[j], ring[j], ring[j-1]])
                        f.smooth = True
                        for loop in f.loops:
                            loop[seam].uv = (0, -marker)
                previous = ring
    # Carry a continuous cowl boundary in rest space. The ink treatment can
    # change its dye without reprojecting the collar as the doll bends.
    for layers in (bm.loops.layers.color, bm.verts.layers.color,
                   bm.loops.layers.float_color, bm.verts.layers.float_color):
        for existing in list(layers.values()):
            layers.remove(existing)
    collar = bm.loops.layers.float_color.new("Collar")
    for face in bm.faces:
        for loop in face.loops:
            x, y, z = loop.vert.co
            h = z - 1.475 - .48*abs(x) + .16*y
            signed = min(h, .172-abs(x))
            loop[collar] = (min(1., max(0., .5+signed*5)), 0, 0, 1)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def fit(obj):
    groups = {}
    keep = set()
    parts = sections(obj.data)
    for section, indices in enumerate(parts):
        keep.update(indices)
        for i in indices:
            v = obj.data.vertices[i].co
            x, y, z = v
            a = abs(x)
            side = "L" if x > 0 else "R"
            v.z += .94
            if section == 1:
                # Align the sleeves with the new upper-arm sockets. Keep the
                # outer cowl clear of the doll's neck as the head turns.
                sleeve = smooth((a-.155)/.115)*smooth((.665-z)/.083)
                v.z += .023*sleeve - .019*smooth((z-.56)/.15)
                v.y = y*1.10 - .013*sleeve
                v.x *= 1.025
                spine = smooth((1.352-v.z)/.137)*(1-sleeve)*.4
                weights = {"chest": 1-sleeve-spine, "spine": spine, "upper_arm."+side: sleeve}
            elif section == 0:
                # Follow the thigh on each side of the split panels, blend into
                # the shin at the actual knee, and tuck the ankle under the boot.
                v.z += .016*smooth((z+.23)/.34)
                lower = smooth((.96-v.z)/.20)
                v.y = y*(1.06+.09*lower) - .012 - .016*lower
                v.x *= 1.045
                leg = smooth((1.112-v.z)/.187)
                left = smooth((x+.042)/.084)
                shin = smooth((.735-v.z)/.137)
                weights = {"pelvis": 1-leg, "thigh.L": leg*(1-shin)*left,
                           "thigh.R": leg*(1-shin)*(1-left), "shin."+side: shin}
            else:
                # Belt and pouch remain rigid around the pelvis.
                v.z += .014
                v.x *= 1.055
                v.y = y*1.13-.01
                spine = .32*smooth((v.z-1.10)/.14)
                weights = {"pelvis": 1-spine, "spine": spine}
            for name, weight in weights.items():
                if weight < .00001:
                    continue
                if name not in groups:
                    assert rig.data.bones.get(name)
                    groups[name] = obj.vertex_groups.new(name=name)
                groups[name].add([i], weight, "REPLACE")
    if midnight:
        tailor(obj, keep, parts)
    else:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
        bm.to_mesh(obj.data)
        bm.free()
    obj.data.update()
    # Height was applied in mesh space before skinning.
    obj.location = (0, 0, 0)
    obj.parent = rig
    obj.modifiers.new("Doll", "ARMATURE").object = rig


source = Path(bpy.data.filepath)
assert source.name == "Threadbound_Base_Armor_Fit.blend"
reference = source.parents[1]/"Gear-FBX-Handoff/Blender/Threadborne_Gear_Fitting.blend"
layer = bpy.context.scene.view_layers["A - Original pieces"]
bpy.context.window.view_layer = layer
rig = bpy.data.objects["Threadborne_Rig"]
original = bpy.data.objects["A - Original pieces, unified outfit"]
with bpy.data.libraries.load(str(reference), link=False) as (available, request):
    request.objects = ["Base_LegacyOutfit_Reference"]
obj = request.objects[0]
assert obj and not obj.vertex_groups
original.users_collection[0].objects.link(obj)
original.hide_set(True, view_layer=layer)
original.hide_render = True
obj.hide_viewport = False
obj.hide_render = False
midnight = os.environ.get("OUTFIT_VARIANT") == "midnight"
fit(obj)
bpy.context.view_layer.update()
if bpy.app.background:
    out = Path(os.environ["OUTFIT_REVIEW_DIR"]).resolve()
    assert out.is_dir() and not out.is_relative_to(Path(__file__).resolve().parents[2])
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import export_base_outfit_b as exporter
    bpy.context.window.view_layer = layer
    exporter.LAYER = layer
    filename = "midnight.glb" if midnight else "reference.glb"
    options = {}
    if os.environ.get("OUTFIT_VARIANT") in ("live", "jointed"):
        add_stitch_uv(obj.data)
        filename = "graphite-live.glb"
        if os.environ["OUTFIT_VARIANT"] == "jointed":
            cut_for_joints(obj)
            filename = "jointed.glb"
            options = {"export_vertex_color": "NAME", "export_vertex_color_name": "Collar"}
    exporter.export_item(rig.data, [obj], out/filename, **options)
