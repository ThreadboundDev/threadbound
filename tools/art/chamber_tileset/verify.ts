/**
 * Checks the remade chamber tileset the way a renderer would use it: tiles butted
 * together, runs of edges, bands repeated, the mask sampled at the atlas's own UVs.
 * Prints the numbers that go into the delivery README.
 */
import { build, T, AW, AH, PALETTE, GROWTH_IDS } from './remake';
import { readFileSync } from 'fs';

const sheet = build();
const img = sheet.img;
const d = img.d;

const fail: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fail.push(msg); };
const lum = (r: number, g: number, b: number) => 0.2126 * r + 0.7152 * g + 0.0722 * b;

/* --- palette and alpha ---------------------------------------------------- */

const onPalette = new Set(PALETTE.map((c) => c.join(',')));
let offPalette = 0, semi = 0, opaque = 0;
for (let i = 0; i < AW * AH; i++) {
  const o = i * 4;
  const a = d[o + 3];
  if (a === 0) continue;
  if (a !== 255) semi++;
  opaque++;
  if (!onPalette.has(`${d[o]},${d[o + 1]},${d[o + 2]}`)) offPalette++;
}
ok(offPalette === 0, `${offPalette} off-palette pixels`);
ok(semi === 0, `${semi} semi-transparent pixels`);
console.log(`atlas ${AW}x${AH}; ${PALETTE.length} colours; ${opaque} opaque px; ${offPalette} off-palette; ${semi} semi-alpha`);

/* --- every declared cell is painted --------------------------------------- */

const CELLS: [number, number][] = [
  [0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [2, 1], [0, 2], [1, 2], [2, 2],
  [3, 0], [3, 1], [0, 3], [1, 3], [2, 3], [3, 3], [1, 5],
];
for (const [cx, cy] of CELLS) {
  let n = 0;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++)
    if (d[((cy * T + y) * AW + cx * T + x) * 4 + 3] > 0) n++;
  ok(n > 2000, `cell ${cx},${cy} is nearly empty (${n} px)`);
}
console.log(`cells painted: ${CELLS.length}/${CELLS.length}`);
ok(d[((4 * T) * AW + 3 * T) * 4 + 3] === 0, 'cell 3,2 should be empty');

/* --- helpers -------------------------------------------------------------- */

const cellPx = (cx: number, cy: number, x: number, y: number) => {
  const o = ((cy * T + y) * AW + cx * T + x) * 4;
  return [d[o], d[o + 1], d[o + 2], d[o + 3]] as const;
};

/** Mean absolute difference between two columns of the same height. */
function colDiff(cx1: number, cy1: number, x1: number, cx2: number, cy2: number, x2: number) {
  let s = 0;
  for (let y = 0; y < T; y++) {
    const a = cellPx(cx1, cy1, x1, y), b = cellPx(cx2, cy2, x2, y);
    if (a[3] === 0 && b[3] === 0) continue;
    s += Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
  }
  return s / (T * 3);
}

function rowDiff(cx1: number, cy1: number, y1: number, cx2: number, cy2: number, y2: number) {
  let s = 0;
  for (let x = 0; x < T; x++) {
    const a = cellPx(cx1, cy1, x, y1), b = cellPx(cx2, cy2, x, y2);
    if (a[3] === 0 && b[3] === 0) continue;
    s += Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
  }
  return s / (T * 3);
}

/* --- seam: two fill tiles butted ------------------------------------------ */

const internalCol = colDiff(1, 1, 200, 1, 1, 201);
const internalRow = rowDiff(1, 1, 200, 1, 1, 201);
const seamCol = colDiff(1, 1, 255, 1, 1, 0);
const seamRow = rowDiff(1, 1, 255, 1, 1, 0);
console.log(`fill seam: column ${seamCol.toFixed(1)} vs internal ${internalCol.toFixed(1)}; row ${seamRow.toFixed(1)} vs ${internalRow.toFixed(1)}`);
ok(seamCol <= internalCol * 1.6 + 2, `fill column seam is visible (${seamCol.toFixed(1)} vs ${internalCol.toFixed(1)})`);
ok(seamRow <= internalRow * 1.6 + 2, `fill row seam is visible (${seamRow.toFixed(1)} vs ${internalRow.toFixed(1)})`);

