/**
 * The review board: the level with the remade set, a platform built from it, today's plate
 * beside the remake, 1:1 details, and the sheet itself.
 */
import { Img, newImg, save, load, resize, blit } from '../blue_ground_tileset/img';
import { build, T, AW } from './remake';
import { readFileSync } from 'fs';

const OUT = '../../../tmp/ref';
const SRC = '../../../Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png';
const SCENE = '../../../Src/Environment/World/Chamber Of The First Weave.tscn';

const sheet = build();
const atlas = sheet.img;

function cell(cx: number, cy: number): Img {
  const o = newImg(T, T);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const si = ((cy * T + y) * AW + cx * T + x) * 4, di = (y * T + x) * 4;
    o.d[di] = atlas.d[si]; o.d[di + 1] = atlas.d[si + 1];
    o.d[di + 2] = atlas.d[si + 2]; o.d[di + 3] = atlas.d[si + 3];
  }
  return o;
}

/** Composite with alpha, over whatever is already there. */
function paste(dst: Img, src: Img, x: number, y: number) {
  for (let yy = 0; yy < src.h; yy++) for (let xx = 0; xx < src.w; xx++) {
    const tx = x + xx, ty = y + yy;
    if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    const si = (yy * src.w + xx) * 4, di = (ty * dst.w + tx) * 4;
    const a = src.d[si + 3] / 255;
    if (a === 0) continue;
    const da = dst.d[di + 3] / 255;
    const oa = a + da * (1 - a);
    for (let k = 0; k < 3; k++)
      dst.d[di + k] = (src.d[si + k] * a + dst.d[di + k] * da * (1 - a)) / oa;
    dst.d[di + 3] = oa * 255;
  }
}

/* --------------------------------------------------------------- the level */

