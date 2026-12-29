"""python tools/art/package_live_wash.py WASH_DIR GUARD_MOTION_DIR [play|close] [--deep DEEP_DIR]

Build a synchronized triptych from native Godot captures. Requires Pillow,
ffmpeg and ffprobe. The second pass repeats frames for a half-speed replay.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess

from PIL import Image, ImageChops, ImageDraw, ImageFont

lab = Path(__file__).resolve().parents[2]/"docs/verification/player-look-lab"
font = os.environ.get("GUARD_FONT", "C:/Windows/Fonts/segoeuib.ttf")
aa = ("AA", "Live 3D", "Wash")
reference = ("C", "Blender", "Cycles")
frames = 204


def title(width, height, slow, names, detail=False):
    large = width > 500
    result = Image.new("RGB", (width*3, height), "#19171e")
    pen = ImageDraw.Draw(result)
    face = ImageFont.truetype(font, 31 if large else 17)
    small = ImageFont.truetype(font, 22 if large else 13)
    pad = 27 if large else 12
    for i, (key, medium, style) in enumerate(names):
        x = width*i
        pen.text((x+pad, height//2), key, font=face, anchor="lm", fill="#edb965")
        pen.text((x+pad*4, height//2), medium+" / "+style, font=face, anchor="lm", fill="#fff1db")
        pen.text((x+width-pad, height//2), "2x crop" if detail else ("Half speed" if slow else "60 fps"),
                 font=small, anchor="rm", fill="#d6bd9e")
    return result


def read(path, rect):
    with Image.open(path) as source:
        return source.crop(rect).convert("RGB")


def package(wash, guard, zoom, deep=None):
    w, h, x, y, bar = (960, 690, 80, 86, 78) if zoom == "close" else (360, 230, 60, 52, 44)
    rect = (x, y, x+w, y+h)
    dirs = [guard/f"live-{zoom}", wash/f"wash-{zoom}", guard/f"cycles-{zoom}"]
    names = [("Y", "Live 3D", "Storybook"), aa, reference]
    prefix = "wash"
    if deep:
        dirs[:2] = [wash/f"wash-{zoom}", deep/f"deep-{zoom}"]
        names = [aa, ("AB", "Live 3D", "Deep ink"), reference]
        prefix = "deep"
    timing = (guard/"poses/timing.tsv").read_bytes()
    assert len(timing.splitlines()) == frames
    for folder in dirs:
        assert (folder/"timing.tsv").read_bytes() == timing, folder
    image = Image.new("RGB", (w*3, h+bar))
    out = lab/f"{prefix}-{zoom}.mp4"
    command = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
               "-s", f"{image.width}x{image.height}", "-framerate", "60", "-i", "pipe:0",
               "-an", "-c:v", "libx264", "-crf", "12", "-preset", "fast", "-g", "30",
               "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out)]
    errors = [[0, 0] for _ in range(3)]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as encoder:
        for copies in (1, 2):
            image.paste(title(w, bar, copies == 2, names))
            for i in range(frames):
                parts = [read(folder/f"{i:04d}.png", rect) for folder in dirs]
                for j, part in enumerate(parts):
                    image.paste(part, (j*w, bar))
                    if copies == 1 and j < 2:
                        delta = ImageChops.difference(part, parts[2])
                        bounds = delta.getbbox()
                        assert bounds and min(bounds[:2]) > 0 and bounds[2] < w and bounds[3] < h, (i, j, bounds)
                        errors[(i >= 72)+(i >= 140)][j] += sum(
                            k%256 * n for k, n in enumerate(delta.histogram()))
                if copies == 1 and i == (96 if zoom == "play" else 18):
                    image.save(out.with_suffix(".png"))
                    if deep and zoom == "close":
                        # Match the reviewer's pants detail with identical crops.
                        detail = Image.new("RGB", (3*488, 44+300))
                        detail.paste(title(488, 44, False, names, detail=True))
                        for j, part in enumerate(parts):
                            crop = part.crop((444-x, 374-y, 688-x, 524-y))
                            detail.paste(crop.resize((488, 300), Image.Resampling.LANCZOS), (488*j, 44))
                        detail.save(lab/"deep-hem.png")
                pixels = image.tobytes()
                for repeat in range(copies):
                    encoder.stdin.write(pixels)
        encoder.stdin.close()
        assert encoder.wait() == 0
    stats = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,nb_frames,avg_frame_rate", "-of", "json", str(out)]))["streams"][0]
    assert int(stats["nb_frames"]) == frames*3 and stats["avg_frame_rate"] == "60/1"
    print(out.name, stats, errors)
    for name, (baseline, candidate) in zip(("idle", "run", "combo", "all"), errors+[list(map(sum, zip(*errors)))]):
        print(name, round(100*(1-candidate/baseline), 2), "percent reduction in total absolute RGB error")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wash", type=Path)
    parser.add_argument("guard", type=Path)
    parser.add_argument("scale", nargs="*", metavar="play|close")
    parser.add_argument("--deep", type=Path)
    args = parser.parse_args()
    for scale in args.scale or ("play", "close"):
        if scale not in ("play", "close"):
            parser.error("Choose play or close")
        package(args.wash, args.guard, scale, args.deep)
