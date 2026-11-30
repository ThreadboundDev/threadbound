/**
 * Preview stage: composes a room from the finished atlases so the kit can be judged
 * without opening Godot. Writes Assets/chamber_of_first_weave/TilesR2/tileset_r2_preview.png
 */
import { Jimp } from 'jimp';
import { Img, IT, newImg, crop, blit, save, load, hash } from './img';

const T = IT;
const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const ground = await load(OUT + 'cotfw_tileset_r2_ground_256.png');
const struct = await load(OUT + 'cotfw_tileset_r2_structures_256.png');
const detail = await load(OUT + 'cotfw_tileset_r2_detail_256.png');
const layout = await Bun.file(OUT + 'tileset_r2_layout.json').json();

const byMask = new Map<number, { x: number; y: number }>();
for (const t of layout.ground) byMask.set(t.mask, { x: t.x, y: t.y });

const map = [
  '##################',
  '#................#',
  '#................#',
  '#....=====.......#',
  '#................#',
  '#...........##...#',
  '##.........####..#',
  '###.......#####..#',
  '####.....######..#',
  '#####...#######..#',
  '##################',
];
const W = 18, H = map.length;
map.forEach((r, i) => { if (r.length !== W) throw new Error(`row ${i} = ${r.length}`); });

const solidAt = (x: number, y: number) => {
  if (x < 0 || y < 0 || x >= W || y >= H) return y >= H;
  return map[y][x] === '#';
};
const canon = (b: number) => {
  const N = b & 1, E = b & 2, S = b & 4, Wb = b & 8;
  if (!(N && E)) b &= ~16;
  if (!(E && S)) b &= ~32;
  if (!(S && Wb)) b &= ~64;
  if (!(Wb && N)) b &= ~128;
  return b;
};

const out = newImg(W * T, H * T, [10, 10, 14, 255]);

// backdrop wall
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (map[y][x] === '#') continue;
  const v = Math.floor(hash(x, y, 7) * 6);
  const d = layout.detail[`background_${v}`];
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
  const at = byMask.get(canon(bits));
  if (!at) throw new Error('no tile for ' + bits + ' at ' + x + ',' + y);
  blit(out, crop(ground, at.x * T, at.y * T, T, T), x * T, y * T);
}

// two ramps replacing the staircase's top steps so the slope kit is visible
const ramps: [string, number, number][] = [
  ['slope_45_ur', 3, 8],
  ['slope_45_ur', 2, 9],
  ['slope_45_ul', 13, 7],
];
for (const [name, x, y] of ramps) {
  const s = layout.structure[name];
  for (let yy = 0; yy < T; yy++) for (let xx = 0; xx < T; xx++) {
    const i = ((y * T + yy) * W * T + (x * T + xx)) * 4;
    out.d[i] = 0; out.d[i + 1] = 0; out.d[i + 2] = 0; out.d[i + 3] = 0;
  }
  const bg = layout.detail.background_1;
  blit(out, crop(detail, bg.x * T, bg.y * T, T, T), x * T, y * T);
  blit(out, crop(struct, s.x * T, s.y * T, T, T), x * T, y * T);
}

// a single framed block (the 1x1 use case)
{
  const at = byMask.get(0)!;
  blit(out, crop(ground, at.x * T, at.y * T, T, T), 7 * T, 5 * T);
}

// decoration
const deco: [string, number, number, number][] = [
  ['moss_fern', 3, 9, 0],
  ['moss_tuft', 6, 9, -10],
  ['moss_star', 10, 9, 0],
  ['moss_fern', 4, 6, -6],
  ['moss_tuft', 13, 6, 0],
  ['arch_bracket', 8, 0, 0],
  ['hanging_vine', 5, 0, 0],
  ['hanging_vine', 14, 0, 0],
  ['rubble', 11, 9, 0],
  ['brass_stud', 7, 5, 0],
];
for (const [name, x, y, oy] of deco) {
  const d = layout.detail[name];
  if (!d) continue;
  const spr = crop(detail, d.x * T, d.y * T, T, T);
  if (name === 'arch_bracket') blit(out, spr, x * T, y * T + 68 - 20);
  else if (name === 'hanging_vine') blit(out, spr, x * T, y * T + 68);
  else if (name === 'brass_stud') blit(out, spr, x * T, y * T - 40);
  else blit(out, spr, x * T, y * T + oy);
}

// 2x downscale: still 1:1 readable, and a sane file size for the repo
const j = Jimp.fromBitmap({ data: Buffer.from(out.d), width: out.w, height: out.h }).resize({ w: 2304 });
await j.write(OUT + 'tileset_r2_preview.png');
console.log('preview', out.w, out.h, '->', j.bitmap.width);
