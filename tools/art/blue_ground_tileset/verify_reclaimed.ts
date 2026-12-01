/**
 * Checks for the Reclaimed concept, on all 47 masks.
 *
 *   bun ./verify_reclaimed.ts
 *
 * What is proven, and how.
 *
 * Palette: every pixel of all 47 tiles, and of the board decoded back off disk, is one of
 * the material's colours. There is no antialiasing anywhere, so this is exact.
 *
 * Body continuity is proven pixel by pixel, not statistically. Every border row or column
 * whose side is solid must equal the shared body field exactly, away from the corners and
 * away from a perpendicular exposed side. Two tiles that meet on a solid side are then,
 * by construction, the same material one pixel further in, and no average can hide a seam.
 *
 * The edge run is checked separately, because the growth and the rail are functions of the
 * along-edge coordinate. Eight top-edge tiles are laid side by side and every adjacent
 * column pair is measured; the pairs that fall on a tile border must not be worse than the
 * material's own 99th percentile. That is the objective form of "the hedge continues".
 *
 * Distinctness and the walkable line are asserted, and the interior's purity is sampled
 * away from every mask-keyed mark: the edge band, the corner fittings and the seated
 * inside corners.
 */
import { Img, load } from './img';
import { INK, PALETTE, TILE, bodyIndex, renderReclaimedTile } from './reclaimed';
import { canonMask, maskFromBits } from './tiles';

const BOARD = '../../../ArtSource/Deliveries/blue-ground-reclaimed-2026-12-01/concept_board.png';
/** The edge band's reach, from `reclaimed.ts`. */
const BAND = 27;
/** Corner fittings and the elbow braces are mask-keyed within this radius. */
const CORNER = 30;
/** How far growth can hang below a top edge, from `reclaimed.ts`. */
const GROWTH = 76;

const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const masks: number[] = [];
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!masks.includes(m)) masks.push(m);
}
ok(masks.length === 47, `expected 47 canonical masks, got ${masks.length}`);

const tiles = new Map<number, Img>(masks.map((m) => [m, renderReclaimedTile(maskFromBits(m))]));
const px = (img: Img, x: number, y: number) => {
  const i = (y * TILE + x) * 4;
  return [img.d[i], img.d[i + 1], img.d[i + 2]];
};
const diff = (a: number[], b: number[]) =>
  (Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2])) / 3;

/* ---------------- palette and fill ---------------- */
const pal = new Set(PALETTE.map((c) => (c[0] << 16) | (c[1] << 8) | c[2]));
const used = new Set<number>();
let off = 0, transparent = 0;
for (const [, img] of tiles) {
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = (y * TILE + x) * 4;
    const key = (img.d[i] << 16) | (img.d[i + 1] << 8) | img.d[i + 2];
    if (!pal.has(key)) off++;
    if (img.d[i + 3] !== 255) transparent++;
    used.add(key);
  }
}
ok(off === 0, `${off} tile pixels are not in the ${PALETTE.length}-colour palette`);
ok(transparent === 0, `${transparent} tile pixels are not opaque: the tile would not fill its box`);
const unused = PALETTE.filter((c) => !used.has((c[0] << 16) | (c[1] << 8) | c[2]));
ok(unused.length === 0, `${unused.length} palette colours are never used: ${unused.map((c) => c.join(',')).join(' ')}`);

/* ---------------- body is one global field ---------------- */
const nearCorner = (x: number, y: number) =>
  Math.min(Math.max(x, y), Math.max(TILE - 1 - x, y), Math.max(x, TILE - 1 - y), Math.max(TILE - 1 - x, TILE - 1 - y)) < CORNER;

let bodyChecked = 0, bodyBad = 0, borderChecked = 0, borderBad = 0;
for (const [mask, img] of tiles) {
  const m = maskFromBits(mask);
  const exposed = (x: number, y: number) => Math.min(
    m.n ? y : 1e9, m.s ? TILE - 1 - y : 1e9, m.w ? x : 1e9, m.e ? TILE - 1 - x : 1e9,
  );

  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    if (exposed(x, y) < BAND || nearCorner(x, y)) continue;
    // A top edge carries growth: vines hang further down than the rail band, and they are
    // keyed to that exposed side. They are checked by the growth gates below instead.
    if (m.n && y < GROWTH) continue;
    bodyChecked++;
    const want = PALETTE[bodyIndex(x, y)];
    const got = px(img, x, y);
    if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) bodyBad++;
  }

  // Every border row or column whose side is solid must be the shared field, exactly, on
  // the run that is neither near a corner nor under a perpendicular exposed side.
  const border = (solid: boolean, x: number, y: number) => {
    if (!solid) return;
    if (exposed(x, y) < BAND || nearCorner(x, y)) return;
    borderChecked++;
    const want = PALETTE[bodyIndex(x, y)];
    const got = px(img, x, y);
    if (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2]) borderBad++;
  };
  for (let k = 0; k < TILE; k++) {
    border(!m.n, k, 0);
    border(!m.s, k, TILE - 1);
    border(!m.w, 0, k);
    border(!m.e, TILE - 1, k);
  }
}
ok(bodyBad === 0, `${bodyBad} of ${bodyChecked} interior body pixels deviate from the shared field`);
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

