import { DIM, Img, RGB, SS, blend, clamp, mix, mulberry32 } from './img';
import { P } from './palette';

/**
 * Life on the stone: the moss bed in the joint under the coping, its leaf clusters
 * and the sparse blossom punctuation.
 *
 * Everything here is periodic at one tile in the direction it runs, and clusters are
 * drawn at x, x-256 and x+256, so a leaf that crosses the tile edge continues into the
 * next tile exactly. The band is built from deliberate, complete leaf silhouettes with
 * a dark contour — never scattered bright pixels on the outer edge.
 */
export const BW = 30;              // coping width in 256-space
const BED = 7;                     // base depth of the moss bed

export type MossPalette = { back: RGB; backDark: RGB; front: RGB; frontLight: RGB };

const DEEP: MossPalette = { back: P.mossDeep, backDark: P.leafDark, front: P.leaf, frontLight: P.leafLight };
const SHADE: MossPalette = { back: P.mossDeep, backDark: P.mossDeep, front: P.mossDark, frontLight: P.leaf };

/**
 * One pointed leaf. (x,y) is the stem attachment; angle is the direction the tip
 * points. Edges are hard at 2x and antialiased by the final downsample.
 */
function leaf(img: Img, x: number, y: number, len: number, wid: number, angle: number, pal: MossPalette, lit: number) {
  const ca = Math.cos(angle), sa = Math.sin(angle);
  const x0 = Math.floor(x - len - wid), x1 = Math.ceil(x + len + wid);
  const y0 = Math.floor(y - len - wid), y1 = Math.ceil(y + len + wid);
  for (let py = Math.max(0, y0); py < Math.min(DIM, y1); py++) for (let px = Math.max(0, x0); px < Math.min(DIM, x1); px++) {
    const dx = px + 0.5 - x, dy = py + 0.5 - y;
    const u = (dx * ca + dy * sa) / len;
    const v = (-dx * sa + dy * ca) / wid;
    if (u < 0 || u > 1 || Math.abs(v) > 1) continue;
    const hw = Math.pow(Math.sin(Math.PI * (0.04 + 0.96 * u)), 0.58) * (1 - 0.16 * u);
    if (Math.abs(v) > hw) continue;
    const edge = Math.abs(v) / hw;
    const base = mix(pal.back, pal.front, 0.25 + 0.55 * u + 0.25 * (0.5 - v * 0.5));
    let c = mix(base, pal.frontLight, 0.32 * clamp((0.5 - v * 0.5)) * u * lit);
    // 1 px ink contour along the silhouette, and a lit centre vein
    if (edge > 0.78 || u > 0.93) c = mix(P.leafRim, c, 0.55);
    else if (Math.abs(v) < 0.11 && u < 0.82) c = mix(c, P.leafHigh, 0.42);
    blend(img, px, py, c, 1);
  }
}

function clump(img: Img, x: number, y: number, size: number, seed: number, pal: MossPalette, lit: number) {
  const rand = mulberry32(seed);
  const n = 8 + Math.floor(rand() * 4);
  for (let layer = 0; layer < 2; layer++) for (let i = 0; i < n; i++) {
    const spread = layer === 0 ? 2.3 : 1.9;
    const a = Math.PI / 2 + (rand() - 0.5) * spread;
    const len = size * (layer === 0 ? 0.85 + rand() * 0.5 : 0.55 + rand() * 0.4);
    const wid = len * (layer === 0 ? 0.32 + rand() * 0.1 : 0.28 + rand() * 0.08);
    const bx = x + (rand() - 0.5) * size * 0.55;
    const by = y + (rand() - 0.5) * size * 0.22;
    leaf(img, bx, by, len, wid, a, layer === 0 ? { ...pal, front: pal.back } : pal, lit);
  }
}

function flower(img: Img, x: number, y: number, r: number, seed: number) {
  const rand = mulberry32(seed);
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * Math.PI * 2 + 0.3;
    const px = x + Math.cos(a) * r * 0.62, py = y + Math.sin(a) * r * 0.62;
    for (let yy = Math.floor(py - r * 0.7); yy <= py + r * 0.7; yy++) for (let xx = Math.floor(px - r * 0.7); xx <= px + r * 0.7; xx++) {
      const d = Math.hypot(xx + 0.5 - px, yy + 0.5 - py);
      if (d > r * 0.62) continue;
      const c = d > r * 0.5 ? P.blossomShade : mix(P.blossomPale, P.blossom, 0.25 + 0.6 * (d / (r * 0.62)));
      blend(img, xx, yy, c, 1);
    }
  }
  for (let yy = Math.floor(y - r * 0.3); yy <= y + r * 0.3; yy++) for (let xx = Math.floor(x - r * 0.3); xx <= x + r * 0.3; xx++) {
    if (Math.hypot(xx + 0.5 - x, yy + 0.5 - y) > r * 0.28) continue;
    blend(img, xx, yy, P.blossomPale, 1);
  }
  // two buds so the flower belongs to the moss rather than floating on it
  for (let b = 0; b < 2; b++) {
    const bx = x + (rand() - 0.5) * r * 3.4, by = y + r * (0.9 + rand() * 0.9);
    blend(img, Math.round(bx), Math.round(by), P.blossom, 1);
    blend(img, Math.round(bx) + 1, Math.round(by), P.blossomShade, 1);
  }
}

