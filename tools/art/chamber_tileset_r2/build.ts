/**
 * Chamber Tileset R2 builder.
 *
 * Inputs
 *   Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png   (demo motifs)
 *   ArtSource/Chamber/TilesetR2/stone_material_seamless.png   (generated stone)
 *   ArtSource/Chamber/TilesetR2/moss_{fern,tuft,star}.png     (extracted moss)
 *
 * Outputs (Assets/chamber_of_first_weave/TilesR2/)
 *   cotfw_tileset_r2_ground_256.png      47-tile blob terrain
 *   cotfw_tileset_r2_structures_256.png  ramps, one-way ledges, ceilings
 *   cotfw_tileset_r2_detail_256.png      backdrop walls, decor
 *   tileset_r2_layout.json               cell index consumed by tres.ts
 */
import { Img, IT, newImg, crop, blit, save, load, smooth, writeText } from './img';
import {
  buildPieces, renderSolid, renderSlope, renderOneWay, renderCeiling,
  renderBackground, maskOf, canonMask, renderOverlay,
} from './art';

const ROOT = '../../../';
const DEMO = ROOT + 'Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png';
const MAT = ROOT + 'ArtSource/Chamber/TilesetR2/stone_material_seamless.png';
const DECOR = ROOT + 'ArtSource/Chamber/TilesetR2/';
const OUT = ROOT + 'Assets/chamber_of_first_weave/TilesR2/';

const T = IT;
const atlas = await load(DEMO);
const mat = await load(MAT);
const P = buildPieces(atlas);

/* ---------------- 47-tile blob terrain ---------------- */
const uniq: number[] = [];
for (let i = 0; i < 256; i++) { const c = canonMask(i); if (!uniq.includes(c)) uniq.push(c); }
const pc = (v: number) => (v & 1 ? 1 : 0) + (v & 2 ? 1 : 0) + (v & 4 ? 1 : 0) + (v & 8 ? 1 : 0);
const dc = (v: number) => (v & 16 ? 1 : 0) + (v & 32 ? 1 : 0) + (v & 64 ? 1 : 0) + (v & 128 ? 1 : 0);
const order = uniq.slice().sort((a, b) => pc(b) - pc(a) || dc(b) - dc(a) || a - b);
if (order.length !== 47) throw new Error(`expected 47 blob masks, got ${order.length}`);

const COLS = 8, ROWS = 6;
const A = newImg(COLS * T, ROWS * T);
const groundTiles: { x: number; y: number; mask: number }[] = [];
order.forEach((bits, i) => {
  const x = i % COLS, y = Math.floor(i / COLS);
  // mask flags mean "exposed", the bits mean "neighbour solid"
  const m = maskOf(!(bits & 1), !(bits & 2), !(bits & 4), !(bits & 8));
  m.ne = !(bits & 16); m.se = !(bits & 32); m.sw = !(bits & 64); m.nw = !(bits & 128);
  blit(A, renderSolid(P, mat, m), x * T, y * T);
  groundTiles.push({ x, y, mask: bits });
});
await save(A, OUT + 'cotfw_tileset_r2_ground_256.png');

/* ---------------- structure kit ---------------- */
const B = newImg(6 * T, 2 * T);
const add = (img: Img, cx: number, cy: number) => blit(B, img, cx * T, cy * T);

const slopes = [
  { name: 'slope_45_ur', y0: 256, y1: 0, lower: 'none' as const },
  { name: 'slope_45_ul', y0: 0, y1: 256, lower: 'none' as const },
  { name: 'slope_gentle_ur_low', y0: 256, y1: 128, lower: 'none' as const },
  { name: 'slope_gentle_ur_high', y0: 128, y1: 0, lower: 'none' as const },
  { name: 'slope_gentle_ul_low', y0: 0, y1: 128, lower: 'none' as const },
  { name: 'slope_gentle_ul_high', y0: 128, y1: 256, lower: 'none' as const },
];
slopes.forEach((s, i) => add(renderSlope(P, mat, s.y0, s.y1), i, 0));
const oneWays = ['l', 'm', 'r'] as const;
oneWays.forEach((p, i) => add(renderOneWay(P, mat, p), i, 1));
const ceilings = ['l', 'm', 'r'] as const;
ceilings.forEach((p, i) => add(renderCeiling(P, mat, p), 3 + i, 1));
await save(B, OUT + 'cotfw_tileset_r2_structures_256.png');

/* ---------------- backdrop + decor ---------------- */
const C = newImg(6 * T, 3 * T);
const addC = (img: Img, cx: number, cy: number) => blit(C, img, cx * T, cy * T);
for (let v = 0; v < 4; v++) addC(renderBackground(mat, v), v, 0);
addC(renderBackground(mat, 4), 4, 0);
addC(renderBackground(mat, 5), 5, 0);

async function placeSprite(file: string, cellX: number, cellY: number, size: number, registry: Record<string, Img>) {
  const spr = await load(file);
  const scale = Math.min(size / Math.max(spr.w, spr.h), 1.6);
  const w = Math.round(spr.w * scale), h = Math.round(spr.h * scale);
  const out = newImg(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const sx = Math.min(spr.w - 1, Math.floor(x / scale)), sy = Math.min(spr.h - 1, Math.floor(y / scale));
    const si = (sy * spr.w + sx) * 4, di = (y * w + x) * 4;
    for (let c = 0; c < 4; c++) out.d[di + c] = spr.d[si + c];
  }
  blit(C, out, cellX * T + Math.round((T - w) / 2), cellY * T + (T - h));
  registry[`sprite_${cellX}_${cellY}`] = out;
}

