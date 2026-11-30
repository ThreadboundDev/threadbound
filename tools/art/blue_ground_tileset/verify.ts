/**
 * Structural and pixel check of the delivered Blue Biome ground set.
 *
 * It fails on the three things Chase called out about the old set:
 *   - bright noise on the outer edge (every exposed edge must be pure ink),
 *   - seams where solid ground meets solid ground (a join must not be busier than the
 *     same material's own interior),
 *   - tiles whose body is only half a tile tall (every mask must carry stone down to
 *     its bottom edge).
 * It also proves the 47 images are genuinely 47 different images and that no tile is
 * a mirrored copy of itself (the corner-vs-corner butterfly).
 *
 *   bun run verify
 */
import { T, load } from './img';
import { OUT } from './paths';
import { BW } from './moss';
import { canonMask, PEER_BITS } from './tiles';

const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const layout = JSON.parse(await Bun.file(OUT + 'blue_ground_tileset_layout.json').text());
const tresText = await Bun.file(OUT + 'blue_ground_tileset_256.tres').text();
const atlas = await load(OUT + layout.atlas);
const COLS: number = layout.columns;
const ROWS: number = layout.rows;

/* ---------------- atlas and masks ---------------- */
ok(atlas.w === COLS * T && atlas.h === ROWS * T, `atlas is ${atlas.w}x${atlas.h}, expected ${COLS * T}x${ROWS * T}`);
ok(layout.tileSize === T, `layout tileSize is ${layout.tileSize}`);
ok(layout.copingBand === BW, `layout copingBand is ${layout.copingBand}, builder uses ${BW}`);

const masks: number[] = layout.ground.map((t: any) => t.mask);
ok(masks.length === 47, `ground has ${masks.length} tiles, expected 47`);
ok(new Set(masks).size === 47, 'ground masks are not unique');
for (const m of masks) ok(canonMask(m) === m, `mask ${m} is not canonical`);

const cell = new Map<number, any>(layout.ground.map((t: any) => [t.mask, t]));
const cells = new Set<string>();
for (const t of layout.ground) {
  ok(t.x >= 0 && t.x < COLS && t.y >= 0 && t.y < ROWS, `cell ${t.x},${t.y} is outside the atlas`);
  ok(!cells.has(`${t.x}:${t.y}`), `duplicate cell ${t.x}:${t.y}`);
  cells.add(`${t.x}:${t.y}`);
}

const at = (x: number, y: number) => {
  const i = (y * atlas.w + x) * 4;
  return [atlas.d[i], atlas.d[i + 1], atlas.d[i + 2], atlas.d[i + 3]] as const;
};
const tilePx = (t: any, x: number, y: number) => at(t.x * T + x, t.y * T + y);
const luma = (c: readonly number[]) => c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722;
const diff = (a: readonly number[], b: readonly number[]) =>
  (Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2])) / 3;

/* ---------------- full height, full bleed ---------------- */
// Nothing in this set is a cut-out: every pixel is terrain, and the silhouette is
// drawn inside the tile as ink instead of alpha. That is what "black outline then
// nothing" means at a tile boundary, and it keeps a painted cell from showing a
// transparent gap under its neighbour.
for (const t of layout.ground) {
  let transparent = 0;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (tilePx(t, x, y)[3] !== 255) transparent++;
  }
  ok(transparent === 0, `mask ${t.mask}: ${transparent} non-opaque pixels`);
}

// Body depth is measured on the stone silhouette itself, not on "not black": a
// near-black mortar gap is not a body. Slate is the only thing in the palette that is
// blue, bright enough to be a face and not a recess, and not green like the moss.
const isStone = (c: readonly number[]) => luma(c) > 30 && c[2] > c[1] + 10;

// How deep the top treatment goes is measured, not assumed. Mask 110 is the tile whose
// only exposed side is the top; mask 255 has every neighbour and so carries no coping,
// moss or ink outline at all. Every pixel where they differ is treatment, and the
// deepest one is where the stone body begins on a tile that owns its top edge. A tile
// with a neighbour above has no top treatment and is body from row 0.
const enclosed = cell.get(255);
const topOnly = cell.get(110);
ok(Boolean(enclosed && topOnly), 'layout is missing mask 110 or 255, so the top treatment depth cannot be measured');
let decorDepth = 0;
if (enclosed && topOnly) {
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (diff(tilePx(topOnly, x, y), tilePx(enclosed, x, y)) > 14) decorDepth = Math.max(decorDepth, y + 1);
  }
  ok(decorDepth < 120, `the top coping and moss reach ${decorDepth} px into the tile (that is half a tile)`);
}

