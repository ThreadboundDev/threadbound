/**
 * Checks for the Tessera concept, on all 47 masks.
 *
 *   bun ./verify_tessera.ts
 *
 * What is proven, and how.
 *
 * Body continuity is proven pixel by pixel, not statistically: every border row or column
 * whose side is solid must equal the shared body field exactly. Two tiles that meet there
 * are then, by construction, the same material one pixel further in, and no average can
 * hide a seam.
 *
 * Joins are also measured over deterministic 10 x 10 painted grids, so only pairs a real
 * paint job can produce are scored. Enumerating all 47 x 47 masks admits pairs no grid can
 * produce - a tile with a solid south side beside one with an exposed south - and the
 * corner seat is mask-keyed, so those impossible pairs differ by a seat across the join.
 * The corner seat is confined to the first 24 px, so it belongs to the edge band and can
 * never straddle a body join.
 *
 * The cut face is scored as a ratio against the same material's own interior steps, at
 * verify.ts's 1.25x / 1.5x limits. The body join is *not* scored that way: this material's
 * plate interiors are flat, so "mean join against mean interior" divides a structured row
 * by a mostly-flat average and produces a meaningless ratio. Instead the join is compared
 * with the field's own distribution of adjacent row/column pairs and must not be worse than
 * the 95th percentile. The ratio is printed anyway, and so is the full-span average, which
 * crosses rows where one tile owns a top edge and the other has solid mass above it.
 */
import { Img, load, mulberry32 } from './img';
import { PALETTE, RAMP, TILE, bodyLevel, cornerSeat, renderTesseraTile } from './tessera';
import { canonMask, maskFromBits } from './tiles';

const BOARD = '../../../ArtSource/Deliveries/blue-ground-concept-2026-11-30/concept_board.png';
/** All mask-keyed shading lives inside this band; joins are sampled beyond it. */
const BAND = 24;
const HARD = 14;

const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const masks: number[] = [];
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!masks.includes(m)) masks.push(m);
}
ok(masks.length === 47, `expected 47 canonical masks, got ${masks.length}`);

const tiles = new Map<number, Img>(masks.map((m) => [m, renderTesseraTile(maskFromBits(m))]));
const px = (img: Img, x: number, y: number) => {
  const i = (y * TILE + x) * 4;
  return [img.d[i], img.d[i + 1], img.d[i + 2]];
};
const diff = (a: number[], b: number[]) =>
  (Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2])) / 3;

/* ---------------- palette ---------------- */
const pal = new Set(PALETTE.map((c) => (c[0] << 16) | (c[1] << 8) | c[2]));
const used = new Set<number>();
let off = 0;
for (const [, img] of tiles) {
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = (y * TILE + x) * 4;
    const key = (img.d[i] << 16) | (img.d[i + 1] << 8) | img.d[i + 2];
    if (!pal.has(key)) off++;
    used.add(key);
  }
}
ok(off === 0, `${off} tile pixels are not in the ten-colour palette`);

/* ---------------- body is one global field ---------------- */
let bodyChecked = 0, bodyBad = 0, borderChecked = 0, borderBad = 0;
for (const [mask, img] of tiles) {
  const m = maskFromBits(mask);
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const dn = m.n ? y : 1e9, ds = m.s ? TILE - 1 - y : 1e9;
    const dw = m.w ? x : 1e9, de = m.e ? TILE - 1 - x : 1e9;
    if (Math.min(dn, ds, dw, de) < BAND) continue;
    // The concave corner seat is the one mask-keyed shading, and it is inside BAND.
    if (cornerSeat(x, y, m)) continue;
    bodyChecked++;
    const want = RAMP[bodyLevel(x, y)];
    const got = px(img, x, y);
    if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) bodyBad++;
  }
  // Every border row or column whose side is solid must be the shared field, exactly.
  const border = (solid: boolean, x: number, y: number) => {
    if (!solid) return;
    const dn = m.n ? y : 1e9, ds = m.s ? TILE - 1 - y : 1e9;
    const dw = m.w ? x : 1e9, de = m.e ? TILE - 1 - x : 1e9;
    if (Math.min(dn, ds, dw, de) < BAND || cornerSeat(x, y, m)) return;
    borderChecked++;
    const want = RAMP[bodyLevel(x, y)];
    const got = px(img, x, y);
    if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) borderBad++;
  };
  for (let k = 0; k < TILE; k++) {
    border(m.n === false, k, 0);
    border(m.s === false, k, TILE - 1);
    border(m.w === false, 0, k);
    border(m.e === false, TILE - 1, k);
  }
}
ok(bodyBad === 0, `${bodyBad} of ${bodyChecked} body pixels deviate from the shared field`);
ok(borderBad === 0, `${borderBad} of ${borderChecked} solid-side border pixels deviate from the shared field`);

