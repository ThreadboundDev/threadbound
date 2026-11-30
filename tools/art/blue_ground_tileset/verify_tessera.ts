/**
 * Checks for the Tessera concept, on all 47 masks rather than just the six on the board.
 *
 *   - every pixel is one of the eleven palette colours, including the saved board when it
 *     is decoded back off disk;
 *   - every pixel beyond the cut face equals the shared body field, and so does every
 *     border row or column whose side is solid: no mask adds shading of its own;
 *   - the 47 images are 47 different images;
 *   - joins are measured the same way the shipped verifier measures them: a legal join's
 *     mean difference and hard-pixel rate against the same material's own interior
 *     steps, over the same rows, with the same 1.25x / 1.5x limits.
 *
 *   bun ./verify_tessera.ts
 */
import { Img, load } from './img';
import { PALETTE, RAMP, SHADE_W, TILE, bodyLevel, cornerSeat, renderTesseraTile } from './tessera';
import { canonMask, maskFromBits } from './tiles';

const BOARD = '../../../ArtSource/Deliveries/blue-ground-concept-2026-11-30/concept_board.png';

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
const luma = (c: number[]) => c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722;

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
ok(off === 0, `${off} tile pixels are not in the eleven-colour palette`);

/* ---------------- no per-mask shading ---------------- */
let bodyChecked = 0, bodyBad = 0, borderChecked = 0, borderBad = 0;
for (const [mask, img] of tiles) {
  const m = maskFromBits(mask);
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const dn = m.n ? y : 1e9, ds = m.s ? TILE - 1 - y : 1e9;
    const dw = m.w ? x : 1e9, de = m.e ? TILE - 1 - x : 1e9;
    if (Math.min(dn, ds, dw, de) >= SHADE_W) {
      // The concave corner seat is the one mask-keyed shading in the material, so it is
      // excluded by name rather than by weakening the check.
      if (cornerSeat(x, y, m)) continue;
      bodyChecked++;
      const want = RAMP[bodyLevel(x, y)];
      const got = px(img, x, y);
      if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) bodyBad++;
    }
  }
  // A border whose side is solid sits at the middle of the shared field, so it must be
  // exactly what the neighbouring tile's field says.
  const border = (side: 'n' | 'e' | 's' | 'w', solid: boolean) => {
    if (!solid) return;
    for (let k = 0; k < TILE; k++) {
      const x = side === 'w' ? 0 : side === 'e' ? TILE - 1 : k;
      const y = side === 'n' ? 0 : side === 's' ? TILE - 1 : k;
      const dn = m.n ? y : 1e9, ds = m.s ? TILE - 1 - y : 1e9;
      const dw = m.w ? x : 1e9, de = m.e ? TILE - 1 - x : 1e9;
      // corners of two exposed sides belong to the cut face; the body check covers them
      if (Math.min(dn, ds, dw, de) < SHADE_W || cornerSeat(x, y, m)) continue;
      borderChecked++;
      const want = RAMP[bodyLevel(x, y)];
      const got = px(img, x, y);
      if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) borderBad++;
    }
  };
  border('n', m.n === false);
  border('e', m.e === false);
  border('s', m.s === false);
  border('w', m.w === false);
}
ok(bodyBad === 0, `${bodyBad} of ${bodyChecked} body pixels deviate from the shared field`);
ok(bodyBad === 0 && borderBad === 0, `${borderBad} of ${borderChecked} solid-side border pixels deviate from the shared field`);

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

/* ---------------- joins, measured like the shipped verifier ---------------- */
const HARD = 14;
/** The concave corner seat reaches 52 px along each side, so body joins are sampled
 *  beyond it: two tiles with different corner states are meant to differ there. */
const CLEAR = 54;
const EDGE0 = CLEAR, EDGE1 = TILE - CLEAR;
const solids = (m: number) => ({ n: !!(m & 1), e: !!(m & 2), s: !!(m & 4), w: !!(m & 8) });
const banded = (m: number) => !(m & 1);          // no neighbour above: owns a top cut face