/** Soft, periodic clump of moss that reads as a bed rather than a line. */
function bed(img: Img, along: 'x' | 'y', at: number, depth: number, phase: number, allow: (x: number, y: number) => boolean) {
  for (let u = 0; u < DIM; u++) {
    const w = (u / DIM) * Math.PI * 2;
    const h = (depth + BED * 0.55 * Math.sin(w * 3 + phase) + BED * 0.4 * Math.sin(w * 7 + phase * 1.7)
      + BED * 0.28 * Math.sin(w * 13 + phase * 2.3) + BED * 0.2 * Math.sin(w * 23 + phase * 0.7)) * SS;
    for (let v = 0; v < h; v++) {
      const x = along === 'x' ? u : at + v;
      const y = along === 'x' ? at + v : u;
      if (!allow(x | 0, y | 0)) continue;
      const f = v / h;
      const c = f > 0.82 ? mix(P.moss, P.mossDeep, (f - 0.82) / 0.18) : mix(P.mossDeep, P.moss, 0.35 - f * 0.35);
      blend(img, x | 0, y | 0, c, 1);
    }
  }
}

function clusterRun(
  img: Img, along: 'x' | 'y', at: number, count: number, size: number, seed: number,
  pal: MossPalette, lit: number, allow: (x: number, y: number) => boolean,
) {
  const rand = mulberry32(seed);
  const step = DIM / count;
  for (let k = 0; k < count; k++) {
    const base = k * step + (rand() - 0.5) * step * 0.65;
    const jitter = rand() * 3 * SS;
    for (const wrap of [-DIM, 0, DIM]) {
      const u = base + wrap;
      const x = along === 'x' ? u : at + jitter;
      const y = along === 'x' ? at + jitter : u;
      if (x < -size * 2 || x > DIM + size * 2 || y < -size * 2 || y > DIM + size * 2) continue;
      if (!allow(Math.round(x), Math.round(y))) continue;
      clump(img, x, y, size, seed * 977 + k * 31, pal, lit);
    }
  }
}

/**
 * Moss on a top face: a continuous bed in the joint under the coping, then leaves.
 * The bed and the clusters are mask-independent on purpose: two top tiles of
 * different masks sit side by side all the time, and identical periodic growth is
 * what keeps that join invisible. Only the blossom is keyed to the mask, and it is
 * kept well inside the tile so it can never be cropped at an edge.
 */
export function mossTop(img: Img, maskAllowed: (x: number, y: number) => boolean, blossomVariant: number) {
  const at = (BW - 2) * SS;
  bed(img, 'x', at, 18, 1.2, maskAllowed);
  // three overlapping rows of different sizes: a deep mass with bright tips, not a
  // neat hedge line
  clusterRun(img, 'x', at + 2 * SS, 20, 31 * SS, 101, DEEP, 0.95, maskAllowed);
  clusterRun(img, 'x', at + 12 * SS, 15, 23 * SS, 311,
    { ...DEEP, back: P.moss, backDark: P.mossDark, front: P.leafLight, frontLight: P.leafHigh }, 1.1, maskAllowed);
  clusterRun(img, 'x', at + 22 * SS, 11, 15 * SS, 519,
    { back: P.mossDark, backDark: P.leafDark, front: P.leafLight, frontLight: P.leafHigh }, 1.2, maskAllowed);
  // a few loose trailing clumps so the bottom of the bed is ragged
  const rand = mulberry32(907);
  for (let i = 0; i < 5; i++) {
    const x = 10 + i * 47 + rand() * 20;
    clump(img, x * SS, at + (30 + rand() * 12) * SS, (11 + rand() * 5) * SS, 1201 + i, SHADE, 0.9);
  }
  const bx = 44 + (blossomVariant % 4) * 42;
  if (maskAllowed(Math.round(bx), Math.round(at))) flower(img, bx * SS, (BW + 16) * SS, 6 * SS, 71 + blossomVariant);
}

/** Sparse moss creeping along the inner joint of an exposed side. */
export function mossSide(img: Img, side: 'w' | 'e', maskAllowed: (x: number, y: number) => boolean) {
  const at = side === 'w' ? (BW + 1) * SS : (DIM - BW - 1) * SS;
  bed(img, 'y', at, 3, 2.4, maskAllowed);
  clusterRun(img, 'y', at + 2 * SS, 5, 12 * SS, 601, SHADE, 0.85, maskAllowed);
  clusterRun(img, 'y', at + 8 * SS, 3, 8 * SS, 733, SHADE, 1, maskAllowed);
}
