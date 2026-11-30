/**
 * Tessera: the Blue Biome ground as one plate of slate, cut flush.
 *
 * This is a different idea from the reference atlas, not a repaint of it. The floor is
 * one continuous slab broken into four large plates per tile, butted flush: no mortar
 * gutter, no cobbles, no kerb, no moss, no blossoms. Plates are cut close enough that
 * their joint only exists where the stone actually parts, so a run reads as fitted
 * stone rather than a cracked sheet. The only modelling is a one-pixel joint with a lit
 * chisel edge on its down-light side, over whole-plate values that group into regions.
 *
 * A platform edge is a cut face: two pixels of ink, a chipped cool lip, the slab seen in
 * section, and a shadow that seats the body behind the edge.
 *
 * Every body pixel is a function of position with period 256 in both axes, so two solid
 * tiles meet on a pixel that is exactly what the material would do one pixel further in.
 */
import { RGB, Img, mulberry32, newImg } from './img';
import type { Mask } from './tiles';

export const TILE = 256;

/** The cut face at an exposed edge, in px. */
export const INK_W = 2;
export const LIP_W = 6;
export const SEC_W = 15;
export const LINE_W = 17;
export const SHADE_W = 21;

/**
 * Body ramp: the documented anchors with one half-step between each, so every value in
 * the set is a palette anchor or an exact midpoint of two of them.
 *   0 void, 1 deep, 3 indigo, 5 slate; 7 is the lit slate top of the body.
 */
export const RAMP: RGB[] = [
  [7, 21, 34],
  [16, 38, 61],
  [23, 48, 75],
  [30, 58, 90],
  [45, 78, 109],
  [61, 99, 128],
  [80, 120, 146],
  [99, 140, 164],
];

/** Walkable cool edge, and one lifted step of it for the chipped lip. */
export const LIP_A: RGB = [134, 191, 210];
export const LIP_B: RGB = [194, 229, 240];
/** Boundary ink: one step darker than the palette's terrain void. */
export const INK: RGB = [4, 9, 15];

/**
 * Everything is quantised to these eleven colours. The art is drawn at native
 * resolution and never resampled, so every delivered pixel is exactly one of them.
 */
export const PALETTE: RGB[] = [...RAMP, LIP_A, LIP_B, INK];

const N = TILE * TILE;
const mod = (v: number, n: number) => ((v % n) + n) % n;
/** Shortest signed distance on the 256 px torus. */
const wrapD = (d: number) => mod(d + TILE / 2, TILE) - TILE / 2;

const PLATES = 2;                 // 2 x 2 plates per tile: about 128 px each
const JITTER = 40;
const JOINT = 1.2;                // joint half-width, px
const BASE = 4;                   // the floor's value before drift and joints

/**
 * Plate values come from one broad field sampled at the plate's own seed, so whole
 * plates carry the variation and the floor groups into regions instead of speckling.
 * Neighbouring plates are usually the same step, never more than one apart.
 */
const toneAt = (x: number, y: number) => {
  const t = Math.sin((2 * Math.PI * x) / TILE + 0.4) + Math.sin((2 * Math.PI * y) / TILE + 2.1);
  return BASE + (t > 0.7 ? 1 : t < -0.9 ? -1 : 0);
};

const seeds: { x: number; y: number; tone: number }[] = [];
{
  const rnd = mulberry32(31);
  const step = TILE / PLATES;
  for (let gy = 0; gy < PLATES; gy++) for (let gx = 0; gx < PLATES; gx++) {
    const x = mod((gx + 0.5) * step + (rnd() - 0.5) * 2 * JITTER, TILE);
    const y = mod((gy + 0.5) * step + (rnd() - 0.5) * 2 * JITTER, TILE);
    seeds.push({ x, y, tone: toneAt(x, y) });
  }
}

/**
 * The joint is open most of the way and shuts in diagonal runs, so plates butt where
 * the stone is sound and part where it is not. Position-only, period 256.
 */
const jointOpen = (x: number, y: number) =>
  Math.sin((2 * Math.PI * (x - y)) / TILE + 0.9) > -0.75;

const BODY = new Int8Array(N);

