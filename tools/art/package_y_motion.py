"""Package the isolated render comparison with Pillow and ffmpeg.

Run after the Godot pose capture, Blender sequence and four Godot replays.
Pass the output folder as the first argument, or set GUARD_REVIEW_DIR.
"""
from collections import Counter
from pathlib import Path
import hashlib
import json
import os
import subprocess
import sys
import zipfile

from PIL import Image, ImageChops, ImageDraw, ImageFont


root = Path(sys.argv[1] if len(sys.argv) > 1 else os.environ["GUARD_REVIEW_DIR"])
lab = Path(__file__).resolve().parents[2]/"docs/verification/player-look-lab"
frames = 204
fps = 60
font = os.environ.get("GUARD_FONT", "C:/Windows/Fonts/segoeuib.ttf")
ink = "#17161c"
cream = "#fff1db"
gold = "#e9ae60"


def check_frames():
    poses = root/"poses"
    expected = (poses/"timing.tsv").read_bytes()
    rows = expected.decode().splitlines()
    assert len(rows) == frames
    actions = Counter(r.split("\t")[2] for r in rows)
    assert actions == {"Idle": 96, "Run": 60, "Ground_Strike_0": 24, "Ground_Strike_1": 24}
    assert [i for i, row in enumerate(rows) if row.endswith("\ttrue")] == list(range(72, 140))
    for label in ["live-close", "live-play", "cycles-close", "cycles-play"]:
        assert (root/label/"timing.tsv").read_bytes() == expected, label
    unique = set()
    overlaps = []
    for i in range(frames):
        key = f"{i:04d}"
        frame = root/"prints"/(key+".png")
        unique.add(hashlib.sha256(frame.read_bytes()).digest())
        with Image.open(frame) as art, Image.open(poses/key/"dyes.png") as dye:
            assert art.size == dye.size == (1600, 1800)
            assert art.mode == "RGBA"
            # Verify registration and ensure the outline wasn't clipped.
            x, y, r, b = bounds = art.getbbox()
            assert x > 0 and y > 0 and r < 1600 and b < 1800, key
            assert max(abs(u-v) for u, v in zip(bounds, dye.getbbox())) <= 3, key
            # Compare the entire silhouette, including the weapon and fingers.
            a, b = [im.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
                    for im in (art, dye)]
            intersection = ImageChops.darker(a, b).histogram()[255]
            union = ImageChops.lighter(a, b).histogram()[255]
            overlaps.append(intersection / union)
            assert overlaps[-1] > .98, (key, overlaps[-1])
    print(f"Worst silhouette overlap {min(overlaps):.3%} on {overlaps.index(min(overlaps))}")
    assert len(unique) == frames
    print(len(unique), "unique full resolution Cycles images", actions)


def bar(width, height, zoom, action, slow):
    image = Image.new("RGB", (width*2, height), ink)
    draw = ImageDraw.Draw(image)
    large = zoom == "close"
    face = ImageFont.truetype(font, 34 if large else 19)
    tag = ImageFont.truetype(font, 26 if large else 14)
    pad = 32 if large else 14
    for x, letter, text in [(0, "Y", "Live"), (width, "C", "Cycles + ink")]:
        draw.text((x+pad, height//2), letter, font=face, anchor="lm", fill=gold)
        draw.text((x+pad+(48 if large else 25), height//2), text, font=face, anchor="lm", fill=cream)
    draw.text((width-pad, height//2), action, font=tag, anchor="rm", fill=gold)
    draw.text((2*width-pad, height//2), "Half speed" if slow else "60 FPS", font=tag,
              anchor="rm", fill=cream)
    return image


def package(zoom):
    # A crop at native screen resolution. Retain both attack trails and the
    # upper edge of the blade, without including the debug controls.
    w, h, left, top, title = (960, 690, 80, 86, 78) if zoom == "close" else (360, 230, 60, 52, 44)
    output = lab/f"guard-motion-{zoom}.mp4"
    cmd = ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
           "-s", f"{w*2}x{h+title}", "-framerate", str(fps), "-i", "pipe:0",
           "-an", "-c:v", "libx264", "-preset", "fast", "-crf", "15", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", str(output)]
    headers = {}
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as proc:
        for slow in [False, True]:
            for i in range(frames):
                action = "Idle" if i < 72 else "Run" if i < 140 else "Sword combo"
                if (action, slow) not in headers:
                    headers[action, slow] = bar(w, title, zoom, action, slow)
                picture = Image.new("RGB", (2*w, h+title), ink)
                picture.paste(headers[action, slow])
                for x, name in [(0, "live"), (w, "cycles")]:
                    with Image.open(root/f"{name}-{zoom}"/f"{i:04d}.png") as source:
                        crop = source.crop((left, top, left+w, top+h)).convert("RGB")
                    if x == 0:
                        live = crop
                    else:
                        region = ImageChops.difference(live, crop).getbbox()
                        assert region and region[0] > 0 and region[2] < w and region[1] > 0 and region[3] < h, (zoom, i, region)
                    picture.paste(crop, (x, title))
                pixels = picture.tobytes()
                proc.stdin.write(pixels)
                if slow:
                    proc.stdin.write(pixels)
                elif i in (18, 96, 154, 174):
                    picture.save(root/f"example-{zoom}-{i}.png")
        proc.stdin.close()
        assert proc.wait() == 0
    stream = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,nb_frames,avg_frame_rate,duration", "-of", "json", str(output)
    ]))["streams"][0]
    print(output.name, stream)
    assert int(stream["nb_frames"]) == frames*3 and stream["avg_frame_rate"] == "60/1"


def full_size():
    # For inspection outside the game. Keep every source pixel and the same
    # facing as the replay. The PNGs are straight alpha on a plain warm field.
    output = root/"Cycles-C-1600x1800-60fps.mp4"
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-framerate", str(fps), "-i", str(root/"prints/%04d.png"),
        "-f", "lavfi", "-i", "color=0x81745e:s=1600x1800:r=60",
        "-filter_complex", "[0:v]hflip=enable='between(n,72,139)'[sprite];"
                           "[1:v][sprite]overlay=shortest=1:format=rgb,format=yuv420p",
        "-frames:v", str(frames), "-an", "-c:v", "libx264", "-preset", "fast",
        "-crf", "14", "-movflags", "+faststart", str(output)
    ], check=True)
    stream = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
        "stream=width,height,nb_frames,avg_frame_rate", "-of", "json", str(output)
    ]))["streams"][0]
    print(output.name, stream)
    assert (stream["width"], stream["height"]) == (1600, 1800)
    assert int(stream["nb_frames"]) == frames and stream["avg_frame_rate"] == "60/1"


def archive():
    output = root/"Cycles-C-1600x1800-60fps.zip"
    with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_STORED) as z:
        for i in range(frames):
            z.write(root/"prints"/f"{i:04d}.png", f"guard-{i:04d}.png")
        z.write(root/"poses/timing.tsv", "timing.tsv")
        z.writestr("README.txt", "Motion proof, 204 transparent frames at 60 Hz.\n"
                   "Timing columns are frame, clip, action, time in clip, hand position, player position, flip horizontally.\n"
                   "Frames face right. Godot applies mirroring, the outer line, scene lighting and sword trails separately.\n")
    with zipfile.ZipFile(output) as z:
        assert z.testzip() is None


if __name__ == "__main__":
    check_frames()
    for which in ["play", "close"]:
        package(which)
    full_size()
    archive()