// A tile exposed at the bottom owns a 30 px coping along that edge, so its stone body
// ends at the band; every other tile must be stone all the way to row 255. A single row
// can legitimately be mostly mortar, so the proof is the share of stone across the whole
// body and across the lowest 16 rows of it on every mask.
let minBody = 1, minFoot = 1, minBodyMask = 0, minFootMask = 0;
for (const t of layout.ground) {
  const start = t.mask & 1 ? 0 : decorDepth;
  const end = t.mask & 4 ? T - 1 : T - BW - 2;
  const footStart = Math.max(start, end - 15);
  let stone = 0, foot = 0;
  for (let y = start; y <= end; y++) {
    for (let x = 48; x < 208; x++) if (isStone(tilePx(t, x, y))) stone++;
    if (y >= footStart) for (let x = 48; x < 208; x++) if (isStone(tilePx(t, x, y))) foot++;
  }
  const f = stone / ((end - start + 1) * 160);
  const g = foot / ((end - footStart + 1) * 160);
  if (f < minBody) { minBody = f; minBodyMask = t.mask; }
  if (g < minFoot) { minFoot = g; minFootMask = t.mask; }
}
ok(minBody > 0.5, `mask ${minBodyMask}: only ${Math.round(minBody * 100)}% of its body is stone`);
ok(minFoot > 0.3, `mask ${minFootMask}: the lowest 16 body rows are only ${Math.round(minFoot * 100)}% stone`);

/* ---------------- the outer edge is ink and nothing else ---------------- */
for (const t of layout.ground) {
  const m = t.mask;
  const check = (label: string, get: (i: number) => readonly number[]) => {
    let bright = 0;
    for (let i = 0; i < T; i++) if (luma(get(i)) > 32) bright++;
    ok(bright === 0, `mask ${m}: ${bright} bright pixels on the exposed ${label} edge (edge noise)`);
  };
  if (!(m & 1)) for (let k = 0; k < 2; k++) check('top', (i) => tilePx(t, i, k));
  if (!(m & 4)) for (let k = 0; k < 2; k++) check('bottom', (i) => tilePx(t, i, T - 1 - k));
  if (!(m & 8)) for (let k = 0; k < 2; k++) check('left', (i) => tilePx(t, k, i));
  if (!(m & 2)) for (let k = 0; k < 2; k++) check('right', (i) => tilePx(t, T - 1 - k, i));
}

/* ---------------- joins ---------------- */
// A join is legal when two solid tiles meet. Both tiles sample the same periodic
// stone field and the same periodic coping/moss rhythm, so a legal join is a column
// (or row) of the material, not an edge: its pixels must step like the pixels of any
// other adjacent column of the same material.
//
// "Hard" means a step over 14 levels. Real stone silhouettes are hard — that is the
// point of the chamfer — so a hard pixel at a join is not a defect by itself. The
// test compares the *rate* of hard pixels and the mean difference at the join with the
// same measurements on the tiles' own interior columns, over the same rows. Two
// buckets are scored separately:
//   - the body: every legal join, below the measured top treatment;
//   - the band: horizontal joins only, and only where both tiles own their top edge
//     (no neighbour above). A vertical join has no band along the shared row, and a
//     pair with a neighbour above has no band at all, so scoring either one would
//     compare ordinary stone with dressed stone.
// The body is sampled across the middle of the shared edge: below the measured top
// treatment on a horizontal join, and 42 px in from both ends on a vertical one, where
// the concave corner pockets sit. The band is horizontal-only, and such a join is solid
// on both of its sides, so no pocket can reach its shared edge and the whole coping
// face is measured. Each orientation uses its own kind of interior step as the
// reference, and the band's reference is restricted to tiles that carry the band, so
// like is compared with like.
const solids = (m: number) => ({ n: !!(m & 1), e: !!(m & 2), s: !!(m & 4), w: !!(m & 8) });
const EDGE0 = 42, EDGE1 = T - 42;
const HARD = 14;
const banded = (m: number) => !(m & 1);   // no neighbour above: this tile owns the top coping