export function buildBody(): { openShare: number } {
  const nearest = new Int8Array(N);
  const first = new Float32Array(N);
  const second = new Float32Array(N);
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    let d1 = 1e9, d2 = 1e9, tone = BASE;
    for (const s of seeds) {
      const d = Math.hypot(wrapD(x - s.x), wrapD(y - s.y));
      if (d < d1) { d2 = d1; d1 = d; tone = s.tone; }
      else if (d < d2) d2 = d;
    }
    const i = y * TILE + x;
    first[i] = d1;
    second[i] = d2;
    nearest[i] = tone;
    BODY[i] = nearest[i];
  }

  // Chisel scars: the only detail inside a plate. Straight, short, sparse, and wrapped
  // so a scar that runs off the right border finishes at x = 0 of the next tile.
  const rnd = mulberry32(977);
  const angles = [0.34, 1.05, 1.93, 2.62];
  for (let k = 0; k < 2; k++) {
    const x0 = Math.floor(rnd() * TILE), y0 = Math.floor(rnd() * TILE);
    const a = angles[Math.floor(rnd() * angles.length)];
    const len = 16 + Math.floor(rnd() * 16);
    for (let t = 0; t < len; t++) {
      const px = x0 + Math.round(Math.cos(a) * t);
      const py = y0 + Math.round(Math.sin(a) * t);
      const i = mod(py, TILE) * TILE + mod(px, TILE);
      BODY[i] = Math.max(0, nearest[i] - 1);
    }
  }

  // The joint exists only where the gate says the stone has parted. Where it is shut,
  // the two plates read as one face, which is what stops the floor looking like cracked
  // ice. The lit chisel edge follows the drawn joint, never the candidate line.
  const joint = new Uint8Array(N);
  let open = 0;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = y * TILE + x;
    if (second[i] - first[i] < JOINT * 2 && jointOpen(x, y)) {
      joint[i] = 1; BODY[i] = 1; open++;
    }
  }
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const i = y * TILE + x;
    if (!joint[i]) continue;
    const j = mod(y + 1, TILE) * TILE + mod(x + 1, TILE);
    if (!joint[j]) BODY[j] = nearest[j] + 1;
  }

  return { openShare: open / N };
}

/** The ground body is a pure function of position; period is exactly 256 px. */
export function bodyLevel(x: number, y: number): number {
  return BODY[mod(y, TILE) * TILE + mod(x, TILE)];
}

type Side = 'n' | 'e' | 's' | 'w';

/** The cut face at distance `d` from an exposed side. `null` means: body. */
function cutFace(d: number, side: Side, u: number, level: number): RGB | null {
  if (d < LIP_W) {
    // The underside has no bright lip: it is an undercut, so it reads as mass above the
    // dark rather than as a second walkable edge.
    if (side === 's') return d < 3 ? RAMP[2] : RAMP[1];
    const pale = 2 + ((u >> 3) & 1 ? 1 : 0);
    return d < pale ? LIP_B : LIP_A;
  }
  if (d < SEC_W) {
    // The slab seen in section. The plate's own value continues into it, dropped three
    // steps and cut with 4 px saw grooves: the same stone, cut, rather than a moulding.
    const g = (u >> 2) & 1;
    const lvl = Math.max(0, level - 3 + g);
    return RAMP[lvl];
  }
  if (d < LINE_W) return RAMP[1];
  return null;
}

/** Two pixels of ink along every exposed side and nothing beyond it. */
function strokeInk(img: Img, m: Mask) {
  for (let i = 0; i < INK_W; i++) {
    for (let x = 0; x < TILE; x++) {
      if (m.n) { const di = (i * TILE + x) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
      if (m.s) { const di = ((TILE - 1 - i) * TILE + x) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
    }
    for (let y = 0; y < TILE; y++) {
      if (m.w) { const di = (y * TILE + i) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
      if (m.e) { const di = (y * TILE + TILE - 1 - i) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
    }
  }
}

export function renderTesseraTile(m: Mask): Img {
  const img = newImg(TILE, TILE, [0, 0, 0, 255]);
  const INF = 1e9;
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const dn = m.n ? y : INF, ds = m.s ? TILE - 1 - y : INF;
    const dw = m.w ? x : INF, de = m.e ? TILE - 1 - x : INF;
    const d = Math.min(dn, ds, dw, de);

    let level = bodyLevel(x, y);
    if (d < SHADE_W) level--;                       // seated behind the cut
    let col: RGB | null = null;
    if (d < INF) {
      const side: Side = d === dn ? 'n' : d === ds ? 's' : d === dw ? 'w' : 'e';
      col = cutFace(d, side, side === 'n' || side === 's' ? x : y, level);
    }
    if (!col) col = RAMP[Math.max(0, level)];

    const i = (y * TILE + x) * 4;
    img.d[i] = col[0]; img.d[i + 1] = col[1]; img.d[i + 2] = col[2]; img.d[i + 3] = 255;
  }
  strokeInk(img, m);
  return img;
}
