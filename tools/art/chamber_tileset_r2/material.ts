/**
 * Stone material stage.
 *
 * Input : ArtSource/Chamber/TilesetR2/stone_material_source.jpg   (generated plate)
 * Output: ArtSource/Chamber/TilesetR2/stone_material_seamless.png  (1024, seamless)
 *
 * Scale to the demo's stone size, weld the wrap seams, strip baked moss (moss is a
 * decal layer in this kit), sharpen, neutralise the hue, then match the 5th/50th/95th
 * percentile of every channel to the demo's painted panel so the new stone sits in
 * the same value range as the original art.
 */
import { Jimp } from 'jimp';
import { Img, load, save, newImg, blit, crop, shade } from './img';

const ROOT = '../../../';
const SRC = ROOT + 'ArtSource/Chamber/TilesetR2/stone_material_source.jpg';
const OUT = ROOT + 'ArtSource/Chamber/TilesetR2/stone_material_seamless.png';
const TARGET: [number, number, number][] = [[6, 38, 88], [5, 34, 80], [2, 27, 52]];
const SCALE = 0.55;
const SHARP = 0.5;

function statsOf(d: Uint8ClampedArray) {
  const ch: number[][] = [[], [], []];
  for (let i = 0; i < d.length; i += 4) { if (d[i + 3] < 200) continue; for (let c = 0; c < 3; c++) ch[c].push(d[i + c]); }
  ch.forEach((a) => a.sort((p, q) => p - q));
  const q = (a: number[], p: number) => a[Math.floor(p * (a.length - 1))];
  return ch.map((a) => [q(a, 0.05), q(a, 0.5), q(a, 0.95)]);
}
function tone(img: Img, tgt: [number, number, number][]) {
  const s = statsOf(img.d);
  for (let i = 0; i < img.d.length; i += 4) for (let c = 0; c < 3; c++) {
    const v = img.d[i + c], [a0, a1, a2] = s[c], [b0, b1, b2] = tgt[c];
    let o: number;
    if (v <= a1) o = a1 === a0 ? b0 : b0 + (v - a0) * (b1 - b0) / (a1 - a0);
    else o = a2 === a1 ? b1 : b1 + (v - a1) * (b2 - b1) / (a2 - a1);
    if (v > a2) o = b2 + (v - a2) * 0.45; // let true highlights run past p95
    img.d[i + c] = Math.max(0, Math.min(255, Math.round(o)));
  }
}
function boxBlur(img: Img, r: number): Img {
  const { w, h, d } = img; const o = new Uint8ClampedArray(d.length);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let R = 0, G = 0, B = 0;
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
      const sx = (x + dx + w) % w, sy = (y + dy + h) % h, i = (sy * w + sx) * 4;
      R += d[i]; G += d[i + 1]; B += d[i + 2];
    }
    const n = (2 * r + 1) ** 2, i = (y * w + x) * 4;
    o[i] = R / n; o[i + 1] = G / n; o[i + 2] = B / n; o[i + 3] = d[i + 3];
  }
  return { w, h, d: o };
}
function offset(img: Img, dx: number, dy: number): Img {
  const o = newImg(img.w, img.h);
  for (let y = 0; y < img.h; y++) for (let x = 0; x < img.w; x++) {
    const sx = (x + dx) % img.w, sy = (y + dy) % img.h;
    const si = (sy * img.w + sx) * 4, di = (y * img.w + x) * 4;
    for (let c = 0; c < 4; c++) o.d[di + c] = img.d[si + c];
  }
  return o;
}
/** Offset moves the wrap seams to the middle; copy a mirrored band across them. */
function weld(img: Img, band: number): Img {
  const { w, h, d } = img; const cx = w / 2, cy = h / 2;
  const a = Buffer.from(d);
  for (let y = 0; y < h; y++) for (let dd = 1; dd < band; dd++) {
    const x = cx + dd, mx = cx - dd;
    for (let c = 0; c < 4; c++) d[(y * w + x) * 4 + c] = a[(y * w + mx) * 4 + c];
  }
  const b = Buffer.from(d);
  for (let x = 0; x < w; x++) for (let dd = 1; dd < band; dd++) {
    const y = cy + dd, my = cy - dd;
    for (let c = 0; c < 4; c++) d[(y * w + x) * 4 + c] = b[(my * w + x) * 4 + c];
  }
  return img;
}

const src = await load(SRC);
const j = Jimp.fromBitmap({ data: Buffer.from(src.d), width: src.w, height: src.h });
j.resize({ w: Math.round(src.w * SCALE), h: Math.round(src.h * SCALE) });
const plate: Img = { w: j.bitmap.width, h: j.bitmap.height, d: new Uint8ClampedArray(j.bitmap.data) };

// retile to 1024 so every 256 crop is grid aligned
const tile = newImg(1024, 1024);
for (let y = 0; y < 1024; y += plate.h) for (let x = 0; x < 1024; x += plate.w) blit(tile, plate, x, y);
const base = weld(offset(tile, 512, 512), 90);

// strip baked moss
shade(base, (r, g, b) => {
  const green = g - Math.max(r, b);
  if (green <= 3) return [r, g, b];
  const l = 0.299 * r + 0.587 * g + 0.114 * b;
  const k = Math.min(1, (green - 3) / 12) * 0.95;
  return [r + (l - r) * k, g + (l - g) * k, b + (l - b) * k];
});

// unsharp
const blur = boxBlur(base, 3);
for (let i = 0; i < base.d.length; i += 4) for (let c = 0; c < 3; c++)
  base.d[i + c] = Math.max(0, Math.min(255, base.d[i + c] + (base.d[i + c] - blur.d[i + c]) * SHARP));

// unify hue: mostly neutral with a faint plum cast
shade(base, (r, g, b) => {
  const l = 0.299 * r + 0.587 * g + 0.114 * b;
  const k = 0.42;
  return [l + (r - l) * k + 2, l + (g - l) * k + 1, l + (b - l) * k + 3];
});
tone(base, TARGET);

// ink the crevices, lift the stone faces
shade(base, (r, g, b) => {
  const l = 0.299 * r + 0.587 * g + 0.114 * b;
  if (l < 26) { const k = 0.55 + 0.45 * (l / 26); return [r * k, g * k, b * k]; }
  if (l > 52) { const k = 1 + (l - 52) / 255 * 0.35; return [Math.min(255, r * k), Math.min(255, g * k), Math.min(255, b * k)]; }
  return [r, g, b];
});

await save(base, OUT);
const proof = newImg(512, 512, [0, 0, 0, 255]);
for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++) blit(proof, crop(base, x * 256, y * 256, 256, 256), x * 256, y * 256);
await save(proof, 'material_repeat_check.png');
console.log('material written', OUT);