// Reference: adjacent columns and rows of the same material, over the same rows.
// `only` narrows the sample to the tiles that carry the treatment being scored.
const interior = (y0: number, y1: number, axis: 'x' | 'y', only?: (m: number) => boolean) => {
  let mean = 0, hard = 0, n = 0;
  for (const t of layout.ground) {
    if (only && !only(t.mask)) continue;
    for (let c = 40; c < T - 41; c += 6) {
      let s = 0, h = 0;
      for (let v = y0; v < y1; v++) {
        const d = axis === 'x'
          ? diff(tilePx(t, c, v), tilePx(t, c + 1, v))
          : diff(tilePx(t, c, v), tilePx(t, c, v + 1));
        s += d; if (d > HARD) h++;
      }
      mean += s / (y1 - y0); hard += h / (y1 - y0); n++;
    }
  }
  return { mean: mean / n, hard: hard / n };
};

type Range = [number, number];
type Bucket = {
  label: string;
  /** Rows of a horizontal join (a left of b), and of its reference. */
  rows: Range;
  /** Columns of a vertical join (a above b), and of its reference; absent = no such joins. */
  cols?: Range;
  /** Tiles whose interior is the right reference for this bucket; all tiles when unset. */
  refOnly?: (m: number) => boolean;
  nH: number; nV: number;
  mean: number; hard: number; max: number;
  ref: { mean: number; hard: number };
};
const body: Bucket = {
  label: 'body', rows: [decorDepth, EDGE1], cols: [EDGE0, EDGE1],
  nH: 0, nV: 0, mean: 0, hard: 0, max: 0, ref: { mean: 0, hard: 0 },
};
const band: Bucket = {
  // A horizontal join is solid on both of its sides, so no concave pocket can reach
  // its shared edge. The band therefore measures the whole coping face, from the first
  // row below the 2 px ink outline.
  label: 'band', rows: [2, decorDepth], refOnly: banded,
  nH: 0, nV: 0, mean: 0, hard: 0, max: 0, ref: { mean: 0, hard: 0 },
};

const measure = (s: Bucket, a: any, b: any, horizontal: boolean) => {
  const [lo, hi] = (horizontal ? s.rows : s.cols) as Range;
  let sum = 0, hard = 0;
  for (let k = lo; k < hi; k++) {
    const d = horizontal ? diff(tilePx(a, T - 1, k), tilePx(b, 0, k)) : diff(tilePx(a, k, T - 1), tilePx(b, k, 0));
    sum += d; if (d > HARD) hard++;
    if (d > s.max) s.max = d;
  }
  s.mean += sum / (hi - lo);
  s.hard += hard / (hi - lo);
  if (horizontal) s.nH++; else s.nV++;
};

let joins = 0;
for (const a of layout.ground) for (const b of layout.ground) {
  const A = solids(a.mask), B = solids(b.mask);
  const h = A.e && B.w && A.n === B.n && A.s === B.s;
  const v = A.s && B.n && A.e === B.e && A.w === B.w;
  if (h) {
    joins++;
    measure(body, a, b, true);
    if (banded(a.mask) && banded(b.mask)) measure(band, a, b, true);
  }
  if (v) {
    joins++;
    measure(body, a, b, false);
  }
}
ok(joins > 300, `only ${joins} legal joins were tested`);
for (const s of [body, band]) {
  const n = s.nH + s.nV;
  ok(n > 0, `no ${s.label} joins were tested`);
  s.mean /= n; s.hard /= n;
  // Each orientation is compared with its own kind of interior step, and the two
  // references are weighted by how many joins of each kind were scored.
  let refMean = 0, refHard = 0;
  if (s.nH) {
    const r = interior(s.rows[0], s.rows[1], 'x', s.refOnly);
    refMean += r.mean * s.nH; refHard += r.hard * s.nH;
  }
  if (s.nV && s.cols) {
    const r = interior(s.cols[0], s.cols[1], 'y', s.refOnly);
    refMean += r.mean * s.nV; refHard += r.hard * s.nV;
  }
  s.ref = { mean: refMean / n, hard: refHard / n };
  const meanRatio = s.mean / s.ref.mean, hardRatio = s.hard / Math.max(0.01, s.ref.hard);
  ok(meanRatio < 1.25, `${s.label} seam averages ${meanRatio.toFixed(2)}x the interior difference`);
  ok(hardRatio < 1.5, `${s.label} seam has ${hardRatio.toFixed(2)}x the interior rate of hard pixels`);
}

