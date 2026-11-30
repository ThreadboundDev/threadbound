import { Img, IT, newImg, crop, flipX, flipY, blit, smooth, shade, hash } from './img';

const T = IT;
export const TOP_H = 78;
export const BAND_H = 62;
export const CAP = 128;

export type Pieces = {
  top: Img; bottom: Img; left: Img; right: Img; topShort: Img;
  capTL: Img; capTR: Img; capBL: Img; capBR: Img;
};

function rotCCW(s: Img): Img {
  const o = newImg(s.h, s.w);
  for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) {
    const si = (y * s.w + x) * 4, nx = y, ny = s.w - 1 - x, di = (ny * o.w + nx) * 4;
    for (let c = 0; c < 4; c++) o.d[di + c] = s.d[si + c];
  }
  return o;
}

export function makeCap(top: Img, left: Img): Img {
  const c = newImg(CAP, CAP), feather = 8;
  for (let y = 0; y < CAP; y++) for (let x = 0; x < CAP; x++) {
    const wTop = smooth((x - y) / feather + 0.5);
    let r = 0, g = 0, b = 0, cov = 0;
    const add = (img: Img, w: number) => {
      if (x >= img.w || y >= img.h || w <= 0) return;
      const i = (y * img.w + x) * 4; const a = (img.d[i + 3] / 255) * w;
      r += img.d[i] * a; g += img.d[i + 1] * a; b += img.d[i + 2] * a; cov += a;
    };
    add(top, wTop); add(left, 1 - wTop);
    const i = (y * CAP + x) * 4;
    if (cov <= 0) continue;
    c.d[i] = r / cov; c.d[i + 1] = g / cov; c.d[i + 2] = b / cov; c.d[i + 3] = Math.min(255, cov * 255);
  }
  return c;
}

export function buildPieces(atlas: Img): Pieces {
  // one master moulding strip, mirrored so it repeats, then rotated for the other sides
  const A = crop(atlas, 365, 26, 128, TOP_H);
  const top = newImg(256, TOP_H);
  blit(top, A, 0, 0); blit(top, flipX(A), 128, 0);
  const left = rotCCW(top);
  const capTL = makeCap(top, left);
  return {
    top, bottom: flipY(top), left, right: flipX(left), topShort: crop(top, 0, 0, 256, BAND_H),
    capTL, capTR: flipX(capTL), capBL: flipY(capTL), capBR: flipX(flipY(capTL)),
  };
}

/** Width of the mirrored band that closes the stone tile on itself. */
export const SEAM_WELD = 12;

/**
 * One stone tile that is genuinely periodic at TILE px.
 *
 * A plain crop is not: column 255 and column 0 are unrelated, so a floor made of
 * that tile shows a hard line every tile. This picks the 256 crop of the material
 * whose opposite edges already match best, then mirror-welds a narrow band across
 * them, which makes the edges identical (seam error 0) at the cost of a few px of
 * symmetry at the tile boundary.
 */
/** Godot terrain peering name -> our mask bit (N=1, E=2, S=4, W=8, corners 16..128). */
export const PEER_BITS: Record<string, number> = {
  top_side: 1, right_side: 2, bottom_side: 4, left_side: 8,
  top_right_corner: 16, bottom_right_corner: 32, bottom_left_corner: 64, top_left_corner: 128,
};

