"""Optional strapped variant for preview_inset_porcelain.py, in head space."""
from math import cos, sin, pi

import bmesh
from mathutils import Vector
import numpy as np


def add_band(shell, head, image, output, tailored=False):
    # Preserve the paint island. Reserve the unused top strip for flat swatches
    # so the fasteners, band and shell export together as one rigid surface.
    palette = ["28191a", "623621", "895031", "c79550", "593a32", "b48d6d"]
    assert not image.is_float and image.size[:] == (2048, 2048)
    assert max(l.uv.y for l in shell.data.uv_layers.active.data) < .94
    data = np.empty(2048*2048*4, dtype=np.float32)
    image.pixels.foreach_get(data)
    for i, color in enumerate(palette):
        srgb = np.array(list(bytes.fromhex(color))) / 255
        data.reshape(2048, 2048, 4)[-96:, i*320:(i+1)*320] = [*srgb, 1]
    image.pixels.foreach_set(data)
    image.save(filepath=str(output))

    mesh = bmesh.new()
    mesh.from_mesh(shell.data)
    paint = mesh.loops.layers.uv.active

    def swatch(face, index):
        for loop in face.loops:
            loop[paint].uv = ((index+.5)*320/2048, 1-48/2048)

    for face in mesh.faces:
        outer = max(v.index for v in face.verts)
        if outer > 280:
            swatch(face, 5 if outer <= 320 else 4 if outer <= 360 else 0)

    # Project the belt radially onto the doll. Ease it up at the back of the
    # skull. The short widened ends tuck into the porcelain above the eyes.
    def point(angle, height, lift):
        direction = Vector((sin(angle), 0, cos(angle)))
        center = .114 + .015*(1-cos(angle))
        hit = head.ray_cast(Vector((0, center+height, 0)), direction)[0]
        assert hit is not None
        p = hit + lift*direction
        return mesh.verts.new((p.x, -p.z, p.y))

    def surface(vertices, shade):
        swatch(mesh.faces.new(vertices), shade)

    # Closed cross section with a slim dark bevel at each edge.
    start = .803 if tailored else .755
    previous = None
    for i in range(101):
        angle = start + (2*pi-2*start)*i/100
        end = min(i, 100-i)
        half = .0135 + .005*max(0, 1-end/7)
        d = .006 + .006*max(0, 1-end/5)
        if tailored:
            # Taper under the shell instead of ending on the painted eye.
            half = .009 + .003*max(0, 1-abs(end-6)/5)
            d = .005
        section = [(-half, .0005), (-half, d-.002), (.003-half, d),
                   (half-.003, d), (half, d-.002), (half, .0005)]
        row = [point(angle, h, r) for h, r in section]
        if previous:
            for j, shade in enumerate([0, 0, 1, 2, 0, 0]):
                k = (j+1) % len(row)
                surface([previous[j], row[j], row[k], previous[k]], shade)
        if end == 0:
            surface(row, 0)
        previous = row

    # A brass stud in a dark washer near each temple.
    temple = 1.076 if tailored else .944
    for side in (-1, 1):
        previous = None
        for radius, lift, shade in [(.011, .006, 0), (.011, .011, 0),
                                    (.008, .012, 0), (.007, .014, 3)]:
            if tailored:
                radius *= .87
                lift *= .83
            row = [point(side*(temple+radius*cos(a)/.11), radius*sin(a), lift)
                   for a in (2*pi*i/16 for i in range(16))]
            if previous:
                for j in range(16):
                    surface([previous[j-1], row[j-1], row[j], previous[j]], shade)
            else:
                surface(row, 0)
            previous = row
        surface(row, 3)

    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    mesh.to_mesh(shell.data)
    mesh.free()
    shell.data.update()
