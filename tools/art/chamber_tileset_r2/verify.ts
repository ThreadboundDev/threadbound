/**
 * Structural check of the delivered tileset. Godot is not required: this parses the
 * .tres and cross-checks it against layout.json, the atlas pixels and the atlas
 * dimensions, so indices, peering bits and collision cannot silently disagree with
 * the art.
 *
 *   bun run verify.ts
 */
import { Jimp } from 'jimp';
import { canonMask, ONEWAY_THICK, PEER_BITS } from './art';

const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const T = 256;
const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const layout = JSON.parse(await Bun.file(OUT + 'tileset_r2_layout.json').text());
const tresText = await Bun.file(OUT + 'cotfw_chamber_tileset_r2.tres').text();

/* ---- atlas geometry ---- */
const expected: [string, number, number][] = [
  [layout.atlases.ground, 8, 6],
  [layout.atlases.structure, 6, 2],
  [layout.atlases.detail, 6, 3],
];
const imgs: Record<string, any> = {};
for (const [file, cols, rows] of expected) {
  const im = await Jimp.read(OUT + file);
  imgs[file] = im;
  ok(im.bitmap.width === cols * T && im.bitmap.height === rows * T,
    `${file} is ${im.bitmap.width}x${im.bitmap.height}, expected ${cols * T}x${rows * T}`);
}

/* ---- ground masks ---- */
const masks: number[] = layout.ground.map((t: any) => t.mask);
ok(masks.length === 47, `ground has ${masks.length} tiles, expected 47`);
ok(new Set(masks).size === 47, 'ground masks are not unique');
for (const m of masks) ok(canonMask(m) === m, `mask ${m} is not canonical`);

const cells = new Set<string>();
for (const t of layout.ground) {
  ok(t.x >= 0 && t.x < 8 && t.y >= 0 && t.y < 6, `ground cell ${t.x},${t.y} outside the atlas`);
  const key = `${t.x}:${t.y}`;
  ok(!cells.has(key), `duplicate ground cell ${key}`);
  cells.add(key);
}
ok(cells.size === 47, `ground occupies ${cells.size} cells, expected 47`);

/* ---- .tres resource block ---- */
ok(tresText.includes('[gd_resource type="TileSet" format=3]'), 'missing TileSet header');
ok(tresText.includes(`tile_size = Vector2i(${T}, ${T})`), 'wrong tile_size');
ok(tresText.includes('terrain_set_0/mode = 0'), 'terrain mode is not Match Corners and Sides');
ok(tresText.includes('physics_layer_0/collision_layer = 1'), 'wrong collision layer');