const stoneCache = new WeakMap<Img, Img>();
export function seamlessStone(mat: Img): Img {
  const cached = stoneCache.get(mat);
  if (cached) return cached;
  const S = T;
  const px = (x: number, y: number, c: number) => mat.d[(y * mat.w + x) * 4 + c];
  let best = { ox: 0, oy: 0, score: Infinity };
  for (let oy = 0; oy + S <= mat.h; oy += 4) for (let ox = 0; ox + S <= mat.w; ox += 4) {
    let score = 0;
    for (let k = 0; k < S; k += 4) {
      for (let c = 0; c < 3; c++) {
        score += Math.abs(px(ox, oy + k, c) - px(ox + S - 1, oy + k, c));
        score += Math.abs(px(ox + k, oy, c) - px(ox + k, oy + S - 1, c));
      }
    }
    if (score < best.score) best = { ox, oy, score };
  }
  const t = crop(mat, best.ox, best.oy, S, S);
  for (let d = 0; d < SEAM_WELD; d++) {
    for (let y = 0; y < S; y++) {
      const si = (y * S + d) * 4, di = (y * S + (S - 1 - d)) * 4;
      for (let c = 0; c < 4; c++) t.d[di + c] = t.d[si + c];
    }
  }
  for (let d = 0; d < SEAM_WELD; d++) {
    for (let x = 0; x < S; x++) {
      const si = (d * S + x) * 4, di = ((S - 1 - d) * S + x) * 4;
      for (let c = 0; c < 4; c++) t.d[di + c] = t.d[si + c];
    }
  }
  stoneCache.set(mat, t);
  return t;
}

/**
 * Backdrop variants that can be placed next to each other.
 *
 * Each one is a different patch of stone, but the outer ring of every variant is
 * blended onto the shared seamless base, so the edge pixels are identical across all
 * of them. Any two variants therefore join with a zero seam while the interiors
 * differ, which is what stops a large wall reading as one repeating tile.
 */
const variantCache = new WeakMap<Img, Img[]>();
export function seamlessVariants(mat: Img, n = 6): Img[] {
  const cached = variantCache.get(mat);
  if (cached && cached.length === n) return cached;
  const base = seamlessStone(mat);
  const out: Img[] = [base];
  for (let v = 1; v < n; v++) {
    const c = crop(mat, (v * 149 + 37) % (mat.w - T), (v * 211 + 71) % (mat.h - T), T, T);
    const t = newImg(T, T);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const d = Math.min(x, y, T - 1 - x, T - 1 - y);
      const w = 1 - smooth((d - 2) / 26); // 1 on the edge, 0 past ~28 px
      const i = (y * T + x) * 4;
      for (let ch = 0; ch < 3; ch++) t.d[i + ch] = c.d[i + ch] * (1 - w) + base.d[i + ch] * w;
      t.d[i + 3] = 255;
    }
    out.push(t);
  }
  variantCache.set(mat, out);
  return out;
}

export function materialFill(mat: Img): Img {
  const src = seamlessStone(mat);
  const t = newImg(T, T);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const si = (y * src.w + x) * 4, di = (y * T + x) * 4;
    for (let c = 0; c < 4; c++) t.d[di + c] = src.d[si + c];
    t.d[di + 3] = 255;
  }
  return t;
}

/** `true` means that side or corner is exposed (no neighbour). */
export type Mask = { n: boolean; e: boolean; s: boolean; w: boolean; ne: boolean; se: boolean; sw: boolean; nw: boolean };
export const maskOf = (n: boolean, e: boolean, s: boolean, w: boolean): Mask =>
  ({ n, e, s, w, ne: n && e, se: s && e, sw: s && w, nw: w && n });

/** Build the exposure mask straight from the neighbour bits, corners included, so a
 *  concave corner (both sides solid, diagonal empty) survives instead of being
 *  folded back to its side-only equivalent. */
export const maskFromBits = (bits: number): Mask => ({
  n: !(bits & 1), e: !(bits & 2), s: !(bits & 4), w: !(bits & 8),
  ne: !(bits & 16), se: !(bits & 32), sw: !(bits & 64), nw: !(bits & 128),
});

/** Canonical neighbour mask: a corner only counts when both adjacent sides do.
 *  This is what reduces 256 configurations to 47 distinct tiles. */
export const canonMask = (b: number) => {
  const n = b & 1, e = b & 2, s = b & 4, w = b & 8;
  if (!(n && e)) b &= ~16;
  if (!(e && s)) b &= ~32;
  if (!(s && w)) b &= ~64;
  if (!(w && n)) b &= ~128;
  return b;
};

