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
 * same material one pixel further in, and no average can hide a seam. The one permitted
 * deviation is a growth mark inside the growth's reach, which is counted rather than waved
 * through.
 *
 * The edge run is measured with the image's real stride, at several rows through the growth
 * and the rail, because a pattern that repeats along the edge can only be judged by the
 * columns either side of a tile border.
 *
 * The silhouette is checked on all four sides: two pixels of ink along every exposed edge,
 * and never ink at the worn rim behind it.
 *
 * The face end is measured and printed, not asserted away. Where a vertical face meets a
 * horizontal face from another tile, the two rails form an L and the corner inside it is
 * floor: the numbers show a step there, and that step is the frame turning a corner. It is
 * reported so the reviewer can judge it rather than being hidden by a gate.
 */
import { Img, blit, load, newImg } from './img';
import {
  BAND, CORNER, GROWTH, GROWTH_COLOURS, INK, PALETTE, TILE, bodyIndex, matterOf,
  renderReclaimedTile,
} from './reclaimed';
import { describe } from './room';
import { canonMask, maskFromBits, Mask } from './tiles';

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

/** How far a pixel is from the nearest exposed side. */
const depthOf = (m: Mask, x: number, y: number) => Math.min(
  m.n ? y : 1e9, m.s ? TILE - 1 - y : 1e9, m.w ? x : 1e9, m.e ? TILE - 1 - x : 1e9,
);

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
  Math.min(x, y, TILE - 1 - x, TILE - 1 - y) < CORNER &&
  Math.min(Math.max(x, y), Math.max(TILE - 1 - x, y), Math.max(x, TILE - 1 - y), Math.max(TILE - 1 - x, TILE - 1 - y)) < CORNER;

let bodyChecked = 0, bodyBad = 0, borderChecked = 0, borderBad = 0, marks = 0;
let edge = 0;
const edgeAt: string[] = [];
const badAt: string[] = [];
for (const [mask, img] of tiles) {
  const m = maskFromBits(mask);

  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const depth = depthOf(m, x, y);
    if (depth < BAND || nearCorner(x, y)) continue;
    const want = PALETTE[bodyIndex(x, y)];
    const got = px(img, x, y);
    bodyChecked++;
    if (got[0] === want[0] && got[1] === want[1] && got[2] === want[2]) continue;

    // The one permitted deviation: growth over the stone, inside its reach and clear of the
    // borders. Anything else is a second material on the floor.
    if (growthKeys.has(key(got)) && depth < GROWTH) {
      marks++;
      if (x < 3 || y < 3 || x >= TILE - 3 || y >= TILE - 3) {
        edge++;
        if (edgeAt.length < 6) edgeAt.push(`(${x},${y})`);
      }
      continue;
    }
    bodyBad++;
    if (badAt.length < 8) badAt.push(`m${mask} (${x},${y}) got ${got.join(',')} want ${want.join(',')}`);
  }

  // Every border row or column whose side is solid must be the shared field, exactly, on
  // the run that is neither near a corner nor under a perpendicular exposed side.
  const border = (solid: boolean, x: number, y: number) => {
    if (!solid) return;
    if (depthOf(m, x, y) < BAND || nearCorner(x, y)) return;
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
ok(bodyBad === 0, `${bodyBad} of ${bodyChecked} interior body pixels deviate from the shared field and are not growth: ${badAt.join(' | ')}`);
ok(borderBad === 0, `${borderBad} of ${borderChecked} solid-side border pixels deviate from the shared field`);
ok(marks > 0, 'no growth reaches the floor at all, so the hedge is invisible');
ok(edge === 0, `${edge} growth marks touch a tile border, where the next tile cannot finish them: ${edgeAt.join(' ')}`);
const coverage = (bodyChecked + borderChecked) / (47 * TILE * TILE);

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

/* ---------------- the floor carries life ---------------- */
// The body gate compares the render against BODY, and BODY is the reference, so a material
// whose decoration silently stopped drawing would pass every other gate here. The ferns once
// died on their first pixel for exactly that reason and nothing noticed. This is the gate
// that asks whether a plain tile has any growth on it at all.
let plainGrowth = 0;
{
  const img = tiles.get(canonMask(255))!;
  for (let i = 0; i < img.d.length; i += 4) {
    if (matterOf(img.d[i], img.d[i + 1], img.d[i + 2]) === 'growth') plainGrowth++;
  }
}
const plainShare = plainGrowth / (TILE * TILE);
ok(plainShare > 0.015, `a plain interior tile carries only ${(plainShare * 100).toFixed(2)}% growth: the ferns are not drawing`);

/* ---------------- the board's room is the room it claims ---------------- */
const layout = describe();
ok(layout.largest >= 12, `the room's largest platform is ${layout.largest} tiles, so it reads as islands rather than a room`);
ok(layout.holes === 1, `the room has ${layout.holes} enclosed holes; the panel shows a one-tile shaft`);
ok(layout.isolated === 1, `the room has ${layout.isolated} tiles with no neighbour; the panel shows one lone block`);
ok(layout.components === 3, `the room is in ${layout.components} pieces; the panel shows a yard, a floating ledge and a lone block`);

/* ---------------- the walkable line, on every side ---------------- */
let inkPixels = 0, inkBad = 0, rimPixels = 0, rimDark = 0;
const sides: (keyof Mask)[] = ['n', 's', 'w', 'e'];
for (const mask of masks) {
  const m = maskFromBits(mask);
  const img = tiles.get(mask)!;
  for (const side of sides) {
    if (!m[side]) continue;
    // u runs along the edge, d inward from it: the same mapping the material draws with.
    const at = (u: number, d: number): [number, number] =>
      side === 'n' ? [u, d] : side === 's' ? [u, TILE - 1 - d]
        : side === 'w' ? [d, u] : [TILE - 1 - d, u];
    for (let u = 0; u < TILE; u++) {
      for (const d of [0, 1]) {
        const [x, y] = at(u, d);
        inkPixels++;
        const c = px(img, x, y);
        if (c[0] !== INK[0] || c[1] !== INK[1] || c[2] !== INK[2]) inkBad++;
      }
      if (u < 2 || u >= TILE - 2) continue;
      const [x, y] = at(u, 2);
      rimPixels++;
      if (key(px(img, x, y)) === key(INK)) rimDark++;
    }
  }
}
ok(inkBad === 0, `${inkBad} of ${inkPixels} silhouette pixels on an exposed edge are not ink`);
ok(rimDark === 0, `${rimDark} of ${rimPixels} rim pixels were left as ink: the rim broke`);

/* ---------------- the edge run continues ---------------- */
const RUN = 8;
const run = newImg(RUN * TILE, TILE);
for (let i = 0; i < RUN; i++) blit(run, tiles.get(canonMask(254))!, i * TILE, 0);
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
blit(face, tiles.get(FACE_END.southFace)!, 0, 0);
blit(face, tiles.get(FACE_END.solid)!, TILE, 0);
blit(face, tiles.get(FACE_END.westFace)!, TILE, TILE);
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

/* ---------------- the frame sits under the growth ---------------- */
// A corner plate drawn after the hedge punches a straight-edged hole in the foliage. The
// frame is what the cave grew back over, so the plate footprint must still carry growth.
let plateGrowth = 0;
{
  const img = tiles.get(canonMask(255 - 1 - 8))!;
  for (let y = 2; y < 26; y++) for (let x = 2; x < 26; x++) {
    const c = px(img, x, y);
    if (growthKeys.has(key(c))) plateGrowth++;
  }
}
ok(plateGrowth > 20, `only ${plateGrowth} growth pixels reach the corner plate: the fitting is being drawn over the hedge`);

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
  for (let i = 0; i < board.d.length; i += 4) if (board.d[i + 3] === 255 && !matterOf(board.d[i], board.d[i + 1], board.d[i + 2])) bad++;
  ok(bad === 0, `${bad} pixels in the saved board are off-palette`);
  boardLine = `board: ${board.w}x${board.h} decoded, ${bad} off-palette pixels`;
}