/* --- seam: top edge above fill, and edge beside edge ---------------------- */

// the field must continue from a top-edge tile into the fill tile below it
const edgeFillRow = rowDiff(1, 0, 255, 1, 1, 255);
const edgeInternal = rowDiff(1, 0, 250, 1, 0, 251);
console.log(`top edge -> fill: ${edgeFillRow.toFixed(1)} vs internal ${edgeInternal.toFixed(1)}`);
ok(edgeFillRow <= edgeInternal * 1.6 + 2, 'top edge does not continue into the fill tile');

// two top-edge tiles side by side: the rail must not break at the join
let railGap = 0;
for (let y = 34; y < 60; y++) {
  const a = cellPx(1, 0, 255, y), b = cellPx(1, 0, 0, y);
  if (a[3] === 0 || b[3] === 0) railGap++;
}
ok(railGap === 0, `rail breaks at the top-edge join (${railGap} empty rows)`);
console.log(`top edge rail continuity: ${railGap} empty rows at the join`);

// a left edge beside a fill: field continues
const sideFill = colDiff(0, 1, 255, 1, 1, 0);
const sideInternal = colDiff(0, 1, 250, 0, 1, 251);
console.log(`left edge -> fill: ${sideFill.toFixed(1)} vs internal ${sideInternal.toFixed(1)}`);
ok(sideFill <= sideInternal * 1.6 + 2, 'left edge does not continue into the fill tile');

/* --- drape bands tile ----------------------------------------------------- */

// A band butted against itself must not be worse than the band's own column-to-column
// variation: foliage has hard rims, so a flat threshold would fail on the art's own detail.
for (const [cx, cy] of [[0, 3], [1, 3], [2, 3], [3, 1]] as const) {
  let worst = 0, inside = 0;
  for (let y = 0; y < T; y++) {
    const a = cellPx(cx, cy, 255, y), b = cellPx(cx, cy, 0, y);
    if (a[3] !== 0 || b[3] !== 0)
      worst = Math.max(worst, Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]));
    for (let x = 100; x < 156; x++) {
      const p = cellPx(cx, cy, x, y), q = cellPx(cx, cy, x + 1, y);
      if (p[3] !== 0 || q[3] !== 0)
        inside = Math.max(inside, Math.abs(p[0] - q[0]) + Math.abs(p[1] - q[1]) + Math.abs(p[2] - q[2]));
    }
  }
  ok(worst <= inside * 1.15 + 8, `band ${cx},${cy} jumps at its own seam (${worst} vs ${inside} inside)`);
}
console.log('drape bands tile across their own seam');

/* --- no holes in a solid assembly ----------------------------------------- */

// 3x3 plate: the outer 20 px are the hedge silhouette and are meant to be open, so a
// hole is a transparent pixel inside that lip.
let holes = 0;
for (let y = 20; y < 3 * T - 20; y++) for (let x = 20; x < 3 * T - 20; x++) {
  const cx = Math.floor(x / T), cy = Math.floor(y / T);
  if (cellPx(cx, cy, x % T, y % T)[3] === 0) holes++;
}
ok(holes === 0, `3x3 plate has ${holes} holes inside the lip`);
console.log(`3x3 plate: ${holes} transparent px inside the lip`);

/* --- mask ----------------------------------------------------------------- */

