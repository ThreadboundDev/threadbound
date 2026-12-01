/**
 * Checks for the Reclaimed concept, on all 47 masks.
 *
 *   bun ./verify_reclaimed.ts
 *
 * What is proven, and how.
 *
 * Palette: every pixel of all 47 tiles, and of the board decoded back off disk, is one of
 * the material's colours. Nothing is antialiased, so this is exact.
 *
 * Body continuity is proven pixel by pixel. Every interior pixel outside the edge band, the
 * corner fittings and the growth is the shared body field exactly; every border row or
 * column whose side is solid is too. Two tiles that meet on a solid side are therefore the
 * same material one pixel further in, and no average can hide a seam. The gate covers 80%
 * of the set's pixels and the excluded regions are named, not implied.
 *
 * The north band is checked the other way round: inside the growth's reach, every pixel is
 * either the body field or a growth colour. Growth may cover the stone; it may not invent
 * stone.
 *
 * The edge run is measured with the image's real stride, at several rows through the growth
 * and the rail, because a pattern that repeats along the edge can only be judged by the
 * columns either side of a tile border.
 *
 * The face end is measured and printed, not asserted away. Where a vertical face meets a
 * horizontal face from another tile, the two bands form an L and the corner inside it is
 * rock: the numbers show a step there, and that step is the frame turning a corner. It is
 * reported so the reviewer can judge it rather than being hidden by a gate.
 */
import { Img, load, newImg } from './img';
import {
  BAND, CORNER, GROWTH, GROWTH_COLOURS, INK, PALETTE, TILE, bodyIndex, renderReclaimedTile,
} from './reclaimed';
import { canonMask, maskFromBits } from './tiles';

const BOARD = '../../../ArtSource/Deliveries/blue-ground-reclaimed-2026-12-01/concept_board.png';

const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const masks: number[] = [];
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!masks.includes(m)) masks.push(m);
}
ok(masks.length === 47, `expected 47 canonical masks, got ${masks.length}`);

const tiles = new Map<number, Img>(masks.map((m) => [m, renderReclaimedTile(maskFromBits(m))]));

/** Pixel read that respects the image's own width. */
const px = (img: Img, x: number, y: number) => {
  const i = (y * img.w + x) * 4;
  return [img.d[i], img.d[i + 1], img.d[i + 2]];
};
const diff = (a: number[], b: number[]) =>
  (Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2])) / 3;
const key = (c: number[]) => (c[0] << 16) | (c[1] << 8) | c[2];

/* ---------------- palette ---------------- */
const pal = new Set(PALETTE.map(key));
const growthKeys = new Set(GROWTH_COLOURS.map((c) => key([c[0], c[1], c[2]])));
const used = new Set<number>();
let off = 0, transparent = 0;
for (const [, img] of tiles) {
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = (y * TILE + x) * 4;
    const k = (img.d[i] << 16) | (img.d[i + 1] << 8) | img.d[i + 2];
    if (!pal.has(k)) off++;
    if (img.d[i + 3] !== 255) transparent++;
    used.add(k);
  }
}
ok(off === 0, `${off} tile pixels are not in the ${PALETTE.length}-colour palette`);
ok(transparent === 0, `${transparent} tile pixels are not opaque: the tile would not fill its box`);
const unused = PALETTE.filter((c) => !used.has(key([c[0], c[1], c[2]])));
ok(unused.length === 0, `${unused.length} palette colours are never used: ${unused.map((c) => c.join(',')).join(' ')}`);

/* ---------------- body is one global field ---------------- */
const nearCorner = (x: number, y: number) =>
  Math.min(Math.max(x, y), Math.max(TILE - 1 - x, y), Math.max(x, TILE - 1 - y), Math.max(TILE - 1 - x, TILE - 1 - y)) < CORNER;

