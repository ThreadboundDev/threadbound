/**
 * Concept board for the Reclaimed ground: six masks at 1:1, a room painted from the same
 * masks, the same room at half size for gameplay zoom, and two 2:1 crops of the edge where
 * the frame and the hedge actually live. The six are: enclosed floor, top edge, convex
 * corner, thin strip, an interior tile whose north-west diagonal is empty (no band of its
 * own, only the elbow brace), and a single block. Checks live in `verify_reclaimed.ts`;
 * this file only composes and writes.
 *
 * Writes ArtSource/Deliveries/blue-ground-reclaimed-2026-12-01/concept_board.png
 */
import { Img, blit, newImg, save } from './img';
import { INK, PALETTE, TILE, matterOf, renderReclaimedTile } from './reclaimed';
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

/** Nearest-neighbour magnification of a crop, so a reviewer can see the pixels. */
function zoom(src: Img, x0: number, y0: number, w: number, h: number, k: number): Img {
  const o = newImg(w * k, h * k);
  for (let y = 0; y < h * k; y++) for (let x = 0; x < w * k; x++) {
    const si = ((y0 + Math.floor(y / k)) * src.w + x0 + Math.floor(x / k)) * 4, di = (y * o.w + x) * 4;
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
const share = { brass: 0, growth: 0, stone: 0, ink: 0 };
const countMatter = (img: Img) => {
  for (let i = 0; i < img.d.length; i += 4) {
    const m = matterOf(img.d[i], img.d[i + 1], img.d[i + 2]);
    if (m) share[m]++;
  }
};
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
  countMatter(img);
}
const roomHalf = nearest(room, 2);

/* ---------- the two crops, where the frame and the hedge are ---------- */
const edgeZoom = zoom(tiles.get(canonMask(254))!, 0, 0, TILE, 280, 2);   // top edge, 2:1
const cornerZoom = zoom(tiles.get(canonMask(255 - 1 - 8))!, 0, 0, TILE, TILE, 2);

/* ---------- compose ---------- */
const bW = Math.max(aW, room.w, roomHalf.w + G + cornerZoom.w) + G * 2;
const bH = G + aH + G + room.h + G + roomHalf.h + G;
const board = newImg(upTo(bW), upTo(bH), BACKDROP);

picks.forEach((mask, i) => {
  const img = tiles.get(mask);
  if (!img) throw new Error(`mask ${mask} missing from the 47`);
  blit(board, img, G + (i % A_COLS) * (TILE + G), G + Math.floor(i / A_COLS) * (TILE + G));
});
const cH = cornerZoom.h;
blit(board, edgeZoom, G + aW, G);
blit(board, room, G, G + aH + G);
const rowC = G + aH + G + room.h + G;
blit(board, roomHalf, G, rowC);
blit(board, cornerZoom, G + roomHalf.w + G, rowC + (roomHalf.h - cH) / 2);

await save(board, OUT + 'concept_board.png');
const total = share.brass + share.growth + share.stone + share.ink;
const pc = (n: number) => ((n / total) * 100).toFixed(1);
console.log(
  `board ${board.w}x${board.h}; the painted room is ${pc(share.brass)}% brass, ` +
  `${pc(share.growth)}% growth, ${pc(share.stone)}% stone, ${pc(share.ink)}% ink; ` +
  `${PALETTE.length} colours`,
);