export function seat(t: Img, m: Mask, depth = 34) {
  const dark = (x: number, y: number, a: number) => {
    const i = (y * t.w + x) * 4; const k = 1 - a;
    t.d[i] *= k; t.d[i + 1] *= k; t.d[i + 2] *= k;
  };
  if (m.n) for (let y = TOP_H; y < TOP_H + depth; y++) for (let x = 0; x < T; x++) dark(x, y, 0.62 * (1 - (y - TOP_H) / depth));
  if (m.s) for (let y = T - TOP_H - 1; y > T - TOP_H - depth; y--) for (let x = 0; x < T; x++) dark(x, y, 0.62 * (1 - (T - TOP_H - 1 - y) / depth));
  if (m.w) for (let x = TOP_H; x < TOP_H + depth; x++) for (let y = 0; y < T; y++) dark(x, y, 0.5 * (1 - (x - TOP_H) / depth));
  if (m.e) for (let x = T - TOP_H - 1; x > T - TOP_H - depth; x--) for (let y = 0; y < T; y++) dark(x, y, 0.5 * (1 - (T - TOP_H - 1 - x) / depth));
}

export function renderSolid(P: Pieces, mat: Img, m: Mask): Img {
  const t = materialFill(mat);
  seat(t, m);
  if (m.n) blit(t, P.top, 0, 0);
  if (m.s) blit(t, P.bottom, 0, T - TOP_H);
  if (m.w) blit(t, P.left, 0, 0);
  if (m.e) blit(t, P.right, T - TOP_H, 0);
  if (m.n && m.w) blit(t, P.capTL, 0, 0);
  if (m.n && m.e) blit(t, P.capTR, T - CAP, 0);
  if (m.s && m.w) blit(t, P.capBL, 0, T - CAP);
  if (m.s && m.e) blit(t, P.capBR, T - CAP, T - CAP);
  // a concave corner is the opposite of an exposed one: both sides run on (no frame),
  // but the diagonal is empty, so the two frames have to turn into each other here
  if (!m.n && !m.w && m.nw) innerCorner(t, 0, 0, 1, 1);
  if (!m.n && !m.e && m.ne) innerCorner(t, T, 0, -1, 1);
  if (!m.s && !m.w && m.sw) innerCorner(t, 0, T, 1, -1);
  if (!m.s && !m.e && m.se) innerCorner(t, T, T, -1, -1);
  return t;
}

export function innerCorner(t: Img, cx: number, cy: number, sx: number, sy: number, r = 58) {
  for (let dy = 0; dy < r; dy++) for (let dx = 0; dx < r; dx++) {
    const d = Math.hypot(dx, dy) / r; if (d > 1) continue;
    const px = cx + sx * (r - dx) - (sx > 0 ? 1 : 0), py = cy + sy * (r - dy) - (sy > 0 ? 1 : 0);
    if (px < 0 || py < 0 || px >= T || py >= T) continue;
    const a = Math.pow(1 - d, 0.85), i = (py * T + px) * 4;
    const k = 1 - 0.85 * a;
    t.d[i] *= k; t.d[i + 1] *= k; t.d[i + 2] *= k;
    // the brass rim has to survive a 0.5 scale (128 px) tilemap, so it is a band
    // ten pixels wide rather than a hairline
    if (d > 0.8) {
      const q = (d - 0.8) / 0.2;
      t.d[i] = t.d[i] * (1 - q) + 120 * q;
      t.d[i + 1] = t.d[i + 1] * (1 - q) + 92 * q;
      t.d[i + 2] = t.d[i + 2] * (1 - q) + 30 * q;
    }
  }
}

