/**
 * Preview: paints a small room from the finished 47-mask atlas, so the set can be
 * judged in context without opening Godot. Includes a flat run (seams), a hole
 * (concave corners), a 1-tile floor, a floating block and a pillar with an arm.
 *
 * Writes blue_ground_tileset_preview.png and blue_ground_tileset_detail.png.
 */
import { T, blit, crop, load, newImg, resize, save } from './img';
import { canonMask } from './tiles';

const OUT = '../../../Assets/BlueBiome/Art/Ground/Tileset/';
const layout = await Bun.file(OUT + 'blue_ground_tileset_layout.json').json();
const atlas = await load(OUT + layout.atlas);
const cell = new Map<number, { x: number; y: number }>();
for (const t of layout.ground) cell.set(t.mask, { x: t.x, y: t.y });

const W = 18, H = 11;
const grid = Array.from({ length: H }, () => new Array<boolean>(W).fill(false));
const rect = (x: number, y: number, w: number, h: number, on = true) => {
  for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) {
    if (xx >= 0 && yy >= 0 && xx < W && yy < H) grid[yy][xx] = on;
  }
};
//         x  y  w  h
rect(0, 8, 18, 3);        // ground mass
rect(7, 8, 2, 3, false);  // hole through it, all four concave corners
rect(2, 5, 4, 2);         // raised shelf
rect(13, 3, 2, 5);        // pillar
rect(15, 3, 3, 2);        // arm, making a concave inside corner
rect(9, 6, 3, 1);         // 1-tile-thick ledge
rect(1, 2, 1, 1);         // isolated block: every side exposed

const solid = (x: number, y: number) => {
  if (x < 0 || x >= W || y < 0 || y >= H) return y >= H;
  return grid[y][x];
};

const room = newImg(W * T, H * T, [8, 19, 30, 255]);

// quiet backdrop: a vertical gradient with one cool glow, no tile pattern at all
for (let y = 0; y < room.h; y++) for (let x = 0; x < room.w; x++) {
  const v = y / room.h;
  const glow = Math.max(0, 1 - Math.hypot(x / room.w - 0.5, y / room.h - 0.32) * 2.2);
  const i = (y * room.w + x) * 4;
  room.d[i] = 6 + 22 * glow;
  room.d[i + 1] = 14 + 40 * glow;
  room.d[i + 2] = 24 + 46 * glow - 10 * v;
  room.d[i + 3] = 255;
}

// terrain
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (!grid[y][x]) continue;
  let bits = 0;
  const add = (bit: number, dx: number, dy: number) => { if (solid(x + dx, y + dy)) bits |= bit; };
  add(1, 0, -1); add(2, 1, 0); add(4, 0, 1); add(8, -1, 0);
  add(16, 1, -1); add(32, 1, 1); add(64, -1, 1); add(128, -1, -1);
  const at = cell.get(canonMask(bits))!;
  blit(room, crop(atlas, at.x * T, at.y * T, T, T), x * T, y * T);
}

await save(resize(room, Math.round(W * T * 0.5), Math.round(H * T * 0.5)), OUT + 'blue_ground_tileset_preview.png');

/* 1:1 detail crops: seams on a flat run, the hole's concave corners, the pillar's
 * inside corner and the isolated block. */
const shots: [number, number, number, number][] = [
  [3 * T, 8 * T - 200, 512, 400],
  [7 * T - 64, 8 * T - 96, 512, 400],
  [13 * T - 40, 3 * T - 120, 512, 400],
  [1 * T - 96, 2 * T - 96, 400, 400],
];
const G = 8;
const detail = newImg(2 * 512 + 3 * G, 2 * 400 + 3 * G, [12, 16, 22, 255]);
shots.forEach(([x, y, w, h], i) => {
  const dx = G + (i % 2) * (512 + G);
  const dy = G + Math.floor(i / 2) * (400 + G);
  blit(detail, crop(room, x, y, w, h), dx, dy);
});
await save(detail, OUT + 'blue_ground_tileset_detail.png');

console.log('preview', W * T, H * T, '+ 1:1 detail');
