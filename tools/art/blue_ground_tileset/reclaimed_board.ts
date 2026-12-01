/**
 * Concept board for the Reclaimed ground: six masks at 1:1, a room painted from the same
 * masks, and the same room shown at half size so the material can be judged at gameplay
 * zoom. The six are: enclosed floor, top edge, convex corner, thin strip, an interior
 * tile whose north-west diagonal is empty (no band of its own, only the elbow brace), and
 * a single block. Checks live in `verify_reclaimed.ts`; this file only composes and writes.
 *
 * Writes ArtSource/Deliveries/blue-ground-reclaimed-2026-12-01/concept_board.png
 */
import { Img, blit, newImg, save } from './img';
import { INK, MATTER_SHARE, PALETTE, TILE, renderReclaimedTile } from './reclaimed';
import { canonMask, maskFromBits } from './tiles';

const OUT = '../../../ArtSource/Deliveries/blue-ground-reclaimed-2026-12-01/';
const BACKDROP: [number, number, number, number] = [INK[0], INK[1], INK[2], 255];

const tiles = new Map<number, Img>();
const upTo = (n: number) => Math.ceil(n / 2) * 2;
for (let i = 0; i < 256; i++) {
  const m = canonMask(i);
  if (!tiles.has(m)) tiles.set(m, renderReclaimedTile(maskFromBits(m)));
}

/** Nearest-neighbour reduction, so the palette and the pixel shapes survive. */
function nearest(src: Img, factor: number): Img {
  const w = Math.floor(src.w / factor), h = Math.floor(src.h / factor);
  const o = newImg(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const si = (y * factor * src.w + x * factor) * 4, di = (y * w + x) * 4;
    for (let c = 0; c < 4; c++) o.d[di + c] = src.d[si + c];
  }
  return o;
}

/* ---------- panel A: six masks at 1:1 ---------- */
const picks = [
  canonMask(255),                 // enclosed floor
  canonMask(254),                 // top edge
  canonMask(255 - 1 - 8),         // convex corner
  canonMask(255 - 1 - 4),         // thin strip
  127,                            // interior, but its north-west diagonal is empty
  canonMask(0),                   // one block
];
const G = 16;
const A_COLS = 3, A_ROWS = 2;
const aW = A_COLS * TILE + (A_COLS + 1) * G;
const aH = A_ROWS * TILE + (A_ROWS + 1) * G;

/* ---------- panel B: painted room ---------- */
const W = 6, H = 4;
const grid: boolean[][] = Array.from({ length: H }, () => new Array<boolean>(W).fill(false));
const set = (x: number, y: number) => { if (x >= 0 && y >= 0 && x < W && y < H) grid[y][x] = true; };
set(1, 0); set(2, 0);                     // floating two-tile slab
set(4, 1);                                // one isolated tile
for (let x = 0; x < W; x++) { set(x, 2); set(x, 3); }
grid[2][3] = false; grid[3][3] = false;   // a one-tile shaft through the floor

const solid = (x: number, y: number) => (x < 0 || x >= W || y < 0 || y >= H ? false : grid[y][x]);
const room = newImg(W * TILE, H * TILE, BACKDROP);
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
  blit(room, img, x * TILE, y * TILE);
}
const roomHalf = nearest(room, 2);

/* ---------- compose ---------- */
const bW = Math.max(aW, room.w, roomHalf.w) + G * 2;
const bH = G + aH + G + room.h + G + roomHalf.h + G;
const board = newImg(upTo(bW), upTo(bH), BACKDROP);

picks.forEach((mask, i) => {
  const img = tiles.get(mask);
  if (!img) throw new Error(`mask ${mask} missing from the 47`);
  blit(board, img, G + (i % A_COLS) * (TILE + G), G + Math.floor(i / A_COLS) * (TILE + G));
});
blit(board, room, G, G + aH + G);
blit(board, roomHalf, G, G + aH + G + room.h + G);

await save(board, OUT + 'concept_board.png');
console.log(
  `board ${board.w}x${board.h}; brass ${(MATTER_SHARE.brass * 100).toFixed(1)}% of a tile, ` +
  `joint moss ${(MATTER_SHARE.moss * 100).toFixed(1)}%; ${PALETTE.length} colours`,
);
