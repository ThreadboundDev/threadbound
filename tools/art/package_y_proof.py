"""Compare the illustrated Y viewport with PNG playback, BC7 and Cycles C.

Usage: python tools/art/package_y_proof.py NEW_CAPTURE_DIR GUARD_MOTION_DIR
Use full, unedited game captures. Pillow, ffmpeg and ffprobe required.
"""
from pathlib import Path
import hashlib
import json
import os
import subprocess
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont


proof, cycles = map(Path, sys.argv[1:3])
lab = Path(__file__).resolve().parents[2]/"docs/verification/player-look-lab"
font = os.environ.get("GUARD_FONT", "C:/Windows/Fonts/segoeuib.ttf")
labels = ["Live 3D", "PNG 100%", "BC7 75%", "Blender Cycles"]
letters = ["Y", "Y", "Y", "C"]
poses = {18: "idle", 96: "run", 154: "strike"}
frames = 204


def title(w, h, index):
    image = Image.new("RGB", (w, h), "#19171e")
    draw = ImageDraw.Draw(image)
    face = ImageFont.truetype(font, 32 if w > 500 else 17)
    tag = ImageFont.truetype(font, 23 if w > 500 else 13)
    pad = 28 if w > 500 else 12
    draw.text((pad, h//2), letters[index], font=face, anchor="lm", fill="#e9ae60")
    draw.text((pad*3, h//2), labels[index], font=face, anchor="lm", fill="#fff1db")
    draw.text((w-pad, h//2), "Different lighting" if index == 3 else "Inked storybook",
              font=tag, anchor="rm", fill="#ddbd8c")
    return image


def read(path, rect):
    with Image.open(path) as source:
        return source.crop(rect).convert("RGB")


def package(zoom):
    w, h, x, y, bar = (960, 690, 80, 86, 68) if zoom == "close" else (360, 230, 60, 52, 42)
    rect = (x, y, x+w, y+h)
    dirs = [proof/f"{name}-{zoom}" for name in ("live", "png", "y75")] + [cycles/f"cycles-{zoom}"]
    timing = (cycles/"poses/timing.tsv").read_bytes()
    assert len(timing.splitlines()) == frames
    for folder in dirs:
        assert (folder/"timing.tsv").read_bytes() == timing, folder
    image = Image.new("RGB", (w*2, 2*(h+bar)))
    headers = [title(w, bar, j) for j in range(4)]
    for j, header in enumerate(headers):
        image.paste(header, (j%2*w, j//2*(h+bar)))
    out = lab/f"proof-{zoom}.mp4"
    command = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
               "-s", f"{image.width}x{image.height}", "-framerate", "60", "-i", "pipe:0",
               "-an", "-c:v", "libx264", "-crf", "12", "-preset", "fast", "-g", "30",
               "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out)]
    distinct = set()
    with subprocess.Popen(command, stdin=subprocess.PIPE) as encoder:
        for i in range(frames):
            key = f"{i:04d}.png"
            files = [folder/key for folder in dirs]
            assert files[0].read_bytes() == files[1].read_bytes(), (zoom, i, "PNG mismatch")
            parts = [read(path, rect) for path in files]
            distinct.add(hashlib.sha256(parts[2].tobytes()).digest())
            for other in parts[2:]:
                bounds = ImageChops.difference(parts[0], other).getbbox()
                assert bounds and bounds[0] > 0 and bounds[1] > 0 and bounds[2] < w and bounds[3] < h, (i, bounds)
            for j, part in enumerate(parts):
                image.paste(part, (j%2*w, j//2*(h+bar)+bar))
            if i in poses:
                image.save(lab/f"proof-{zoom}-{poses[i]}.png")
            encoder.stdin.write(image.tobytes())
        encoder.stdin.close()
        assert encoder.wait() == 0
    assert len(distinct) == frames
    stats = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,nb_frames,avg_frame_rate", "-of", "json", str(out)]))["streams"][0]
    assert int(stats["nb_frames"]) == frames and stats["avg_frame_rate"] == "60/1"
    print(out.name, stats, "204 identical live / PNG pairs")


if __name__ == "__main__":
    for scale in sys.argv[3:] or ("play", "close"):
        package(scale)