await Promise.all([
  placeSprite(DECOR + 'moss_fern.png', 0, 1, 190, {}),
  placeSprite(DECOR + 'moss_tuft.png', 1, 1, 190, {}),
  placeSprite(DECOR + 'moss_star.png', 2, 1, 190, {}),
]);

// the demo's brass arch bracket, cropped to its own alpha
{
  const arch = crop(atlas, 520, 862, 210, 128);
  let minX = 999, minY = 999, maxX = -1, maxY = -1;
  for (let y = 0; y < arch.h; y++) for (let x = 0; x < arch.w; x++) {
    if (arch.d[(y * arch.w + x) * 4 + 3] > 24) { minX = Math.min(minX, x); minY = Math.min(minY, y); maxX = Math.max(maxX, x); maxY = Math.max(maxY, y); }
  }
  const trim = crop(arch, minX, minY, maxX - minX + 1, maxY - minY + 1);
  blit(C, trim, 3 * T + Math.round((T - trim.w) / 2), 1 * T + (T - trim.h));
}
// brass stud from the moulding
blit(C, crop(atlas, 468, 66, 44, 40), 4 * T + 106, 1 * T + 176);
// rubble: a pebble cluster with a soft mask
{
  const rub = crop(mat, 300, 300, 150, 100);
  const out = newImg(rub.w, rub.h);
  for (let y = 0; y < rub.h; y++) for (let x = 0; x < rub.w; x++) {
    const si = (y * rub.w + x) * 4;
    const dx = (x - rub.w / 2) / (rub.w / 2), dy = (y - rub.h / 2) / (rub.h / 2);
    const a = 1 - smooth((Math.hypot(dx, dy) - 0.55) / 0.45);
    for (let c = 0; c < 4; c++) out.d[si + c] = rub.d[si + c];
    out.d[si + 3] = 255 * a;
  }
  blit(C, out, 5 * T + Math.round((T - out.w) / 2), 1 * T + (T - out.h));
}
// hanging vine
{
  const vine = newImg(40, 190);
  for (let y = 0; y < vine.h; y++) {
    const x = 20 + Math.round(6 * Math.sin(y * 0.06));
    for (let w = -2; w <= 2; w++) {
      const i = (y * vine.w + (x + w)) * 4;
      if (i < 0 || i >= vine.d.length) continue;
      vine.d[i] = 46; vine.d[i + 1] = 52; vine.d[i + 2] = 18; vine.d[i + 3] = 255;
    }
    if (y % 14 === 0) for (let k = 0; k < 7; k++) {
      const lx = x + 3 + Math.round(3 * Math.cos(k)), ly = y + k;
      const i = (ly * vine.w + lx) * 4;
      if (ly < vine.h && lx < vine.w) { vine.d[i] = 62; vine.d[i + 1] = 72; vine.d[i + 2] = 24; vine.d[i + 3] = 255; }
    }
  }
  blit(C, vine, 0 * T + 108, 2 * T + 40);
}
// worn-slab overlays for a second layer: they break up a floor made of one interior tile
for (let k = 0; k < 4; k++) blit(C, renderOverlay(mat, k), (1 + k) * T, 2 * T);
await save(C, OUT + 'cotfw_tileset_r2_detail_256.png');

/* ---------------- layout index ---------------- */
const layout = {
  tileSize: T,
  frameBand: 78,
  atlases: {
    ground: 'cotfw_tileset_r2_ground_256.png',
    structure: 'cotfw_tileset_r2_structures_256.png',
    detail: 'cotfw_tileset_r2_detail_256.png',
  },
  ground: groundTiles,
  structure: Object.fromEntries([
    ...slopes.map((s, i) => [s.name, { x: i, y: 0, y0: s.y0, y1: s.y1 }]),
    ...oneWays.map((p, i) => [`one_way_${p}`, { x: i, y: 1 }]),
    ...ceilings.map((p, i) => [`ceiling_${p}`, { x: 3 + i, y: 1 }]),
  ]),
  detail: {
    background_0: { x: 0, y: 0 }, background_1: { x: 1, y: 0 }, background_2: { x: 2, y: 0 },
    background_3: { x: 3, y: 0 }, background_4: { x: 4, y: 0 }, background_5: { x: 5, y: 0 },
    moss_fern: { x: 0, y: 1 }, moss_tuft: { x: 1, y: 1 }, moss_star: { x: 2, y: 1 },
    arch_bracket: { x: 3, y: 1 }, brass_stud: { x: 4, y: 1 }, rubble: { x: 5, y: 1 },
    hanging_vine: { x: 0, y: 2 },
    scatter_0: { x: 1, y: 2 }, scatter_1: { x: 2, y: 2 },
    scatter_2: { x: 3, y: 2 }, scatter_3: { x: 4, y: 2 },
  },
};
writeText(OUT + 'tileset_r2_layout.json', JSON.stringify(layout, null, 2));
console.log(`built ${order.length} ground + 12 structure + 17 detail tiles`);
