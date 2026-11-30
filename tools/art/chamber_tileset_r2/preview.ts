/**
 * Preview stage: composes a room from the finished atlases so the kit can be judged
 * without opening Godot. Covers the cases a reviewer needs to see: a 1-tile-wide slot,
 * concave and convex corners, a bordered ceiling run, a one-way ledge, a floating 1x1
 * block, a fill overlay and both ramp directions.
 *
 * Writes Assets/chamber_of_first_weave/TilesR2/tileset_r2_preview.png
 */
import { Jimp } from 'jimp';
import { IT, newImg, crop, blit, load, hash } from './img';
import { canonMask } from './art';

const T = IT;
const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const ground = await load(OUT + 'cotfw_tileset_r2_ground_256.png');
const struct = await load(OUT + 'cotfw_tileset_r2_structures_256.png');
const detail = await load(OUT + 'cotfw_tileset_r2_detail_256.png');
const layout = await Bun.file(OUT + 'tileset_r2_layout.json').json();

const byMask = new Map<number, { x: number; y: number }>();
for (const t of layout.ground) byMask.set(t.mask, { x: t.x, y: t.y });

//           1111111111
// 0123456789012345678
const map = [
  '##################', // 0
  '#................#', // 1
  '#........###.....#', // 2  roof of the 1-wide slot
  '#........#.#.....#', // 3  slot: solid either side, concave corners
  '#........#.#.....#', // 4
  '#........###.....#', // 5
  '#................#', // 6
  '#....=====.......#', // 7  one-way ledge
  '#...........##...#', // 8
  '#..........####..#', // 9
  '##################', // 10
];
const W = 18, H = map.length;
map.forEach((r, i) => { if (r.length !== W) throw new Error(`row ${i} = ${r.length}`); });

const solidAt = (x: number, y: number) => {
  if (x < 0 || y < 0 || x >= W || y >= H) return y >= H;
  return map[y][x] === '#';
};

const out = newImg(W * T, H * T, [10, 10, 14, 255]);

// backdrop wall
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (map[y][x] === '#') continue;
  const d = layout.detail[`background_${Math.floor(hash(x, y, 7) * 6)}`];
  blit(out, crop(detail, d.x * T, d.y * T, T, T), x * T, y * T);
}

// terrain
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  const ch = map[y][x];
  if (ch === '=') {
    const mid = layout.structure.one_way_m;
    blit(out, crop(struct, mid.x * T, mid.y * T, T, T), x * T, y * T);
    continue;
  }
  if (ch !== '#') continue;
  const bits =
    (solidAt(x, y - 1) ? 1 : 0) | (solidAt(x + 1, y) ? 2 : 0) | (solidAt(x, y + 1) ? 4 : 0) | (solidAt(x - 1, y) ? 8 : 0) |
    (solidAt(x + 1, y - 1) ? 16 : 0) | (solidAt(x + 1, y + 1) ? 32 : 0) | (solidAt(x - 1, y + 1) ? 64 : 0) | (solidAt(x - 1, y - 1) ? 128 : 0);
  const at = byMask.get(canonMask(bits));
  if (!at) throw new Error('no tile for ' + bits + ' at ' + x + ',' + y);
  blit(out, crop(ground, at.x * T, at.y * T, T, T), x * T, y * T);
}

const clearCell = (x: number, y: number) => {
  for (let yy = 0; yy < T; yy++) for (let xx = 0; xx < T; xx++) {
    const i = ((y * T + yy) * W * T + (x * T + xx)) * 4;
    out.d[i] = 0; out.d[i + 1] = 0; out.d[i + 2] = 0; out.d[i + 3] = 0;
  }
  const d = layout.detail.background_1;
  blit(out, crop(detail, d.x * T, d.y * T, T, T), x * T, y * T);
};

// the bordered ceiling run: the dedicated arched soffit replaces the terrain band
const ceilingParts: [string, number][] = [['ceiling_l', 7], ['ceiling_m', 8], ['ceiling_r', 9]];
for (const [name, x] of ceilingParts) {
  clearCell(x, 0);
  const s = layout.structure[name];
  blit(out, crop(struct, s.x * T, s.y * T, T, T), x * T, 0);
}

// ramp specimens: 45 up-right on the floor, the gentle pair climbing into the steps
const ramps: [string, number, number][] = [
  ['slope_45_ur', 2, 9],
  ['slope_45_ul', 3, 9],
  ['slope_gentle_ur_low', 9, 9],
  ['slope_gentle_ur_high', 10, 9],
];
for (const [name, x, y] of ramps) {
  clearCell(x, y);
  const s = layout.structure[name];
  blit(out, crop(struct, s.x * T, s.y * T, T, T), x * T, y * T);
}

// a floating 1x1 block (the single-tile case)
blit(out, crop(ground, byMask.get(0)!.x * T, byMask.get(0)!.y * T, T, T), 4 * T, 6 * T);

// a worn-slab overlay on the floor: how to break up the repeated interior tile
{
  const o = layout.detail.scatter_2;
  blit(out, crop(detail, o.x * T, o.y * T, T, T), 6 * T, 10 * T);
  const o2 = layout.detail.scatter_0;
  blit(out, crop(detail, o2.x * T, o2.y * T, T, T), 13 * T, 10 * T);
}

// decoration
const deco: [string, number, number, number][] = [
  ['moss_fern', 4, 9, 0],
  ['moss_tuft', 8, 9, -10],
  ['moss_star', 15, 9, 0],
  ['moss_fern', 4, 6, -6],
  ['moss_tuft', 12, 6, 0],
  ['arch_bracket', 8, 0, 0],
  ['hanging_vine', 5, 1, 0],
  ['hanging_vine', 14, 1, 0],
  ['rubble', 7, 9, 0],
  ['brass_stud', 4, 6, 0],
];
for (const [name, x, y, oy] of deco) {
  const d = layout.detail[name];
  if (!d) continue;
  const spr = crop(detail, d.x * T, d.y * T, T, T);
  if (name === 'arch_bracket') blit(out, spr, x * T, y * T + 48);
  else if (name === 'hanging_vine') blit(out, spr, x * T, y * T + 78);
  else if (name === 'brass_stud') blit(out, spr, x * T, y * T - 40);
  else blit(out, spr, x * T, y * T + oy);
}

// 2x downscale: still 1:1 readable, and a sane file size for the repo
const j = Jimp.fromBitmap({ data: Buffer.from(out.d), width: out.w, height: out.h }).resize({ w: 2304 });
await j.write(OUT + 'tileset_r2_preview.png');
console.log('preview', out.w, out.h, '->', j.bitmap.width);
