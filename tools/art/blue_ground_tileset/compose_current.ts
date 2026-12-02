import { Jimp } from "jimp";
import { readFileSync, existsSync, mkdirSync } from "fs";

const P = "../../../Src/Environment/World/Chamber Of The First Weave.tscn";
const ATLAS = "../../../Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png";
const OUT = "../../../tmp/ref";
if (!existsSync(OUT)) mkdirSync(OUT, { recursive: true });

const T = 256;
const text = readFileSync(P, "utf8");
const blocks = text.split(/\r?\n\[node /).slice(1);

type Cell = { x: number; y: number; ax: number; ay: number; alt: number };

function cellsOf(layer: string): Cell[] {
  const b = blocks.find((b) => b.startsWith(`name="${layer}"`))!;
  const data = b.match(/tile_map_data = PackedByteArray\("([^"]*)"\)/)![1];
  const buf = Buffer.from(data, "base64");
  const out: Cell[] = [];
  for (let o = 2; o + 12 <= buf.length; o += 12) {
    out.push({
      x: buf.readInt16LE(o),
      y: buf.readInt16LE(o + 2),
      ax: buf.readInt16LE(o + 6),
      ay: buf.readInt16LE(o + 8),
      alt: buf.readInt16LE(o + 10),
    });
  }
  return out;
}

const layer = process.argv[2] ?? "ChamberTileMap";
const rx = Number(process.argv[3] ?? 0);
const ry = Number(process.argv[4] ?? 0);
const rw = Number(process.argv[5] ?? 4);
const rh = Number(process.argv[6] ?? 3);

const cells = cellsOf(layer);
const atlas = await Jimp.read(ATLAS);
const canvas = new Jimp({ width: rw * T, height: rh * T, color: 0x0b0e10ff });
let drawn = 0;
for (const c of cells) {
  if (c.x < rx || c.x >= rx + rw || c.y < ry || c.y >= ry + rh) continue;
  let tile = atlas.clone().crop({ x: c.ax * T, y: c.ay * T, w: T, h: T });
  const fh = (c.alt & 4096) !== 0;
  const fv = (c.alt & 8192) !== 0;
  if (fh || fv) {
    try {
      tile = tile.clone().flip({ horizontal: fh, vertical: fv });
    } catch {
      tile = tile.clone().flip(fh, fv);
    }
  }
  canvas.composite(tile, (c.x - rx) * T, (c.y - ry) * T);
  drawn++;
}
const path = `${OUT}/cur_${layer}_${rx}_${ry}.jpg`;
await canvas.write(path as `${string}.${string}`);
console.log(`wrote ${path} ${canvas.bitmap.width}x${canvas.bitmap.height} (${drawn} cells)`);

// luminance of the plate interior vs its rail, measured on the atlas piece
const plate = atlas.clone().crop({ x: 45, y: 26, w: 679, h: 721 });
const d = plate.bitmap.data;
const lum = (i: number) => 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
let interior = 0, interiorN = 0, bright = 0, brightN = 0, green = 0;
for (let y = 120; y < 600; y++) {
  for (let x = 120; x < 560; x++) {
    const i = (y * 679 + x) * 4;
    if (d[i + 3] < 8) continue;
    const L = lum(i);
    if (d[i + 1] > d[i] + 10 && d[i + 1] > d[i + 2] + 6) green++;
    if (L > 90) { bright += L; brightN++; } else { interior += L; interiorN++; }
  }
}
console.log(`plate interior: mean luminance ${(interior / interiorN).toFixed(1)} over ${interiorN} px; ${brightN} px above 90; ${green} green px`);