/* ---------------- 47 genuinely different, non-mirrored tiles ---------------- */
const imageHash = (t: any) => {
  let h = 2166136261;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const c = tilePx(t, x, y);
    for (let k = 0; k < 3; k++) h = Math.imul(h ^ c[k], 16777619);
  }
  return h >>> 0;
};
const hashes = new Map<number, number>(layout.ground.map((t: any) => [t.mask, imageHash(t)]));
ok(new Set(hashes.values()).size === 47, `only ${new Set(hashes.values()).size} distinct images for 47 masks`);

// The old set's concave corners were mirror copies of each other, which showed as a
// butterfly in the middle of the floor. Any tile that is close to its own flip is a
// regression even if it is distinct from the other 46.
const flipDiff = (t: any, axis: 'x' | 'y') => {
  let d = 0, n = 0;
  for (let y = 0; y < T; y += 2) for (let x = 0; x < T; x += 2) {
    const o = axis === 'x' ? tilePx(t, T - 1 - x, y) : tilePx(t, x, T - 1 - y);
    d += diff(tilePx(t, x, y), o); n++;
  }
  return d / n;
};
let minFlip = 999;
for (const t of layout.ground) {
  const f = Math.min(flipDiff(t, 'x'), flipDiff(t, 'y'));
  minFlip = Math.min(minFlip, f);
  ok(f > 1.5, `mask ${t.mask} is within ${f.toFixed(2)} of a mirrored copy of itself`);
}

/* ---------------- .tres structure ---------------- */
ok(tresText.includes('[gd_resource type="TileSet" format=3]'), 'missing TileSet header');
ok(tresText.includes(`tile_size = Vector2i(${T}, ${T})`), 'wrong tile_size');
ok(tresText.includes('terrain_set_0/mode = 0'), 'terrain mode is not Match Corners and Sides');
ok(tresText.includes('physics_layer_0/collision_layer = 1'), 'wrong collision layer');
const ext = [...tresText.matchAll(/\[ext_resource type="Texture2D" path="([^"]+)"/g)].map((m) => m[1]);
ok(ext.length === 1, `expected 1 atlas source, found ${ext.length}`);
for (const p of ext) {
  const rel = p.replace('res://Assets/BlueBiome/Art/Ground/Tileset/', '');
  ok(await Bun.file(OUT + rel).exists(), `missing texture ${p}`);
}
const sections = tresText.split('[sub_resource type="TileSetAtlasSource"');
ok(sections.length === 2, `expected 1 atlas source, found ${sections.length - 1}`);
const groundSec = sections[1] ?? '';
for (const t of layout.ground) {
  const base = `${t.x}:${t.y}/0`;
  ok(groundSec.includes(`${base} = 0`), `ground tile ${base} missing`);
  ok(groundSec.includes(`${base}/terrain_set = 0`), `ground tile ${base} has no terrain`);
  ok(groundSec.includes(`${base}/physics_layer_0/polygon_0/points = PackedVector2Array(-128, -128, 128, -128, 128, 128, -128, 128)`),
    `ground tile ${base} collision is not a full 256 box`);
  for (const [name, bit] of Object.entries(PEER_BITS)) {
    const has = groundSec.includes(`${base}/terrains_peering_bit/${name} = 0`);
    ok(has === Boolean(t.mask & bit), `mask ${t.mask}: peering bit ${name} is ${has ? 'set' : 'missing'}`);
  }
}
ok((tresText.match(/^\d+:\d+\/0 = 0$/gm) || []).length === 47, 'tres does not contain exactly 47 tiles');

/* ---------------- report ---------------- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
console.log(`PASS  47 ground masks, one ${COLS * T}x${ROWS * T} atlas, ${T} px square, fully opaque`);
console.log(`      edges: every exposed edge is pure ink; no bright pixel on the silhouette`);
console.log(`      height: every mask is at least ${Math.round(minBody * 100)}% stone across its body and ` +
  `${Math.round(minFoot * 100)}% in its lowest 16 body rows; top treatment ends at ${decorDepth} px`);
for (const s of [body, band]) {
  console.log(`      joins: ${joins} legal pairs; ${s.label} seam over ${s.nH + s.nV} joins, mean ` +
    `${s.mean.toFixed(2)} vs ${s.ref.mean.toFixed(2)} interior, hard pixels ${(s.hard * 100).toFixed(1)}% vs ` +
    `${(s.ref.hard * 100).toFixed(1)}%, worst pixel ${s.max.toFixed(1)}`);
}
console.log(`      distinct: 47/47 images; every mask is at least ${minFlip.toFixed(2)} away from a mirror copy of itself`);