// walkable ramp: y0 = surface at the left edge, y1 = surface at the right edge (0..256).
// The band starts exactly on that line, so the moss edge is the collision surface.
export function renderSlope(P: Pieces, mat: Img, y0: number, y1: number): Img {
  const t = newImg(T, T);
  const f = (x: number) => y0 + (y1 - y0) * (x / (T - 1));
  for (let x = 0; x < T; x++) for (let y = 0; y < T; y++) {
    if (y < f(x) - 1) continue;
    const si = (y * mat.w + x) * 4, di = (y * T + x) * 4;
    for (let c = 0; c < 4; c++) t.d[di + c] = mat.d[si + c];
    t.d[di + 3] = 255;
  }
  for (let x = 0; x < T; x++) {
    const startY = Math.round(f(x));
    for (let sy = 0; sy < P.topShort.h; sy++) {
      const ty = startY + sy; if (ty < 0 || ty >= T) continue;
      const si = (sy * P.topShort.w + x) * 4, di = (ty * T + x) * 4;
      const a = P.topShort.d[si + 3] / 255; if (a <= 0) continue;
      t.d[di] = P.topShort.d[si]; t.d[di + 1] = P.topShort.d[si + 1]; t.d[di + 2] = P.topShort.d[si + 2]; t.d[di + 3] = 255 * a;
    }
  }
  return t;
}

/** A transparent worn-slab patch. Stamped on a second layer over a floor, it breaks up
 *  the repetition of the one interior stone tile without adding terrain variants. */
export function renderOverlay(mat: Img, k: number): Img {
  const t = newImg(T, T);
  const cx = 128, cy = 150, rx = 78, ry = 54;
  const ox = (k * 149 + 61) % (mat.w - 96), oy = (k * 97 + 37) % (mat.h - 96);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const dx = (x - cx) / rx, dy = (y - cy) / ry;
    const a = Math.atan2(dy, dx), d = Math.hypot(dx, dy);
    const wob = 0.16 * Math.sin(a * 3 + k * 1.7) + 0.09 * Math.sin(a * 5 - k) + 0.05 * Math.sin(a * 7 + k * 3);
    const alpha = 1 - smooth((d - (0.72 + wob)) / 0.28);
    if (alpha <= 0.01) continue;
    const si = ((oy + y) * mat.w + (ox + x)) * 4, di = (y * T + x) * 4;
    // a raised slab: slight lift over the floor with a crisp dark rim, so it reads
    // against stone of the same family instead of dissolving into it
    const rim = smooth((d - 0.74) / 0.22) * 0.55;
    const lift = 1 + 0.32 * (1 - smooth(d / 0.78));
    for (let c = 0; c < 3; c++) t.d[di + c] = Math.min(255, mat.d[si + c] * lift * (1 - rim));
    t.d[di + 3] = 255 * alpha;
  }
  return t;
}

/** Thickness of the one-way slab in pixels; tres.ts uses the same number for the
 *  pass-through strip so the visible mass and the collision agree. */
export const ONEWAY_THICK = 64;

export function renderOneWay(P: Pieces, mat: Img, part: 'l' | 'm' | 'r'): Img {
  const m = maskOf(true, part === 'l', true, part === 'r');
  const t = materialFill(mat);
  seat(t, m, 16);
  // the short moulding strip is the whole ledge: hedge, ledger, then a hard cut
  blit(t, P.topShort, 0, 0);
  if (m.w) blit(t, P.left, 0, 0);
  if (m.e) blit(t, P.right, T - TOP_H, 0);
  if (m.w) blit(t, P.capTL, 0, 0);
  if (m.e) blit(t, P.capTR, T - CAP, 0);
  for (let x = 0; x < T; x++) {
    const wob = 2 * Math.sin(x * 0.045 + 0.7) + 1.4 * Math.sin(x * 0.13);
    const yb = Math.round(ONEWAY_THICK + wob);
    for (let y = yb; y < T; y++) t.d[(y * T + x) * 4 + 3] = 0;
    // inked lip under the slab
    for (let k = 0; k < 3; k++) {
      const y = yb - k; if (y < 0) continue;
      const i = (y * T + x) * 4; const a = 0.72 - k * 0.2;
      t.d[i] *= 1 - a; t.d[i + 1] *= 1 - a; t.d[i + 2] *= 1 - a;
    }
    // 2-3 px moss strands hanging off the underside
    if (hash(x, 0, 3) > 0.84) {
      const len = 9 + Math.floor(hash(x, 1, 5) * 20);
      for (let k = 0; k < len; k++) {
        const a = 1 - k / len;
        for (let w = 0; w < 2 + (k % 2); w++) {
          const xx = x + w, yy = yb + k;
          if (xx >= T || yy >= T) break;
          const i = (yy * T + xx) * 4;
          t.d[i] = 60 * a + t.d[i] * (1 - a);
          t.d[i + 1] = 70 * a + t.d[i + 1] * (1 - a);
          t.d[i + 2] = 24 * a + t.d[i + 2] * (1 - a);
          t.d[i + 3] = 255;
        }
      }
    }
  }
  return t;
}