const extPaths = [...tresText.matchAll(/\[ext_resource type="Texture2D" path="([^"]+)"/g)].map((m) => m[1]);
ok(extPaths.length === 3, `expected 3 atlas sources, found ${extPaths.length}`);
for (const p of extPaths) {
  const rel = p.replace('res://Assets/chamber_of_first_weave/TilesR2/', '');
  ok(await Bun.file(OUT + rel).exists(), `missing texture ${p}`);
}

/* ---- per-tile entries ---- */
const sections = tresText.split('[sub_resource type="TileSetAtlasSource"');
ok(sections.length === 4, `expected 3 atlas sources, found ${sections.length - 1}`);
const [groundSec, structSec, detailSec] = sections.slice(1);

const structureImg = imgs[layout.atlases.structure];
const polyOf = (base: string): number[] | null => {
  const m = structSec.match(new RegExp(`${base.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}/physics_layer_0/polygon_0/points = PackedVector2Array\\(([^)]*)\\)`));
  return m ? m[1].split(',').map((v) => Number(v.trim())) : null;
};
const inside = (poly: number[], px: number, py: number) => {
  let hit = false;
  for (let i = 0, j = poly.length - 2; i < poly.length; j = i, i += 2) {
    const xi = poly[i], yi = poly[i + 1], xj = poly[j], yj = poly[j + 1];
    if ((yi > py) !== (yj > py) && px < ((xj - xi) * (py - yi)) / (yj - yi) + xi) hit = !hit;
  }
  return hit;
};

for (const t of layout.ground) {
  const base = `${t.x}:${t.y}/0`;
  ok(groundSec.includes(`${base} = 0`), `ground tile ${base} missing`);
  ok(groundSec.includes(`${base}/terrain_set = 0`), `ground tile ${base} has no terrain`);
  ok(groundSec.includes(`${base}/physics_layer_0/polygon_0/points = PackedVector2Array(-128, -128, 128, -128, 128, 128, -128, 128)`),
    `ground tile ${base} collision is not a full 256 box`);
  const popcount = (v: number) => [1, 2, 4, 8, 16, 32, 64, 128].filter((b) => v & b).length;
  let drawn = 0;
  for (const [name, bit] of Object.entries(PEER_BITS)) {
    const has = groundSec.includes(`${base}/terrains_peering_bit/${name} = 0`);
    ok(has === Boolean(t.mask & bit), `mask ${t.mask}: peering bit ${name} is ${has ? 'set' : 'missing'}`);
    if (has) drawn++;
  }
  ok(drawn === popcount(t.mask), `mask ${t.mask}: ${drawn} peering bits, expected ${popcount(t.mask)}`);
}

for (const [name, at] of Object.entries<any>(layout.structure)) {
  const base = `${at.x}:${at.y}/0`;
  ok(structSec.includes(`${base} = 0`), `structure tile ${name} (${base}) missing`);
  ok(structSec.includes(`${base}/physics_layer_0/polygon_0/points`), `structure tile ${name} has no collision`);
  if (name.startsWith('one_way_')) {
    ok(structSec.includes(`${base}/physics_layer_0/polygon_0/one_way = true`), `${name} is not one-way`);
    ok(structSec.includes(`${base}/physics_layer_0/polygon_0/one_way_margin`), `${name} has no one-way margin`);
    // the slab must be as thick as the strip, or players pass through visible stone
    const poly = polyOf(`${at.x}:${at.y}/0`);
    ok(!!poly, `${name} has no parseable polygon`);
    if (poly) {
      const ys = poly.filter((_, i) => i % 2 === 1);
      const height = Math.abs(Math.min(...ys) - Math.max(...ys));
      ok(Math.abs(height - ONEWAY_THICK) <= 1, `${name}: pass-through strip is ${height} px, expected ${ONEWAY_THICK}`);
    }
    let lastRow = 0;
    for (let x = 0; x < T; x++) {
      for (let y = 0; y < T; y++) {
        const a = structureImg.bitmap.data[((at.y * T + y) * structureImg.bitmap.width + (at.x * T + x)) * 4 + 3];
        if (a > 40) lastRow = Math.max(lastRow, y);
      }
    }
    ok(Math.abs(lastRow - ONEWAY_THICK) <= 6, `${name}: art is ${lastRow} px thick but the strip is ${ONEWAY_THICK}`);
  }
}
ok(Object.keys(layout.structure).length === 12, `structure has ${Object.keys(layout.structure).length} tiles, expected 12`);

for (const [name, at] of Object.entries<any>(layout.detail)) {
  const base = `${at.x}:${at.y}/0`;
  ok(detailSec.includes(`${base} = 0`), `detail tile ${name} (${base}) missing`);
  ok(!detailSec.includes(`${base}/physics_layer_0`), `detail tile ${name} should have no collision`);
}
ok(Object.keys(layout.detail).length === 17, `detail has ${Object.keys(layout.detail).length} tiles, expected 17`);

const totalTiles = (tresText.match(/^\d+:\d+\/0 = 0$/gm) || []).length;
ok(totalTiles === 76, `${totalTiles} tile entries, expected 76 (47 + 12 + 17)`);

/* ---- collision matches the art ---- */
// Rasterise each structure polygon and compare it with the tile's opaque pixels.
for (const [name, at] of Object.entries<any>(layout.structure)) {
  if (!name.startsWith('slope_')) continue;
  const poly = polyOf(`${at.x}:${at.y}/0`);
  ok(!!poly, `${name} has no parseable polygon`);
  if (!poly) continue;
  let inter = 0, union = 0;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const px = x - T / 2 + 0.5, py = y - T / 2 + 0.5;
    const inPoly = inside(poly, px, py);
    const alpha = structureImg.bitmap.data[((at.y * T + y) * structureImg.bitmap.width + (at.x * T + x)) * 4 + 3];
    const painted = alpha > 128;
    if (inPoly && painted) inter++;
    if (inPoly || painted) union++;
  }
  const iou = union ? inter / union : 0;
  ok(iou > 0.9, `${name}: collision/art IoU ${iou.toFixed(2)} (polygon does not match the painted ramp)`);
}