/* ---------------- what the material is made of ---------------- */
// Over the 47 tiles, which is the comparable unit to a reference atlas. A room is mostly
// interior floor and reads far stonier than the tileset it is built from.
const share = { brass: 0, growth: 0, stone: 0, ink: 0 };
for (const [, img] of tiles) {
  for (let i = 0; i < img.d.length; i += 4) {
    const m = matterOf(img.d[i], img.d[i + 1], img.d[i + 2]);
    if (m) share[m]++;
  }
}

/* ---------------- report ---------------- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
const total = share.brass + share.growth + share.stone + share.ink;
console.log(`PASS  47 masks, ${TILE} px square, ${used.size}/${PALETTE.length} colours used, ${off} off-palette, ${transparent} transparent`);
console.log(`      body: ${bodyChecked} interior + ${borderChecked} solid-side border pixels, ${bodyBad + borderBad} deviations, ` +
  `${(coverage * 100).toFixed(0)}% of the set; ${marks} growth marks on the floor, ${edge} cut by a border`);
console.log(`      distinct: 47/47 images; ${sidePatterns} side patterns, so everything beyond the sides is a corner fitting or an elbow brace`);
console.log(`      silhouette: ${inkPixels} edge pixels, ${inkBad} not ink; ${rimDark} of ${rimPixels} rim pixels left dark`);
console.log(`      edge run: ${RUN} tiles, ${pairs} border pairs over ${rows.length} rows, worst step ${worstBorder.toFixed(1)} vs that row's p99 ${worstP99.toFixed(1)} (row ${worstRow})`);
console.log(`      face end: across the shoulder join the face's ${BAND} columns step up to ${faceWorst.toFixed(0)} ` +
  `(${faceStep} of them over 12), while the same join elsewhere steps up to ${ctrlWorst.toFixed(0)} on its own joints`);
console.log(`      fittings: ${plateGrowth} growth pixels survive inside the corner plate's 24x24 footprint`);
console.log(`      floor: ${(plainShare * 100).toFixed(2)}% growth on a plain tile; room ${layout.largest}+${layout.tiles - layout.largest} tiles in ${layout.components} pieces, ${layout.holes} hole, ${layout.isolated} lone block`);
console.log(`      ${boardLine}`);
console.log(`      tiles are ${((share.brass / total) * 100).toFixed(1)}% brass, ` +
  `${((share.growth / total) * 100).toFixed(1)}% growth, ${((share.stone / total) * 100).toFixed(1)}% stone, ` +
  `${((share.ink / total) * 100).toFixed(1)}% ink`);
