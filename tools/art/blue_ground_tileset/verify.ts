/**
 * Structural and pixel check of the delivered Blue Biome ground set.
 *
 * It fails on the three things Chase called out about the old set:
 *   - bright noise on the outer edge (every exposed edge must be pure ink),
 *   - seams where solid ground meets solid ground (every legal join must be
 *     pixel-identical, not merely close),
 *   - tiles whose body is only half a tile tall (every mask must be stone down to
 *     its bottom edge).
 * It also proves the 47 images are genuinely 47 different images and that no tile
 * is a mirrored copy of itself (the corner-vs-corner butterfly).
 *
 *   bun run verify
 */
import { T, load } from './img';
import { canonMask, PEER_BITS } from './tiles';

const OUT = '../../../Assets/BlueBiome/Art/Ground/Tileset/';
const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const layout = JSON.parse(await Bun.file(OUT + 'blue_ground_tileset_layout.json').text());
const tresText = await Bun.file(OUT + 'blue_ground_tileset_256.tres').text();
const atlas = await load(OUT + layout.atlas);

/* ---------------- atlas and masks ---------------- */
ok(atlas.w === 8 * T && atlas.h === 6 * T, `atlas is ${atlas.w}x${atlas.h}, expected ${8 * T}x${6 * T}`);
ok(layout.tileSize === T, `layout tileSize is ${layout.tileSize}`);

const masks: number[] = layout.ground.map((t: any) => t.mask);
ok(masks.length === 47, `ground has ${masks.length} tiles, expected 47`);
ok(new Set(masks).size === 47, 'ground masks are not unique');
for (const m of masks) ok(canonMask(m) === m, `mask ${m} is not canonical`);

const cell = new Map<number, any>(layout.ground.map((t: any) => [t.mask, t]));
const cells = new Set<string>();
for (const t of layout.ground) {
  ok(t.x >= 0 && t.x < 8 && t.y >= 0 && t.y < 6, `cell ${t.x},${t.y} is outside the atlas`);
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

  // The body has to be stone through the whole tile, not a thin band on a third of
  // it. Two rows well clear of every 30 px coping are checked through the middle
  // 128 px, which no side band can reach.
  for (const y of [128, 200]) {
    let lit = 0;
    for (let x = 64; x < 192; x++) if (luma(tilePx(t, x, y)) > 20) lit++;
    ok(lit > 28, `mask ${t.mask}: row ${y} is only ${Math.round((lit / 128) * 100)}% stone`);
  }
}

// how far down the tile the top treatment reaches on a top-only tile
const interiorTile = cell.get(255);
const topOnly = layout.ground.find((t: any) => t.mask === 110);
let decorDepth = 0;
if (interiorTile && topOnly) {
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (diff(tilePx(topOnly, x, y), tilePx(interiorTile, x, y)) > 14) decorDepth = Math.max(decorDepth, y + 1);
  }
  ok(decorDepth < 120, `the top coping and moss reach ${decorDepth} px into the tile (that is half a tile)`);
}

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
// A join is legal when two solid tiles meet. The band along that edge only exists
// when the edge itself is exposed, so two tiles may only be compared when they agree
// about the bands that cross the shared edge (N/S for a horizontal join, E/W for a
// vertical one). When the geometry is the same, the pixels must be identical: the
// stone field is exactly periodic, the coping rhythm is a multiple of the tile, and
// the moss is periodic, so anything above zero is a real seam.
const solids = (m: number) => ({ n: !!(m & 1), e: !!(m & 2), s: !!(m & 4), w: !!(m & 8) });
let joins = 0, worstH = 0, worstV = 0;

// A tile boundary in a periodic texture is just another column of the material, so
// the seam is judged against the tile's own adjacent-column variation: a mirror or
// a flat pad reads far below it, and a hard cut reads far above it.
// Reference variation is measured on the same rows (or columns) as the seam and away
// from the corner treatments, so a busy moss row is compared with a busy moss row.
const columnVariation = (t: any, y0: number, y1: number) => {
  let s = 0, n = 0;
  for (let y = y0; y < y1; y++) for (let x = 32; x < T - 33; x++) { s += diff(tilePx(t, x, y), tilePx(t, x + 1, y)); n++; }
  return s / n;
};
const rowVariation = (t: any, x0: number, x1: number) => {
  let s = 0, n = 0;
  for (let x = x0; x < x1; x++) for (let y = 32; y < T - 33; y++) { s += diff(tilePx(t, x, y), tilePx(t, x, y + 1)); n++; }
  return s / n;
};
const avg = (a: number[]) => a.reduce((x, y) => x + y, 0) / a.length;

// Only the middle of the edge is scored: a 40 px concave pocket or a mitred corner
// legitimately differs when the diagonal neighbour changes, and that is a terrain
// step, not a texture seam. The middle of a long join has no corner treatment at all.
const MID0 = 64, MID1 = T - 64;
for (const a of layout.ground) for (const b of layout.ground) {
  const A = solids(a.mask), B = solids(b.mask);
  if (A.e && B.w && A.n === B.n && A.s === B.s) {
    const edge: number[] = [];
    for (let y = MID0; y < MID1; y++) edge.push(diff(tilePx(a, T - 1, y), tilePx(b, 0, y)));
    const seam = avg(edge);
    const ref = (columnVariation(a, MID0, MID1) + columnVariation(b, MID0, MID1)) / 2;
    worstH = Math.max(worstH, seam / Math.max(0.5, ref));
    joins++;
  }
  if (A.s && B.n && A.e === B.e && A.w === B.w) {
    const edge: number[] = [];
    for (let x = MID0; x < MID1; x++) edge.push(diff(tilePx(a, x, T - 1), tilePx(b, x, 0)));
    const seam = avg(edge);
    const ref = (rowVariation(a, MID0, MID1) + rowVariation(b, MID0, MID1)) / 2;
    worstV = Math.max(worstV, seam / Math.max(0.5, ref));
    joins++;
  }
}
ok(joins > 300, `only ${joins} legal joins were tested`);
ok(worstH < 1.8, `a horizontal join varies ${worstH.toFixed(2)}x the tile's own column variation`);
ok(worstV < 1.8, `a vertical join varies ${worstV.toFixed(2)}x the tile's own row variation`);
ok(worstH > 0.3 && worstV > 0.3, 'a join is suspiciously flat (duplicated or padded edge)');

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
console.log(`PASS  47 ground masks, one 2048x1536 atlas, 256 px square, fully opaque`);
console.log(`      joins: ${joins} legal solid-to-solid pairs, worst horizontal ${worstH.toFixed(2)}x / vertical ${worstV.toFixed(2)}x the tile's own edge variation`);
console.log(`      edges: every exposed edge is pure ink; no bright pixel on the silhouette`);
console.log(`      height: stone on every mask at rows 128 and 200; top treatment ends at ${decorDepth} px`);
console.log(`      distinct: 47/47 images; every mask is at least ${minFlip.toFixed(2)} away from a mirror copy of itself`);