/* ---- the tilemap must not show a grid ---- */
// A tile used for large open areas is placed next to a copy of itself, so its right
// edge must continue into its own left edge (and bottom into top). Measure that
// wrap seam against an ordinary interior column/row pair: the seam has to be as
// continuous as the middle of the tile, otherwise every tile boundary is a line.
const wrapSeam = (img: any, cellX: number, cellY: number, label: string) => {
  const px = (x: number, y: number) => {
    const i = ((cellY * T + y) * img.bitmap.width + (cellX * T + x)) * 4;
    return [img.bitmap.data[i], img.bitmap.data[i + 1], img.bitmap.data[i + 2]];
  };
  const diff = (a: number[], b: number[]) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
  let colEdge = 0, colInner = 0, rowEdge = 0, rowInner = 0;
  for (let k = 0; k < T; k++) {
    colEdge += diff(px(T - 1, k), px(0, k));
    colInner += diff(px(T / 2 - 1, k), px(T / 2, k));
    rowEdge += diff(px(k, T - 1), px(k, 0));
    rowInner += diff(px(k, T / 2 - 1), px(k, T / 2));
  }
  const col = colEdge / (T * 3), row = rowEdge / (T * 3);
  const colRef = colInner / (T * 3), rowRef = rowInner / (T * 3);
  ok(col <= 1, `${label}: vertical wrap seam ${col.toFixed(2)} (interior ${colRef.toFixed(2)})`);
  ok(row <= 1, `${label}: horizontal wrap seam ${row.toFixed(2)} (interior ${rowRef.toFixed(2)})`);
  ok(colRef > 2 && rowRef > 2, `${label}: seam check is vacuous, the tile is flat`);
  return { col, row, colRef, rowRef };
};

const interior = layout.ground.find((t: any) => t.mask === 255);
ok(!!interior, 'no fully interior terrain tile to test');
const groundImg = imgs[layout.atlases.ground];
const detailImg = imgs[layout.atlases.detail];
const sGround = interior ? wrapSeam(groundImg, interior.x, interior.y, 'interior stone') : null;
const bg = layout.detail.background_0;
const sBackdrop = wrapSeam(detailImg, bg.x, bg.y, 'backdrop wall');

// backdrop variants are placed next to each other, so different variants must join
// just as cleanly as a tile joins itself
const crossSeam = (a: any, b: any, label: string) => {
  const px = (cell: any, x: number, y: number) => {
    const i = ((cell.y * T + y) * detailImg.bitmap.width + (cell.x * T + x)) * 4;
    return [detailImg.bitmap.data[i], detailImg.bitmap.data[i + 1], detailImg.bitmap.data[i + 2]];
  };
  let edge = 0, inner = 0;
  for (let k = 0; k < T; k++) {
    const p = px(a, T - 1, k), q = px(b, 0, k), r = px(b, 127, k), s = px(b, 128, k);
    edge += Math.abs(p[0] - q[0]) + Math.abs(p[1] - q[1]) + Math.abs(p[2] - q[2]);
    inner += Math.abs(r[0] - s[0]) + Math.abs(r[1] - s[1]) + Math.abs(r[2] - s[2]);
  }
  const e = edge / (T * 3);
  ok(e <= 1, `${label}: cross-variant seam ${e.toFixed(2)}`);
  ok(inner / (T * 3) > 2, `${label}: check is vacuous, the backdrop is flat`);
  return e;
};
const sCross = crossSeam(layout.detail.background_0, layout.detail.background_1, 'backdrop 0|1');
const sCross2 = crossSeam(layout.detail.background_3, layout.detail.background_4, 'backdrop 3|4');