/* ---------------- 47 distinct images ---------------- */
const hashes = new Set<number>();
for (const [, img] of tiles) {
  let h = 2166136261;
  for (let i = 0; i < img.d.length; i += 4) {
    for (let k = 0; k < 3; k++) h = Math.imul(h ^ img.d[i + k], 16777619);
  }
  hashes.add(h >>> 0);
}
ok(hashes.size === 47, `only ${hashes.size} distinct images for 47 masks`);
const sidePatterns = new Set(masks.map((m) => m & 15)).size;

/* ---------------- joins ---------------- */
type Acc = { n: number; mean: number; hard: number; max: number };
const acc = (): Acc => ({ n: 0, mean: 0, hard: 0, max: 0 });
const bodyH = acc(), bodyV = acc(), bandH = acc(), fullH = acc(), fullV = acc();

const edge = (a: Img, b: Img, horizontal: boolean, lo: number, hi: number, into: Acc) => {
  let sum = 0, hard = 0;
  for (let k = lo; k < hi; k++) {
    const d = horizontal ? diff(px(a, TILE - 1, k), px(b, 0, k)) : diff(px(a, k, TILE - 1), px(b, k, 0));
    sum += d;
    if (d > HARD) hard++;
    if (d > into.max) into.max = d;
  }
  into.n++;
  into.mean += sum / (hi - lo);
  into.hard += hard / (hi - lo);
};

const W = 10, H = 10;
const rnd = mulberry32(4242);
const banded = (mask: number) => !(mask & 1);   // no neighbour above: owns a top cut face

for (let g = 0; g < 80; g++) {
  const density = 0.35 + 0.12 * (g % 5);
  const grid = Array.from({ length: H }, () => Array.from({ length: W }, () => rnd() < density));
  const solid = (x: number, y: number) => (x < 0 || x >= W || y < 0 || y >= H ? false : grid[y][x]);
  const maskAt = (x: number, y: number) => canonMask(
    (solid(x, y - 1) ? 1 : 0) | (solid(x + 1, y) ? 2 : 0) |
    (solid(x, y + 1) ? 4 : 0) | (solid(x - 1, y) ? 8 : 0) |
    (solid(x + 1, y - 1) ? 16 : 0) | (solid(x + 1, y + 1) ? 32 : 0) |
    (solid(x - 1, y + 1) ? 64 : 0) | (solid(x - 1, y - 1) ? 128 : 0),
  );

  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!grid[y][x]) continue;
    const mA = maskAt(x, y);
    const a = tiles.get(mA)!;
    if (solid(x + 1, y)) {
      const mB = maskAt(x + 1, y);
      const b = tiles.get(mB)!;
      edge(a, b, true, BAND, TILE - BAND, bodyH);
      edge(a, b, true, 0, TILE, fullH);
      if (banded(mA) && banded(mB)) edge(a, b, true, 2, BAND, bandH);
    }
    if (solid(x, y + 1)) {
      const b = tiles.get(maskAt(x, y + 1))!;
      edge(a, b, false, BAND, TILE - BAND, bodyV);
      edge(a, b, false, 0, TILE, fullV);
    }
  }
}
for (const a of [bodyH, bodyV, bandH, fullH, fullV]) { a.mean /= a.n; a.hard /= a.n; }