export function renderCeiling(P: Pieces, mat: Img, part: 'l' | 'm' | 'r'): Img {
  const m = maskOf(false, part === 'l', true, part === 'r');
  const t = renderSolid(P, mat, m);
  if (part === 'm') drawArch(t);
  return t;
}

/** A blind arch pressed into the ceiling stone, sitting on the bottom band. */
function drawArch(t: Img) {
  const cx = 128, base = T - TOP_H, rise = 46, half = 66;
  // recessed opening: darken the stone under the arc, deepest in the middle
  for (let x = cx - half; x <= cx + half; x++) {
    const h = (x - cx) / half;
    const y = base - Math.round(rise * Math.sqrt(Math.max(0, 1 - h * h)));
    for (let k = 0; k < 40; k++) {
      const yy = y + k; if (yy < 0 || yy >= T) continue;
      const a = 0.42 * (1 - k / 40);
      const i = (yy * T + x) * 4;
      t.d[i] *= 1 - a; t.d[i + 1] *= 1 - a; t.d[i + 2] *= 1 - a;
    }
    // gold intrados line, 2 px, plus a dark shadow line beneath it
    for (let k = -1; k <= 1; k++) {
      const yy = y + k; if (yy < 0 || yy >= T) continue;
      const i = (yy * T + x) * 4;
      if (k === -1) { t.d[i] = t.d[i] * 0.45; t.d[i + 1] = t.d[i + 1] * 0.45; t.d[i + 2] = t.d[i + 2] * 0.45; }
      else { t.d[i] = 152; t.d[i + 1] = 118; t.d[i + 2] = 44; }
    }
  }
  // jambs: continue the arc down into the band as two short verticals
  for (const x of [cx - half, cx + half]) for (let y = base - 14; y < base; y++) {
    if (y < 0) continue;
    const i = (y * T + x) * 4;
    t.d[i] = 138; t.d[i + 1] = 106; t.d[i + 2] = 38;
  }
}

export function renderBackground(mat: Img, variant: number): Img {
  const variants = seamlessVariants(mat);
  const base = variants[variant % variants.length];
  const t = newImg(T, T);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const si = (y * T + x) * 4, di = si;
    for (let c = 0; c < 3; c++) t.d[di + c] = base.d[si + c];
    t.d[di + 3] = 255;
  }
  // cool cast, sitting a step behind the walkable stone
  shade(t, (r, g, b) => [r * 0.46 + 5, g * 0.47 + 6, b * 0.53 + 9]);
  // a blind arch on two of the six variants, well inside the tile so it tiles clean
  if (variant >= 4) {
    for (let x = 62; x < 194; x++) {
      const half = (x - 128) / 66;
      if (Math.abs(half) > 1) continue;
      const y = 132 - Math.round(62 * Math.sqrt(1 - half * half));
      for (let k = 0; k < 4; k++) {
        const i = ((y + k) * T + x) * 4;
        const k2 = 1 - k * 0.12;
        t.d[i] *= 0.6 * k2; t.d[i + 1] *= 0.6 * k2; t.d[i + 2] *= 0.62 * k2;
      }
      const j = ((y - 2) * T + x) * 4;
      if (y - 2 >= 0) { t.d[j] = t.d[j] * 0.5 + 52; t.d[j + 1] = t.d[j + 1] * 0.5 + 42; t.d[j + 2] = t.d[j + 2] * 0.5 + 20; }
    }
  }
  return t;
}
