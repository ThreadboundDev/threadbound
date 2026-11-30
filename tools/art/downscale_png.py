"""Downscale PNGs with Blender's image API (no ImageMagick/Pillow required).

Run with Blender 5.2 --background --factory-startup --python
tools/art/downscale_png.py -- <max-width> <out-dir> <png>...
"""

import os
import sys

import bpy


def main() -> None:
    argv = sys.argv
    i = argv.index("--")
    max_width = int(argv[i + 1])
    out_dir = os.path.abspath(argv[i + 2])
    paths = argv[i + 3:]
    os.makedirs(out_dir, exist_ok=True)

    for path in paths:
        img = bpy.data.images.load(os.path.abspath(path), check_existing=False)
        w, h = img.size
        scale = min(1.0, max_width / w)
        img.scale(max(1, int(w * scale)), max(1, int(h * scale)))
        img.filepath_raw = os.path.join(out_dir, os.path.basename(path))
        img.file_format = "PNG"
        img.save()
        print(f"wrote {img.filepath_raw} ({img.size[0]}x{img.size[1]})")
        bpy.data.images.remove(img)


main()