const interior = (lo: number, hi: number, axis: 'x' | 'y', only?: (m: number) => boolean) => {
  let mean = 0, hard = 0, n = 0;
  for (const [mask, img] of tiles) {
    if (only && !only(mask)) continue;
    for (let c = 40; c < TILE - 41; c += 6) {
      let s = 0, h = 0;
      for (let v = lo; v < hi; v++) {
        const d = axis === 'x' ? diff(px(img, c, v), px(img, c + 1, v))
          : diff(px(img, c, v), px(img, c, v + 1));
        s += d; if (d > HARD) h++;
      }
      mean += s / (hi - lo); hard += h / (hi - lo); n++;
    }
  }
  return { mean: mean / n, hard: hard / n };
};

type Bucket = {
  label: string; rows: [number, number]; cols?: [number, number];
  refOnly?: (m: number) => boolean;
  nH: number; nV: number; mean: number; hard: number; max: number;
  ref: { mean: number; hard: number };
};
const body: Bucket = { label: 'body', rows: [Math.max(SHADE_W, CLEAR), EDGE1], cols: [EDGE0, EDGE1], nH: 0, nV: 0, mean: 0, hard: 0, max: 0, ref: { mean: 0, hard: 0 } };
const band: Bucket = { label: 'cut face', rows: [2, SHADE_W], refOnly: banded, nH: 0, nV: 0, mean: 0, hard: 0, max: 0, ref: { mean: 0, hard: 0 } };

const measure = (s: Bucket, a: Img, b: Img, horizontal: boolean) => {
  const [lo, hi] = (horizontal ? s.rows : s.cols) as [number, number];
  let sum = 0, hard = 0;
  for (let k = lo; k < hi; k++) {
    const d = horizontal ? diff(px(a, TILE - 1, k), px(b, 0, k)) : diff(px(a, k, TILE - 1), px(b, k, 0));
    sum += d; if (d > HARD) hard++;
    if (d > s.max) s.max = d;
  }
  s.mean += sum / (hi - lo);
  s.hard += hard / (hi - lo);
  if (horizontal) s.nH++; else s.nV++;
};

let joins = 0;
for (const a of masks) for (const b of masks) {
  const A = solids(a), B = solids(b);
  if (A.e && B.w && A.n === B.n && A.s === B.s) {
    joins++; measure(body, tiles.get(a)!, tiles.get(b)!, true);
    if (banded(a) && banded(b)) measure(band, tiles.get(a)!, tiles.get(b)!, true);
  }
  if (A.s && B.n && A.e === B.e && A.w === B.w) {
    joins++; measure(body, tiles.get(a)!, tiles.get(b)!, false);
  }
}
ok(joins > 300, `only ${joins} legal joins were tested`);

for (const s of [body, band]) {
  const n = s.nH + s.nV;
  ok(n > 0, `no ${s.label} joins were tested`);
  s.mean /= n; s.hard /= n;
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
  const meanRatio = s.mean / Math.max(0.01, s.ref.mean);
  const hardRatio = s.hard / Math.max(0.01, s.ref.hard);
  ok(meanRatio < 1.25, `${s.label} seam averages ${meanRatio.toFixed(2)}x the interior difference`);
  ok(hardRatio < 1.5, `${s.label} seam has ${hardRatio.toFixed(2)}x the interior rate of hard pixels`);
}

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
console.log(`PASS  47 masks, ${TILE} px square, ${used.size}/${PALETTE.length} palette colours used, ${off} off-palette`);
console.log(`      body: ${bodyChecked} pixels and ${borderChecked} solid-side border pixels checked, ${bodyBad + borderBad} deviations from the shared field`);
console.log(`      distinct: 47/47 images`);
console.log(`      joins: ${joins} legal pairs; body over ${body.nH + body.nV} joins, mean ${body.mean.toFixed(2)} vs ` +
  `${body.ref.mean.toFixed(2)} interior (${(body.mean / body.ref.mean).toFixed(2)}x), hard ${(body.hard * 100).toFixed(1)}% vs ` +
  `${(body.ref.hard * 100).toFixed(1)}% (${(body.hard / Math.max(0.01, body.ref.hard)).toFixed(2)}x), worst ${body.max.toFixed(1)}`);
console.log(`      joins: cut face over ${band.nH} joins, mean ${band.mean.toFixed(2)} vs ${band.ref.mean.toFixed(2)} interior ` +
  `(${(band.mean / band.ref.mean).toFixed(2)}x), hard ${(band.hard * 100).toFixed(1)}% vs ${(band.ref.hard * 100).toFixed(1)}% ` +
  `(${(band.hard / Math.max(0.01, band.ref.hard)).toFixed(2)}x), worst ${band.max.toFixed(1)}`);