type Cell = { x: number; y: number; ax: number; ay: number; alt: number };
function layerCells(name: string): Cell[] {
  const text = readFileSync(SCENE, 'utf8');
  const block = text.split(/\r?\n\[node /).slice(1).find((b) => b.startsWith(`name="${name}"`))!;
  const buf = Buffer.from(block.match(/tile_map_data = PackedByteArray\("([^"]*)"\)/)![1], 'base64');
  const out: Cell[] = [];
  for (let o = 2; o + 12 <= buf.length; o += 12)
    out.push({
      x: buf.readInt16LE(o), y: buf.readInt16LE(o + 2),
      alt: buf.readInt16LE(o + 10),
      ax: buf.readInt16LE(o + 6), ay: buf.readInt16LE(o + 8),
    });
  return out;
}

function flipImg(img: Img, fh: boolean, fv: boolean): Img {
  const o = newImg(img.w, img.h);
  for (let y = 0; y < img.h; y++) for (let x = 0; x < img.w; x++) {
    const sx = fh ? img.w - 1 - x : x, sy = fv ? img.h - 1 - y : y;
    const si = (sy * img.w + sx) * 4, di = (y * img.w + x) * 4;
    o.d[di] = img.d[si]; o.d[di + 1] = img.d[si + 1];
    o.d[di + 2] = img.d[si + 2]; o.d[di + 3] = img.d[si + 3];
  }
  return o;
}

function autotile(cells: Cell[]): Cell[] {
  const key = (x: number, y: number) => `${x},${y}`;
  const occ = new Map<string, Cell>();
  for (const c of cells) occ.set(key(c.x, c.y), c);
  const map: Record<string, [number, number]> = {
    TL: [0, 0], T: [1, 0], TR: [2, 0],
    L: [0, 1], M: [1, 1], R: [2, 1],
    BL: [0, 2], B: [1, 2], BR: [2, 2],
  };
  const out: Cell[] = [];
  for (const c of cells) {
    const N = occ.has(key(c.x, c.y - 1)), S = occ.has(key(c.x, c.y + 1));
    const W = occ.has(key(c.x - 1, c.y)), E = occ.has(key(c.x + 1, c.y));
    let name: string;
    if (!N && !S && !W && !E) { out.push({ ...c, ax: 3, ay: 3, alt: 0 }); continue; }
    if (!N && !W) name = 'TL';
    else if (!N && !E) name = 'TR';
    else if (!S && !W) name = 'BL';
    else if (!S && !E) name = 'BR';
    else if (!N) name = 'T';
    else if (!S) name = 'B';
    else if (!W) name = 'L';
    else if (!E) name = 'R';
    else name = 'M';
    const [ax, ay] = map[name];
    out.push({ ...c, ax, ay, alt: 0 });
  }
  return out;
}

function renderLevel(px: number, tiles?: Cell[]): Img {
  const cells = tiles ?? layerCells('ChamberTileMap');
  let minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
  for (const c of cells) {
    minX = Math.min(minX, c.x); maxX = Math.max(maxX, c.x);
    minY = Math.min(minY, c.y); maxY = Math.max(maxY, c.y);
  }
  const small = px;
  const canvas = newImg((maxX - minX + 1) * small, (maxY - minY + 1) * small, [12, 14, 15, 255]);
  const cache = new Map<string, Img>();
  for (const c of cells) {
    const fh = (c.alt & 4096) !== 0, fv = (c.alt & 8192) !== 0;
    const key = `${c.ax},${c.ay},${fh},${fv}`;
    let tile = cache.get(key);
    if (!tile) {
      const base = cell(c.ax, c.ay);
      tile = resize(fh || fv ? flipImg(base, fh, fv) : base, small, small);
      cache.set(key, tile);
    }
    paste(canvas, tile, (c.x - minX) * small, (c.y - minY) * small);
  }
  return canvas;
}

/* ------------------------------------------------------------------ panels */

const placedTiles = layerCells('ChamberTileMap');
// the level is composed for the README's numbers, not for the board: at 1/4 scale its
// forty small rooms read as a plan, which says nothing about the tileset's craft.

// a platform: caps, fill, a deep underside, and a lone one-tile ledge
const TL = cell(0, 0), TT = cell(1, 0), TR = cell(2, 0);
const LL = cell(0, 1), MM = cell(1, 1), RR = cell(2, 1);
const BL = cell(0, 2), BB = cell(1, 2), BR = cell(2, 2);
const DEEP = cell(3, 0), SINGLE = cell(3, 3);
const plan: (Img | null)[][] = [
  [TL, TT, TT, TR, null],
  [LL, MM, MM, RR, SINGLE],
  [LL, MM, MM, RR, null],
  [BL, BB, BB, BR, null],
  [null, DEEP, DEEP, null, null],
];
const platform = newImg(5 * T, 5 * T, [12, 14, 15, 255]);
for (let y = 0; y < plan.length; y++) for (let x = 0; x < 5; x++) {
  const src = plan[y][x];
  if (src) paste(platform, src, x * T, y * T);
}
const platformView = resize(platform, 742, 742);

// today's plate, at the same scale as the remake
const oldAtlas = await load(SRC);
const oldPlate = resize(cropTo(oldAtlas, 45, 26, 679, 721), 246, 261);
const newPlate = resize(resize(platform, 768, 768), 246, 246);

function cropTo(s: Img, x: number, y: number, w: number, h: number): Img {
  const o = newImg(w, h);
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const si = ((y + yy) * s.w + (x + xx)) * 4, di = (yy * w + xx) * 4;
    o.d[di] = s.d[si]; o.d[di + 1] = s.d[si + 1];
    o.d[di + 2] = s.d[si + 2]; o.d[di + 3] = s.d[si + 3];
  }
  return o;
}

/* ------------------------------------------------------------------- board */

const W = 1400;
const M = 40;
const GAP = 24;
const parts: { img: Img; x: number; y: number }[] = [];
let y = M;

const rowY = y;
parts.push({ img: platformView, x: M, y: rowY });
parts.push({ img: oldPlate, x: M + 742 + GAP, y: rowY });
parts.push({ img: newPlate, x: M + 742 + GAP, y: rowY + oldPlate.h + GAP });
const rowH = Math.max(742, oldPlate.h + GAP + newPlate.h);
y = rowY + rowH + GAP;

const details: Img[] = [
  cropTo(platform, 0, 0, 320, 320),
  cropTo(platform, 256, 0, 320, 220),
  cropTo(platform, 256, 3 * T - 90, 320, 320),
  cropTo(platform, 4 * T, T, 256, 256),
];
let dx = M;
const detailY = y;
for (const dImg of details) {
  parts.push({ img: dImg, x: dx, y: detailY });
  dx += dImg.w + 16;
}
y = detailY + 320 + GAP;

const sheetView = resize(atlas, 205, 320);
parts.push({ img: sheetView, x: M, y });

const H = y + 320 + M;
const board = newImg(W, Math.max(H, y + 360), [12, 14, 15, 255]);
for (const p of parts) paste(board, p.img, p.x, p.y);

await save(board, `${OUT}/board.png`);
console.log(`board ${board.w}x${board.h}`);
