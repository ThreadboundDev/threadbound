/**
 * Concept board for the Tessera ground idea: six masks at 1:1, and a small room painted
 * from the same masks so the joins can be judged in context.
 *
 * Writes ArtSource/Deliveries/blue-ground-concept-2026-11-30/concept_board.png
 */
import { Img, blit, newImg, save } from './img';
import { PALETTE, RAMP, SHADE_W, TILE, bodyLevel, buildBody, renderTesseraTile } from './tessera';
import { canonMask, maskFromBits } from './tiles';

const OUT = '../../../ArtSource/Deliveries/blue-ground-concept-2026-11-30/';
const BACKDROP = [11, 15, 20, 255] as [number, number, number, number];

const stats = buildBody();
console.log(`joint open over ${Math.round(stats.openShare * 100)}% of the body`);

const tiles = new Map<number, Img>();
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!tiles.has(m)) tiles.set(m, renderTesseraTile(maskFromBits(m)));
}

/* ---------- panel A: six masks at 1:1 ---------- */
const picks: { mask: number; label: string }[] = [
  { mask: canonMask(255), label: 'enclosed floor' },
  { mask: canonMask(254), label: 'top edge' },
  { mask: canonMask(255 - 1 - 8), label: 'convex corner' },
  { mask: canonMask(255 - 1 - 4), label: 'thin strip' },
  { mask: 38, label: 'concave corner' },
  { mask: canonMask(0), label: 'one block' },
];

const G = 16;
const A_COLS = 3, A_ROWS = 2;
const aW = A_COLS * TILE + (A_COLS + 1) * G;
const aH = A_ROWS * TILE + (A_ROWS + 1) * G;

/* ---------- panel B: painted room at 1:1 ---------- */
const W = 6, H = 4;
const grid: boolean[][] = Array.from({ length: H }, () => new Array<boolean>(W).fill(false));
const set = (x: number, y: number, on = true) => { if (x >= 0 && y >= 0 && x < W && y < H) grid[y][x] = on; };
for (let x = 0; x < W; x++) { set(x, 2); set(x, 3); }   // floor mass
set(2, 3, false);                                        // hole: four concave corners
set(1, 1);                                               // one-tile-thick ledge
set(5, 0);                                               // isolated block

const solid = (x: number, y: number) => (x < 0 || x >= W || y < 0 || y >= H ? y >= H : grid[y][x]);
const bW = W * TILE, bH = H * TILE;

const board = newImg(Math.max(aW, bW) + G * 2, aH + G * 2 + bH, BACKDROP);

picks.forEach((p, i) => {
  const img = tiles.get(p.mask);
  if (!img) throw new Error(`mask ${p.mask} missing from the 47`);
  const dx = G + (i % A_COLS) * (TILE + G);
  const dy = G + Math.floor(i / A_COLS) * (TILE + G);
  blit(board, img, dx, dy);
});

for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (!grid[y][x]) continue;
  let bits = 0;
  if (solid(x, y - 1)) bits |= 1;
  if (solid(x + 1, y)) bits |= 2;
  if (solid(x, y + 1)) bits |= 4;
  if (solid(x - 1, y)) bits |= 8;
  if (solid(x + 1, y - 1)) bits |= 16;
  if (solid(x + 1, y + 1)) bits |= 32;
  if (solid(x - 1, y + 1)) bits |= 64;
  if (solid(x - 1, y - 1)) bits |= 128;
  const img = tiles.get(canonMask(bits));
  if (!img) throw new Error(`mask ${canonMask(bits)} missing`);
  blit(board, img, G + x * TILE, aH + G * 2 + y * TILE);
}

await save(board, OUT + 'concept_board.png');
console.log('board', board.w, board.h);

/* ---------- the two claims the proposal makes, checked ---------- */
const palette = new Set(PALETTE.map((c) => (c[0] << 16) | (c[1] << 8) | c[2]));
const used = new Set<number>();
let offPalette = 0;
let impure = 0;
let bodyPixels = 0;
for (const { mask } of picks) {
  const m = maskFromBits(mask);
  const img = tiles.get(mask)!;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = (y * TILE + x) * 4;
    const key = (img.d[i] << 16) | (img.d[i + 1] << 8) | img.d[i + 2];
    if (!palette.has(key)) offPalette++;
    used.add(key);
    const dn = m.n ? y : 1e9, ds = m.s ? TILE - 1 - y : 1e9;
    const dw = m.w ? x : 1e9, de = m.e ? TILE - 1 - x : 1e9;
    if (Math.min(dn, ds, dw, de) < SHADE_W) continue;
    bodyPixels++;
    const c = RAMP[bodyLevel(x, y)];
    if (img.d[i] !== c[0] || img.d[i + 1] !== c[1] || img.d[i + 2] !== c[2]) impure++;
  }
}
console.log(`palette: ${used.size}/${PALETTE.length} colours used, ${offPalette} pixels off-palette`);
console.log(`body: ${bodyPixels} pixels beyond the cut face, ${impure} deviate from the shared field`);
if (offPalette || impure) process.exit(1);
