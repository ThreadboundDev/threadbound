"""Saddle stitching for the Reference graphite sprite study (Blender 5.2).

Call add_stitches once on the cloth mesh, before advancing the bake. Supply
the fitted GLB's rest positions in glTF coordinates, ordered like the posed
vertices. The extra UV channel follows the cloth through every sampled pose.
"""
from pathlib import Path
import json
import struct

import numpy as np


def reference_positions(path, mesh):
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])
    attrs = doc["meshes"][0]["primitives"][0]["attributes"]

    def read(key, width):
        desc = doc["accessors"][attrs[key]]
        view = doc["bufferViews"][desc["bufferView"]]
        assert desc["componentType"] == 5126 and "byteStride" not in view
        pos = 28 + size + view.get("byteOffset", 0) + desc.get("byteOffset", 0)
        return np.frombuffer(data, "<f4", width*desc["count"], pos).reshape(-1, width)

    rest = read("POSITION", 3)
    assert rest.shape == (len(mesh.vertices), 3)
    ids = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", ids)
    uv = np.empty(2*len(ids), dtype=np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv)
    expected = read("TEXCOORD_0", 2)[ids]
    expected[:, 1] = 1 - expected[:, 1]
    assert np.allclose(uv.reshape(-1, 2), expected, atol=.00002)
    return rest[ids].reshape(-1, 3, 3)


def seam_coordinates(triangles):
    # One coordinate runs along the seam in stitch lengths. The other
    # measures the distance across it. Unused triangles stay far from zero.
    x, h, z = triangles.transpose(2, 0, 1)
    a = abs(x)
    u = np.zeros_like(x)
    v = np.full_like(x, .2)
    mean = lambda values: values.mean(axis=1)

    def line(region, along, across):
        region &= (across.min(1) < .012) & (across.max(1) > -.012)
        u[region], v[region] = along[region], across[region]

    # Chest crossover from the top of the sash up underneath the cowl.
    line((mean(z) > .042) & (mean(h) > 1.255) & (mean(h) < 1.454),
         (h+x-1.125)*.7071/.049, (h-x-1.408)*.7071)

    # Both caps. Unwrap the angle within each triangle before interpolation.
    def turn(y, depth):
        angle = np.arctan2(y, depth)
        angle[np.ptp(angle, axis=1) > np.pi] %= 2*np.pi
        return angle/(2*np.pi)

    sleeve = turn(h-1.48, z+.025)
    cap = .201 + .27*(h-1.475)
    line((mean(h) > 1.372) & (mean(a) > .15), sleeve*12+.25, a-cap)
    line(mean(a) > .285, sleeve*11+.12, a-.332)

    # Inside edge of each split panel and a short row above the frayed hem.
    line((mean(z) > .122) & (mean(h) < 1.133) & (mean(h) > .907),
         (1.131-h)/.046, a-(.022+.328*(1.087-h)))
    skirt = turn(x/.242, (z-.012)/.19)
    line((mean(a) > .094) & (mean(h) < .965),
         skirt*27+.32, h-(.902-.085*a))
    return np.stack((u, v/.049), axis=2).astype(np.float32)


def add_stitches(mesh, source, wool, multiply):
    import bpy
    coords = seam_coordinates(reference_positions(source, mesh))
    layer = mesh.uv_layers.new(name="Saddle stitch", do_init=False)
    layer.data.foreach_set("uv", coords.ravel())
    mesh.uv_layers.active_index = 0
    mesh.uv_layers[0].active_render = True
    tree = mesh.materials[0].node_tree
    new = tree.nodes.new
    link = tree.links.new
    # Repeating rounded leather dashes with a slight saddle-stitch slant.
    # The mask is monochrome. The entire stitch uses one diffuse color.
    tex = bpy.data.images.new("Leather stitch coverage", width=1024, height=128, float_buffer=True)
    tex.colorspace_settings.name = "Non-Color"
    y, x = np.mgrid[0:128, 0:1024]
    x = ((x+.5)/128) % 1 - .5
    y = (y+.5)/128 - .5 - .17*x
    dist = np.hypot(np.maximum(np.abs(x)-.205, 0), y)
    coverage = np.clip((.147-dist)*128+.5, 0, 1)
    rgba = np.stack((coverage, coverage, coverage, np.ones_like(x)), axis=2)
    tex.pixels.foreach_set(rgba.astype(np.float32).ravel())
    tex.update()
    mapping = new("ShaderNodeUVMap")
    mapping.uv_map = layer.name
    # Repeat horizontally and keep distant triangles out of the vertical tile.
    coord = new("ShaderNodeVectorMath")
    coord.operation = "MULTIPLY_ADD"
    coord.inputs[1].default_value = (.125, 1, 0)
    coord.inputs[2].default_value = (.5, .5, 0)
    link(mapping.outputs[0], coord.inputs[0])
    sample = new("ShaderNodeTexImage")
    sample.image = tex
    sample.extension = "REPEAT"
    link(coord.outputs[0], sample.inputs[0])
    split = new("ShaderNodeSeparateXYZ")
    link(mapping.outputs[0], split.inputs[0])
    inside = new("ShaderNodeMath")
    inside.operation = "COMPARE"
    inside.inputs[1].default_value = 0.
    inside.inputs[2].default_value = .35
    link(split.outputs[1], inside.inputs[0])
    weight = new("ShaderNodeMath")
    weight.operation = "MULTIPLY"
    link(sample.outputs[0], weight.inputs[0])
    link(inside.outputs[0], weight.inputs[1])
    color = new("ShaderNodeMixRGB")
    color.inputs[2].default_value = (.236, .098, .044, 1.)
    link(weight.outputs[0], color.inputs[0])
    link(wool.outputs[0], color.inputs[1])
    link(color.outputs[0], multiply.inputs[2])
