/** Preview the rebuilt set: a platform assembly, then 1:1 details. */
import { Img, newImg, save } from '../blue_ground_tileset/img';
import { build, T, AW } from './remake';

const out = build();
const atlas = out.img;

function cellOf(cx: number, cy: number): Img {
  const o = newImg(T, T);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const si = ((cy * T + y) * AW + cx * T + x) * 4, di = (y * T + x) * 4;
    o.d[di] = atlas.d[si]; o.d[di + 1] = atlas.d[si + 1];
    o.d[di + 2] = atlas.d[si + 2]; o.d[di + 3] = atlas.d[si + 3];
  }
  return o;
}

function put(dst: Img, src: Img, x: number, y: number) {
  for (let yy = 0; yy < src.h; yy++) for (let xx = 0; xx < src.w; xx++) {
    const tx = x + xx, ty = y + yy;
    if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    const si = (yy * src.w + xx) * 4, di = (ty * dst.w + tx) * 4;
    const a = src.d[si + 3] / 255;
    if (a === 0) continue;
    for (let k = 0; k < 3; k++) dst.d[di + k] = src.d[si + k] * a + dst.d[di + k] * (1 - a) * (dst.d[di + 3] / 255);
    dst.d[di + 3] = Math.max(dst.d[di + 3], src.d[si + 3]);
  }
}

const TL = cellOf(0, 0), TT = cellOf(1, 0), TR = cellOf(2, 0);
const LL = cellOf(0, 1), MM = cellOf(1, 1), RR = cellOf(2, 1);
const BL = cellOf(0, 2), BB = cellOf(1, 2), BR = cellOf(2, 2);
const Ledge = cellOf(3, 1);

const cols = 5, rows = 5;
const asm = newImg(cols * T, rows * T, [10, 12, 14, 255]);
const rowsPlan: (Img | null)[][] = [
  [TL, TT, TT, TR, null],
  [LL, MM, MM, RR, cellOf(3, 3)],
  [LL, MM, MM, RR, null],
  [BL, BB, BB, BR, null],
  [null, Ledge, Ledge, null, null],
];
for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
  const src = rowsPlan[y][x];
  if (src) put(asm, src, x * T, y * T);
}
await save(asm, '../../../tmp/ref/asm_full.png');
await save(asm, '../../../tmp/ref/asm_half.png');
console.log('assembly', asm.w + 'x' + asm.h);

const detail = (name: string, img: Img, x: number, y: number, w: number, h: number) => {
  const c = newImg(w, h);
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const sx = Math.min(img.w - 1, x + xx), sy = Math.min(img.h - 1, y + yy);
    const si = (sy * img.w + sx) * 4, di = (yy * w + xx) * 4;
    c.d[di] = img.d[si]; c.d[di + 1] = img.d[si + 1]; c.d[di + 2] = img.d[si + 2]; c.d[di + 3] = img.d[si + 3];
  }
  return save(c, `../../../tmp/ref/${name}.png`);
};

await detail('d_corner', asm, 0, 0, 320, 320);
await detail('d_top', asm, 256, 0, 320, 200);
await detail('d_bottom', asm, 256, 3 * T - 60, 320, 320);
await detail('d_fill', asm, 300, 300, 320, 320);
await detail('d_single', asm, 4 * T, T, 256, 256);