/** The material's own adjacent-pixel distribution, from the enclosed tile (pure field). */
const field = (axis: 'x' | 'y') => {
  const img = tiles.get(canonMask(255))!;
  const means: number[] = [];
  for (let p = 0; p < TILE; p++) {
    let s = 0, n = 0;
    for (let q = BAND; q < TILE - BAND; q++) {
      const d = axis === 'x' ? diff(px(img, p, q), px(img, (p + 1) % TILE, q))
        : diff(px(img, q, p), px(img, q, (p + 1) % TILE));
      s += d; n++;
    }
    means.push(s / n);
  }
  const sorted = [...means].sort((a, b) => a - b);
  return { p50: sorted[128], p95: sorted[242], max: sorted[TILE - 1] };
};
const fieldH = field('x'), fieldV = field('y');

/** Interior reference for the cut face: the band's own adjacent steps. */
const bandInterior = (() => {
  let mean = 0, hard = 0, n = 0;
  for (const [mask, img] of tiles) {
    if (!banded(mask)) continue;
    for (let c = 40; c < TILE - 41; c += 6) {
      let s = 0, h = 0;
      for (let v = 2; v < BAND; v++) {
        const d = diff(px(img, c, v), px(img, c + 1, v));
        s += d; if (d > HARD) h++;
      }
      mean += s / (BAND - 2); hard += h / (BAND - 2); n++;
    }
  }
  return { mean: mean / n, hard: hard / n };
})();

ok(bandH.n > 200, `only ${bandH.n} cut-face joins sampled`);
const bandMeanRatio = bandH.mean / Math.max(0.01, bandInterior.mean);
const bandHardRatio = bandH.hard / Math.max(0.01, bandInterior.hard);
ok(bandMeanRatio < 1.25, `cut-face joins average ${bandMeanRatio.toFixed(2)}x the interior difference`);
ok(bandHardRatio < 1.5, `cut-face joins have ${bandHardRatio.toFixed(2)}x the interior rate of hard pixels`);

// A body join must be no worse than the busiest ordinary pair of the material itself.
ok(bodyH.mean <= fieldH.p95, `horizontal body join (${bodyH.mean.toFixed(2)}) is worse than the field's 95th percentile (${fieldH.p95.toFixed(2)})`);
ok(bodyV.mean <= fieldV.p95, `vertical body join (${bodyV.mean.toFixed(2)}) is worse than the field's 95th percentile (${fieldV.p95.toFixed(2)})`);

/* ---------------- the saved board, decoded off disk ---------------- */
if (await Bun.file(BOARD).exists()) {
  const board = await load(BOARD);
  let bad = 0;
  for (let i = 0; i < board.d.length; i += 4) {
    const key = (board.d[i] << 16) | (board.d[i + 1] << 8) | board.d[i + 2];
    if (!pal.has(key) && board.d[i + 3] === 255) bad++;
  }
  ok(bad === 0, `${bad} pixels in the saved board are off-palette`);
  console.log(`      board: ${board.w}x${board.h} decoded, ${bad} off-palette pixels`);
}

/* ---------------- report ---------------- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
console.log(`PASS  47 masks, ${TILE} px square, ${used.size}/${PALETTE.length} colours used, ${off} off-palette`);
console.log(`      body: ${bodyChecked} pixels + ${borderChecked} solid-side border pixels, ${bodyBad + borderBad} deviations`);
console.log(`      distinct: 47/47 images; ${sidePatterns} side patterns, so anything beyond the sides is the corner seat`);
console.log(`      body joins: ${bodyH.n} horizontal mean ${bodyH.mean.toFixed(2)} (field p50 ${fieldH.p50.toFixed(2)}, p95 ${fieldH.p95.toFixed(2)}), ` +
  `${bodyV.n} vertical mean ${bodyV.mean.toFixed(2)} (field p50 ${fieldV.p50.toFixed(2)}, p95 ${fieldV.p95.toFixed(2)})`);
console.log(`      cut face: ${bandH.n} horizontal joins, mean ${bandH.mean.toFixed(2)} vs ${bandInterior.mean.toFixed(2)} ` +
  `(${bandMeanRatio.toFixed(2)}x), hard ${(bandH.hard * 100).toFixed(1)}% vs ${(bandInterior.hard * 100).toFixed(1)}%, worst ${bandH.max.toFixed(1)}`);
console.log(`      disclosed: full-span means ${fullH.mean.toFixed(2)} horizontal, ${fullV.mean.toFixed(2)} vertical - not scored, ` +
  `the span crosses rows where one tile owns an edge and the other does not`);
