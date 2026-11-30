import { Jimp } from 'jimp';
import { writeFileSync, renameSync } from 'node:fs';

/** Tile size of the delivered set, in pixels. */
export const T = 256;
/** The whole set is drawn at 2x and box-filtered down, so every edge is antialiased
 *  without a per-shape coverage pass. */
export const SS = 2;
/** Drawing surface size: one tile at 2x. */
export const DIM = T * SS;

export type Img = { w: number; h: number; d: Uint8ClampedArray };
export type RGB = [number, number, number];

export function newImg(w: number, h: number, rgba: [number, number, number, number] = [0, 0, 0, 0]): Img {
  const d = new Uint8ClampedArray(w * h * 4);
  for (let i = 0; i < w * h; i++) {
    d[i * 4] = rgba[0]; d[i * 4 + 1] = rgba[1]; d[i * 4 + 2] = rgba[2]; d[i * 4 + 3] = rgba[3];
  }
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

/** Alpha-composite src onto dst at dx,dy. */
export function blit(dst: Img, src: Img, dx: number, dy: number) {
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const tx = dx + x, ty = dy + y;
    if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    const si = (y * src.w + x) * 4, di = (ty * dst.w + tx) * 4;
    const a = src.d[si + 3] / 255;
    if (a <= 0) continue;
    blend(dst, tx, ty, [src.d[si], src.d[si + 1], src.d[si + 2]], a);
  }
}

/** Composite a straight colour over one pixel, keeping the destination alpha right. */
export function blend(img: Img, x: number, y: number, c: RGB, a: number, additive = 0) {
  if (x < 0 || y < 0 || x >= img.w || y >= img.h || a <= 0) return;
  const i = (y * img.w + x) * 4;
  const k = Math.min(1, a);
  const da = img.d[i + 3] / 255;
  const oa = k + da * (1 - k);
  const scale = da * (1 - k);
  img.d[i] = (c[0] * k + img.d[i] * scale) / oa + additive;
  img.d[i + 1] = (c[1] * k + img.d[i + 1] * scale) / oa + additive;
  img.d[i + 2] = (c[2] * k + img.d[i + 2] * scale) / oa + additive;
  img.d[i + 3] = oa * 255;
}

/** 2x box filter down to 256, which is where the antialiasing comes from. */
export function down2(src: Img): Img {
  const w = src.w / 2, h = src.h / 2;
  const o = newImg(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const di = (y * w + x) * 4;
    for (let c = 0; c < 4; c++) {
      const si = ((y * 2) * src.w + x * 2) * 4 + c;
      o.d[di + c] = (src.d[si] + src.d[si + 4] + src.d[si + src.w * 4] + src.d[si + src.w * 4 + 4]) / 4;
    }
  }
  return o;
}

/** Area sample an arbitrary image down to w x h (used for previews and sheets). */
export function resize(src: Img, w: number, h: number): Img {
  const o = newImg(w, h);
  const sx = src.w / w, sy = src.h / h;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let r = 0, g = 0, b = 0, a = 0, n = 0;
    const x0 = Math.floor(x * sx), x1 = Math.max(x0 + 1, Math.floor((x + 1) * sx));
    const y0 = Math.floor(y * sy), y1 = Math.max(y0 + 1, Math.floor((y + 1) * sy));
    for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) {
      const i = (yy * src.w + xx) * 4;
      r += src.d[i]; g += src.d[i + 1]; b += src.d[i + 2]; a += src.d[i + 3]; n++;
    }
    const di = (y * w + x) * 4;
    o.d[di] = r / n; o.d[di + 1] = g / n; o.d[di + 2] = b / n; o.d[di + 3] = a / n;
  }
  return o;
}

export function clamp(v: number, lo = 0, hi = 1) { return v < lo ? lo : v > hi ? hi : v; }
export function lerp(a: number, b: number, t: number) { return a + (b - a) * t; }
export function smooth(t: number) { t = clamp(t); return t * t * (3 - 2 * t); }
export function mix(a: RGB, b: RGB, t: number): RGB {
  return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
}
export function luma(c: RGB) { return c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722; }

export function mulberry32(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Stable per-pixel hash, 0..1. */
export function hash(x: number, y: number, s = 0) {
  let h = Math.imul(x + 374761393, 668265263) ^ Math.imul(y + 1442695041, 2246822519) ^ Math.imul(s + 1, 3266489917);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

/**
 * Text writes go through a temp file + rename: on Windows a plain truncating write
 * to a file the OS is still holding fails with EUNKNOWN, while a rename replaces it
 * atomically.
 */
export function writeText(path: string, data: string) {
  const tmp = `${path}.tmp`;
  writeFileSync(tmp, data);
  renameSync(tmp, path);
}