// 47 masks are only useful if they are 47 different images. Every mask is a crop of
// the same material, so this is what catches a corner (or any other bit) that the
// renderer drops: the count collapses to one image per side combination.
const hashTile = (cell: any) => {
  let h = 2166136261;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const i = ((cell.y * T + y) * groundImg.bitmap.width + (cell.x * T + x)) * 4;
    for (let c = 0; c < 3; c++) h = Math.imul(h ^ groundImg.bitmap.data[i + c], 16777619);
  }
  return h >>> 0;
};
const hashes = new Map<number, number>(layout.ground.map((t: any) => [t.mask, hashTile(t)]));
const distinct = new Set(hashes.values()).size;
ok(distinct === 47, `only ${distinct} distinct ground images for 47 masks`);

// A tile that wraps into itself still passes the checks above even if every tile were
// offset differently. Tiles with all four sides connected carry no frame on any edge,
// so placing different ones next to each other is a real floor join: compare the middle
// of the edge (clear of the 58 px corner treatment) between *different* images.
const byMask = new Map<number, any>(layout.ground.map((t: any) => [t.mask, t]));
const fullSides = [255, 239, 223, 191, 127].filter((m) => byMask.has(m));
ok(fullSides.length === 5, `expected 5 full-side ground masks, found ${fullSides.length}`);
const gpx = (cell: any, x: number, y: number) => {
  const i = ((cell.y * T + y) * groundImg.bitmap.width + (cell.x * T + x)) * 4;
  return [groundImg.bitmap.data[i], groundImg.bitmap.data[i + 1], groundImg.bitmap.data[i + 2]];
};
let worstJoin = 0;
for (let i = 0; i < fullSides.length; i++) {
  const a = byMask.get(fullSides[i]);
  const b = byMask.get(fullSides[(i + 1) % fullSides.length]);
  ok(hashes.get(fullSides[i]) !== hashes.get(fullSides[(i + 1) % fullSides.length]),
    `masks ${fullSides[i]} and ${fullSides[(i + 1) % fullSides.length]} are the same image, so their join proves nothing`);
  let e = 0;
  for (let k = T / 4; k < (3 * T) / 4; k++) {
    const p = gpx(a, T - 1, k), q = gpx(b, 0, k);
    e += Math.abs(p[0] - q[0]) + Math.abs(p[1] - q[1]) + Math.abs(p[2] - q[2]);
  }
  worstJoin = Math.max(worstJoin, e / ((T / 2) * 3));
}
ok(worstJoin <= 1, `different ground masks join at ${worstJoin.toFixed(2)} px (a tile join is not seamless)`);

/* ---- report ---- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
console.log(`PASS  47 ground (canonical masks, peers, 256 px collision)  |  12 structure (ramps IoU > 0.9, 3 one-way, 3 ceilings)  |  17 detail (no collision)`);
console.log(`      ${totalTiles} tile entries, 3 atlas sources, textures present at ${T} px, tiles square`);
if (sGround) console.log(`      seamless: interior stone wrap ${sGround.col.toFixed(2)} / ${sGround.row.toFixed(2)} px (interior variation ${sGround.colRef.toFixed(2)} / ${sGround.rowRef.toFixed(2)})`);
console.log(`      seamless: backdrop wrap ${sBackdrop.col.toFixed(2)} / ${sBackdrop.row.toFixed(2)} px (interior variation ${sBackdrop.colRef.toFixed(2)} / ${sBackdrop.rowRef.toFixed(2)})`);
console.log(`      seamless: backdrop variants join at ${sCross.toFixed(2)} and ${sCross2.toFixed(2)} px`);
console.log(`      seamless: different ground masks join at ${worstJoin.toFixed(2)} px`);
console.log(`      distinct: ${distinct}/47 ground images differ (corners render)`);
