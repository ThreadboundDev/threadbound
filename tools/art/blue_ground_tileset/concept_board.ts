/**
 * Concept board for the Tessera ground idea: six masks at 1:1, and a small room painted
 * from the same masks so the joins can be judged in context. Checks live in
 * `verify_tessera.ts`; this file only composes and writes the image.
 *
 * Writes ArtSource/Deliveries/blue-ground-concept-2026-11-30/concept_board.png
 */
import { Img, blit, newImg, save } from './img';
import { INK, JOINT_SHARE, TILE, renderTesseraTile } from './tessera';
import { canonMask, maskFromBits } from './tiles';

const OUT = '../../../ArtSource/Deliveries/blue-ground-concept-2026-11-30/';
// Palette ink, so the whole delivered board stays inside the eleven colours.
const BACKDROP: [number, number, number, number] = [INK[0], INK[1], INK[2], 255];

const tiles = new Map<number, Img>();
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!tiles.has(m)) tiles.set(m, renderTesseraTile(maskFromBits(m)));
}

/* ---------- panel A: six masks at 1:1 ---------- */
// Order is quoted in the delivery README.
const picks = [
  canonMask(255),                 // enclosed floor
  canonMask(254),                 // top edge
  canonMask(255 - 1 - 8),         // convex corner
  canonMask(255 - 1 - 4),         // thin strip
  38,                             // concave corner: both sides solid, diagonal empty
  canonMask(0),                   // one block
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

picks.forEach((mask, i) => {
  const img = tiles.get(mask);
  if (!img) throw new Error(`mask ${mask} missing from the 47`);
  blit(board, img, G + (i % A_COLS) * (TILE + G), G + Math.floor(i / A_COLS) * (TILE + G));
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
  const mask = canonMask(bits);
  const img = tiles.get(mask);
  if (!img) throw new Error(`mask ${mask} missing`);
  blit(board, img, G + x * TILE, aH + G * 2 + y * TILE);
}

await save(board, OUT + 'concept_board.png');
console.log(`board ${board.w}x${board.h}; joint pixels cover ${(JOINT_SHARE * 100).toFixed(1)}% of a tile`);