let bodyChecked = 0, bodyBad = 0, borderChecked = 0, borderBad = 0;
let bandChecked = 0, bandBad = 0;
for (const [mask, img] of tiles) {
  const m = maskFromBits(mask);
  const exposed = (x: number, y: number) => Math.min(
    m.n ? y : 1e9, m.s ? TILE - 1 - y : 1e9, m.w ? x : 1e9, m.e ? TILE - 1 - x : 1e9,
  );

  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    if (exposed(x, y) < BAND || nearCorner(x, y)) continue;
    const want = PALETTE[bodyIndex(x, y)];
    const got = px(img, x, y);

    if (m.n && y < GROWTH) {
      // Growth may cover the stone here; it may not replace it with anything else.
      bandChecked++;
      if (!growthKeys.has(key(got)) && (got[0] !== want[0] || got[1] !== want[1] || got[2] !== want[2])) bandBad++;
      continue;
    }
    bodyChecked++;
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
ok(bandBad === 0, `${bandBad} of ${bandChecked} pixels under the growth are neither body nor growth`);
ok(borderBad === 0, `${borderBad} of ${borderChecked} solid-side border pixels deviate from the shared field`);
const coverage = (bodyChecked + borderChecked + bandChecked) / (47 * TILE * TILE);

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
let inkRows = 0, inkBad = 0, crown = 0, crownDark = 0;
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
    if (key(c) === key(INK)) crownDark++;
  }
}
ok(inkBad === 0, `${inkBad} of ${inkRows} silhouette pixels on a top edge are not ink`);
ok(crownDark === 0, `${crownDark} of ${crown} rim pixels were left as ink: the rim broke`);

/* ---------------- growth stays inside its box ---------------- */
// A growth mark is a green pixel that is not the body's own mossy joint. The joint moss is
// part of the field and runs everywhere; only what the hedge and the vines draw can hang
// too far or be cut by a tile border.
let deep = 0, edge = 0, marks = 0;
const edgeAt: string[] = [];
for (const mask of masks) {
  const m = maskFromBits(mask);
  if (!m.n) continue;
  const img = tiles.get(mask)!;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const c = px(img, x, y);
    if (!growthKeys.has(key(c))) continue;
    const body = PALETTE[bodyIndex(x, y)];
    if (key(c) === key([body[0], body[1], body[2]])) continue;
    marks++;
    if (y >= GROWTH) deep++;
    if (x < 4 || x >= TILE - 4) { edge++; if (edgeAt.length < 6) edgeAt.push(`(${x},${y})`); }
  }
}
ok(deep === 0, `${deep} growth marks hang past ${GROWTH} px below the lip`);
ok(edge === 0, `${edge} growth marks touch a side border, where the next tile cannot finish them: ${edgeAt.join(' ')}`);

/* ---------------- the edge run continues ---------------- */
const RUN = 8;
const run = newImg(RUN * TILE, TILE);
for (let i = 0; i < RUN; i++) {
  const img = tiles.get(canonMask(254))!;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const si = (y * TILE + x) * 4, di = (y * run.w + i * TILE + x) * 4;
    for (let c = 0; c < 4; c++) run.d[di + c] = img.d[si + c];
  }
}
const rows = [4, 6, 9, 12, 16, 20, 26, 34, 44];
let worstBorder = 0, worstP99 = Infinity, worstRow = 0, pairs = 0;
for (const row of rows) {
  const inside: number[] = [];
  const atBorder: number[] = [];
  for (let x = 1; x < run.w; x++) {
    const d = diff(px(run, x - 1, row), px(run, x, row));
    if (x % TILE === 0) atBorder.push(d); else inside.push(d);
  }
  inside.sort((a, b) => a - b);
  const p99 = inside[Math.floor(inside.length * 0.99)];
  pairs += atBorder.length;
  const b = Math.max(...atBorder);
  ok(b <= p99, `row ${row} steps ${b.toFixed(1)} at a tile border against its interior p99 of ${p99.toFixed(1)}`);
  // Report the row that constrains the claim hardest: the largest border step, and on a tie
  // the busiest row, so the quoted percentile is not the 0 of an all-ink row.
  if (b > worstBorder || (b === worstBorder && p99 < worstP99)) {
    worstBorder = b; worstP99 = p99; worstRow = row;
  }
}