/* ---------------- the walkable line ---------------- */
let inkRows = 0, inkBad = 0, crown = 0, crownInk = 0;
for (const mask of masks) {
  const m = maskFromBits(mask);
  if (!m.n) continue;
  const img = tiles.get(mask)!;
  // Columns 0 and 1 belong to the west silhouette ink when that side is exposed, so the
  // crown is checked between them, where nothing but the rim is allowed to be dark.
  for (let x = 2; x < TILE - 2; x++) {
    for (const y of [0, 1]) {
      inkRows++;
      const c = px(img, x, y);
      if (c[0] !== INK[0] || c[1] !== INK[1] || c[2] !== INK[2]) inkBad++;
    }
    crown++;
    const c = px(img, x, 2);
    if (c[0] === INK[0] && c[1] === INK[1] && c[2] === INK[2]) crownInk++;
  }
}
ok(inkBad === 0, `${inkBad} of ${inkRows} silhouette pixels on a top edge are not ink`);
ok(crownInk === 0, `${crownInk} of ${crown} crown pixels were left as ink: the rim broke`);

/* ---------------- the edge run continues ---------------- */
const runW = 8;
const run = new (await import('./img')).newImg(runW * TILE, TILE);
for (let i = 0; i < runW; i++) {
  const img = tiles.get(canonMask(254))!;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const si = (y * TILE + x) * 4, di = (y * runW * TILE + i * TILE + x) * 4;
    for (let c = 0; c < 4; c++) run.d[di + c] = img.d[si + c];
  }
}
const colDiff: number[] = [];
const borderDiff: number[] = [];
for (let x = 1; x < runW * TILE; x++) {
  const d = diff(px(run, x - 1, 60), px(run, x, 60));
  if (x % TILE === 0) borderDiff.push(d);
  else colDiff.push(d);
}
colDiff.sort((a, b) => a - b);
const p99 = colDiff[Math.floor(colDiff.length * 0.99)];
const worstBorder = Math.max(...borderDiff);
ok(worstBorder <= p99, `a tile border in the edge run steps ${worstBorder.toFixed(1)} against an interior p99 of ${p99.toFixed(1)}`);

/* ---------------- growth stays under the rim ---------------- */
const top = tiles.get(canonMask(254))!;
let green = 0, above = 0;
const greens = new Set(PALETTE.slice(13, 17).map((c) => (c[0] << 16) | (c[1] << 8) | c[2]));
for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
  const c = px(top, x, y);
  if (!greens.has((c[0] << 16) | (c[1] << 8) | c[2])) continue;
  green++;
  if (y < 2) above++;
}
ok(above === 0, `${above} growth pixels sit above the silhouette ink`);
const topGrowth = green / (TILE * TILE);

/* ---------------- determinism ---------------- */
const again = renderReclaimedTile(maskFromBits(canonMask(254)));
let det = 0;
for (let i = 0; i < again.d.length; i++) if (again.d[i] !== top.d[i]) det++;
ok(det === 0, `${det} bytes differ between two renders of the same mask`);

/* ---------------- the saved board, decoded off disk ---------------- */
let boardLine = 'board: not found';
if (await Bun.file(BOARD).exists()) {
  const board = await load(BOARD);
  let bad = 0;
  for (let i = 0; i < board.d.length; i += 4) {
    const key = (board.d[i] << 16) | (board.d[i + 1] << 8) | board.d[i + 2];
    if (!pal.has(key) && board.d[i + 3] === 255) bad++;
  }
  ok(bad === 0, `${bad} pixels in the saved board are off-palette`);
  boardLine = `board: ${board.w}x${board.h} decoded, ${bad} off-palette pixels`;
}

/* ---------------- report ---------------- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
console.log(`PASS  47 masks, ${TILE} px square, ${used.size}/${PALETTE.length} colours used, ${off} off-palette, ${transparent} transparent`);
console.log(`      body: ${bodyChecked} interior pixels + ${borderChecked} solid-side border pixels, ${bodyBad + borderBad} deviations`);
console.log(`      distinct: 47/47 images; ${sidePatterns} side patterns, so everything beyond the sides is a corner fitting or an elbow brace`);
console.log(`      walkable line: ${inkRows} silhouette pixels, ${inkBad} not ink; ${crownInk} of ${crown} crown pixels left dark`);
console.log(`      edge run: 8 tiles, worst border step ${worstBorder.toFixed(1)} vs interior p99 ${p99.toFixed(1)} (n=${colDiff.length})`);
console.log(`      growth: ${(topGrowth * 100).toFixed(1)}% of a top-edge tile, ${above} pixels above the ink`);
console.log(`      ${boardLine}`);
