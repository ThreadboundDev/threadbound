import { Jimp } from 'jimp';

export type Img = { w: number; h: number; d: Uint8ClampedArray };
export const IT = 256;

export function newImg(w: number, h: number, rgba: [number, number, number, number] = [0, 0, 0, 0]): Img {
  const d = new Uint8ClampedArray(w * h * 4);
  for (let i = 0; i < w * h; i++) { d[i * 4] = rgba[0]; d[i * 4 + 1] = rgba[1]; d[i * 4 + 2] = rgba[2]; d[i * 4 + 3] = rgba[3]; }
  return { w, h, d };
}
export async function load(path: string): Promise<Img> {
  const j = await Jimp.read(path);
  return { w: j.bitmap.width, h: j.bitmap.height, d: new Uint8ClampedArray(j.bitmap.data) };
}
export async function save(img: Img, path: string) {
  const j = Jimp.fromBitmap({ data: Buffer.from(img.d), width: img.w, height: img.h });
  await j.write(path);
}
export function crop(s: Img, x: number, y: number, w: number, h: number): Img {
  const o = newImg(w, h);
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const sx = Math.min(s.w - 1, Math.max(0, x + xx)), sy = Math.min(s.h - 1, Math.max(0, y + yy));
    const si = (sy * s.w + sx) * 4, di = (yy * w + xx) * 4;
    o.d[di] = s.d[si]; o.d[di + 1] = s.d[si + 1]; o.d[di + 2] = s.d[si + 2]; o.d[di + 3] = s.d[si + 3];
  }
  return o;
}
export function flipX(s: Img): Img {
  const o = newImg(s.w, s.h);
  for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) {
    const si = (y * s.w + x) * 4, di = (y * s.w + (s.w - 1 - x)) * 4;
    for (let c = 0; c < 4; c++) o.d[di + c] = s.d[si + c];
  }
  return o;
}
export function flipY(s: Img): Img {
  const o = newImg(s.w, s.h);
  for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) {
    const si = (y * s.w + x) * 4, di = ((s.h - 1 - y) * s.w + x) * 4;
    for (let c = 0; c < 4; c++) o.d[di + c] = s.d[si + c];
  }
  return o;
}
// alpha-composite src onto dst with an optional per-pixel opacity mask
export function blit(dst: Img, src: Img, dx: number, dy: number, alpha = 1, mask?: (sx: number, sy: number) => number) {
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const tx = dx + x, ty = dy + y;
    if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    const si = (y * src.w + x) * 4, di = (ty * dst.w + tx) * 4;
    let a = (src.d[si + 3] / 255) * alpha;
    if (mask) a *= mask(x, y);
    if (a <= 0) continue;
    const da = dst.d[di + 3] / 255;
    const oa = a + da * (1 - a);
    if (oa <= 0) { dst.d[di + 3] = 0; continue; }
    for (let c = 0; c < 3; c++) dst.d[di + c] = (src.d[si + c] * a + dst.d[di + c] * da * (1 - a)) / oa;
    dst.d[di + 3] = oa * 255;
  }
}
export function shade(img: Img, fn: (r: number, g: number, b: number, x: number, y: number) => [number, number, number]) {
  for (let y = 0; y < img.h; y++) for (let x = 0; x < img.w; x++) {
    const i = (y * img.w + x) * 4;
    const [r, g, b] = fn(img.d[i], img.d[i + 1], img.d[i + 2], x, y);
    img.d[i] = r; img.d[i + 1] = g; img.d[i + 2] = b;
  }
}
export function smooth(t: number) { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); }
export function hash(x: number, y: number, s = 0) {
  let h = x * 374761393 + y * 668265263 + s * 1442695040888963407;
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) >>> 0) / 4294967296;
}

/**
 * Text writes go through a temp file + rename: on Windows a plain truncating write
 * to a file the OS is still holding (sync client, indexer) fails with EUNKNOWN,
 * while a rename replaces it atomically.
 */
import { writeFileSync, renameSync } from 'node:fs';
export function writeText(path: string, data: string) {
  const tmp = `${path}.tmp`;
  writeFileSync(tmp, data);
  renameSync(tmp, path);
}