/* ---------------- the face end, measured ---------------- */
// A terrace shoulder: a west face below a solid tile, with a south face to its left.
const FACE_END = { westFace: canonMask(255 - 8), southFace: canonMask(255 - 4), solid: 255 };
const face = newImg(2 * TILE, 2 * TILE, [0, 0, 0, 0]);
const put = (img: Img, src: Img, dx: number, dy: number) => {
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const si = (y * src.w + x) * 4, di = ((dy + y) * img.w + dx + x) * 4;
    for (let c = 0; c < 4; c++) img.d[di + c] = src.d[si + c];
  }
};
put(face, tiles.get(FACE_END.southFace)!, 0, 0);          // the face that turns, above-left
put(face, tiles.get(FACE_END.solid)!, TILE, 0);           // solid mass above the west face
put(face, tiles.get(FACE_END.westFace)!, TILE, TILE);     // the west face, below
// Measure across the join only where the vertical face exists, and use the rest of the same
// join as the control: the material's own joints step 30-60 there, so a raw count of large
// steps would be meaningless.
let faceStep = 0, faceWorst = 0, ctrlWorst = 0;
for (let x = TILE; x < TILE + BAND; x++) {
  const d = diff(px(face, x, TILE - 1), px(face, x, TILE));
  if (d > 12) faceStep++;
  if (d > faceWorst) faceWorst = d;
}
for (let x = TILE + BAND; x < 2 * TILE; x++) {
  const d = diff(px(face, x, TILE - 1), px(face, x, TILE));
  if (d > ctrlWorst) ctrlWorst = d;
}

/* ---------------- determinism ---------------- */
const again = renderReclaimedTile(maskFromBits(canonMask(254)));
let det = 0;
for (let i = 0; i < again.d.length; i++) if (again.d[i] !== tiles.get(canonMask(254))!.d[i]) det++;
ok(det === 0, `${det} bytes differ between two renders of the same mask`);

/* ---------------- the saved board, decoded off disk ---------------- */
let boardLine = 'board: not found';
if (await Bun.file(BOARD).exists()) {
  const board = await load(BOARD);
  let bad = 0;
  for (let i = 0; i < board.d.length; i += 4) {
    const k = (board.d[i] << 16) | (board.d[i + 1] << 8) | board.d[i + 2];
    if (!pal.has(k) && board.d[i + 3] === 255) bad++;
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
console.log(`      body: ${bodyChecked} interior + ${borderChecked} solid-side border + ${bandChecked} under-growth pixels, ` +
  `${bodyBad + borderBad + bandBad} deviations, ${(coverage * 100).toFixed(0)}% of the set covered`);
console.log(`      distinct: 47/47 images; ${sidePatterns} side patterns, so everything beyond the sides is a corner fitting or an elbow brace`);
console.log(`      walkable line: ${inkRows} silhouette pixels, ${inkBad} not ink; ${crownDark} of ${crown} rim pixels left dark`);
console.log(`      edge run: ${RUN} tiles, ${pairs} border pairs over ${rows.length} rows, worst step ${worstBorder.toFixed(1)} vs that row's p99 ${worstP99.toFixed(1)} (row ${worstRow})`);
console.log(`      growth: ${marks} drawn marks, ${deep} past ${GROWTH} px, ${edge} touching a side border`);
console.log(`      face end: across the shoulder join the face's ${BAND} columns step up to ${faceWorst.toFixed(0)} ` +
  `(${faceStep} of them over 12), while the same join elsewhere steps up to ${ctrlWorst.toFixed(0)} on its own joints - ` +
  `the band ends where the frame turns a corner`);
console.log(`      ${boardLine}`);