// the mask is the growth: every growth-coloured pixel masked, nothing else (ink excepted)
const GROWTH = new Set([...GROWTH_IDS].map((i) => PALETTE[i].join(',')));
const INK = new Set(['5,4,3', '9,8,7']);
let maskOn = 0, maskOnly = 0, growthUnmasked = 0;
for (let i = 0; i < AW * AH; i++) {
  const m = sheet.mask[i] > 0;
  const o = i * 4;
  const key = `${d[o]},${d[o + 1]},${d[o + 2]}`;
  const isGrowth = d[o + 3] > 0 && GROWTH.has(key);
  if (m && isGrowth) maskOn++;
  else if (m && !INK.has(key)) maskOnly++;
  else if (!m && isGrowth) growthUnmasked++;
}
console.log(`mask: ${maskOn} growth px masked, ${maskOnly} masked non-growth px, ${growthUnmasked} growth px unmasked`);
ok(maskOnly === 0, `mask covers ${maskOnly} non-growth pixels`);
ok(growthUnmasked === 0, `${growthUnmasked} growth pixels are missing from the mask`);

/* --- census --------------------------------------------------------------- */

let brass = 0, growth = 0, stone = 0, inkPx = 0, total = 0;
let lumSum = 0, lumN = 0;
for (let i = 0; i < AW * AH; i++) {
  const o = i * 4;
  const a = d[o + 3];
  if (a === 0) continue;
  total++;
  const [r, g, b] = [d[o], d[o + 1], d[o + 2]];
  const l = lum(r, g, b);
  lumSum += l; lumN++;
  const isBrass = r > g + 18 && g > b + 12 && r > 60;
  const isGreen = g > r + 6 && g > b + 20;
  if (isBrass) brass++;
  else if (isGreen) growth++;
  else if (l < 12) inkPx++;
  else stone++;
}
const pct = (n: number) => ((n / total) * 100).toFixed(1);
console.log(`census: brass ${pct(brass)}% / growth ${pct(growth)}% / stone ${pct(stone)}% / ink ${pct(inkPx)}%; mean luminance ${(lumSum / lumN).toFixed(1)}`);

// the plain fill, measured on its own
let fLum = 0, fN = 0, fGreen = 0;
for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
  const [r, g, b] = cellPx(1, 1, x, y);
  fLum += lum(r, g, b); fN++;
  if (g > r + 6 && g > b + 20) fGreen++;
}
console.log(`plain tile: mean luminance ${(fLum / fN).toFixed(1)}, growth ${((fGreen / fN) * 100).toFixed(1)}%`);

/* --- determinism ---------------------------------------------------------- */

const again = build();
let differ = 0;
for (let i = 0; i < AW * AH * 4; i++) if (again.img.d[i] !== img.d[i]) differ++;
ok(differ === 0, `build is not deterministic (${differ} bytes differ)`);
console.log(`determinism: ${differ} differing bytes across two builds`);

/* --- .tres coverage ------------------------------------------------------- */

const tres = readFileSync('../../../Assets/chamber_of_first_weave/Tiles/cotfw_chamber_tileset_256_current.tres', 'utf8');
const used = new Set<string>();
for (const m of tres.matchAll(/^(\d+):(\d+)\/0 = 0$/gm)) used.add(`${m[1]},${m[2]}`);
let missing: string[] = [];
const oldD = (await (await import('jimp')).Jimp.read('../../../Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png')).bitmap.data;
for (const u of used) {
  const [cx, cy] = u.split(',').map(Number);
  let n = 0, oldN = 0;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (cellPx(cx, cy, x, y)[3] > 0) n++;
    if (oldD[((cy * T + y) * 1024 + cx * T + x) * 4 + 3] > 8) oldN++;
  }
  if (n < 2000 && oldN > 2000) missing.push(u);
}
ok(missing.length === 0, `cells used by the .tres are empty: ${missing.join(' ')}`);
console.log(`tres: ${used.size} cells referenced, ${missing.length} empty`);

console.log(fail.length ? `\nFAIL\n  ${fail.join('\n  ')}` : '\nPASS');
process.exit(fail.length ? 1 : 0);
