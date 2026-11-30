import { DIM, Img, RGB, SS, T, down2, mix, smooth } from './img';
import { P } from './palette';
import { StoneBase, cloneStone } from './stone';
import { BW, mossSide, mossTop } from './moss';

/** `true` means that side or corner is exposed (no neighbour). */
export type Mask = { n: boolean; e: boolean; s: boolean; w: boolean; ne: boolean; se: boolean; sw: boolean; nw: boolean };

/** Godot terrain peering name -> neighbour bit. */
export const PEER_BITS: Record<string, number> = {
  top_side: 1, right_side: 2, bottom_side: 4, left_side: 8,
  top_right_corner: 16, bottom_right_corner: 32, bottom_left_corner: 64, top_left_corner: 128,
};

export const maskFromBits = (bits: number): Mask => ({
  n: !(bits & 1), e: !(bits & 2), s: !(bits & 4), w: !(bits & 8),
  ne: !(bits & 16), se: !(bits & 32), sw: !(bits & 64), nw: !(bits & 128),
});

/** A corner only counts when both adjacent sides do; that is what makes 47 masks. */
export const canonMask = (b: number) => {
  const n = b & 1, e = b & 2, s = b & 4, w = b & 8;
  if (!(n && e)) b &= ~16;
  if (!(e && s)) b &= ~32;
  if (!(s && w)) b &= ~64;
  if (!(w && n)) b &= ~128;
  return b;
};

const BAND = BW * SS;        // coping width on the 2x surface
// 64 px blocks with a half-block phase: 256 is four blocks, so the joint rhythm
// continues exactly across a tile boundary and no joint lands on the boundary itself.
const BLOCK = 64 * SS;
const PHASE = 32 * SS;
const JOINT = 2.2 * SS;

type Side = 'n' | 'e' | 's' | 'w';

function profile(p: number, side: Side): RGB {
  if (p < 1.9) return P.ink;
  if (side === 's') {
    // the underside takes the shadow, with one cool lake bounce just under the ink
    if (p < 3.4) return mix(P.deep, P.slateDeep, 0.3);
    if (p < 5.4) return mix(P.slateDeep, P.indigo, 0.5);
    if (p < 14) return mix(P.indigo, P.deep, (p - 5.4) / 8.6);
    if (p < 21) return mix(P.deep, P.slateDeep, (p - 14) / 7);
    if (p < 25) return P.deep;
    if (p < 27.6) return P.indigo;
    return P.ink;
  }
  if (p < 3.1) return mix(P.coolPale, P.coolEdge, 0.35);
  if (p < 4.6) return mix(P.slatePale, P.slate, (p - 3.1) / 1.5);
  if (p < 6.4) return mix(P.slate, P.slateDeep, (p - 4.6) / 1.8);
  if (p < 15) return mix(P.slateDeep, P.indigo, (p - 6.4) / 8.6);
  if (p < 16.6) return mix(P.deep, P.indigo, (p - 15) / 1.6);
  if (p < 21.5) return mix(P.slateDeep, P.indigo, (p - 16.6) / 4.9);
  if (p < 24.5) return mix(P.indigo, P.deep, (p - 21.5) / 3);
  if (p < 27.2) return P.deep;
  return P.ink;
}

/** Convex corners come free from the min-distance band; this is the mitre highlight. */
function applyCoping(img: Img, m: Mask) {
  const INF = 1e9;
  for (let y = 0; y < DIM; y++) for (let x = 0; x < DIM; x++) {
    const dN = m.n ? y : INF;
    const dS = m.s ? DIM - 1 - y : INF;
    const dW = m.w ? x : INF;
    const dE = m.e ? DIM - 1 - x : INF;
    const d = Math.min(dN, dS, dW, dE);
    if (d >= BAND + 12 * SS) continue;
    const di = (y * DIM + x) * 4;
    const p = d / SS;

    if (d < BAND) {
      const side: Side = d === dN ? 'n' : d === dS ? 's' : d === dW ? 'w' : 'e';
      let c = profile(p, side);
      // dressed block joints: a dark groove with a chiselled light on the far side
      if (p > 4.4 && p < 20) {
        const u = side === 'n' || side === 's' ? x : y;
        // Four blocks per tile, and the block index wraps with the tile: the tone,
        // the joint shift and the worn edge of a block that crosses the boundary are
        // the same on both sides of it. Without this the coping changes tone at the
        // tile edge and the join reads as a line along the whole band.
        const uu = (u + PHASE) % DIM;
        const blockIndex = Math.floor(uu / BLOCK);
        const hsh = (((blockIndex * 2654435761) >>> 0) % 1000) / 1000;
        // joints are not on a ruler: each one shifts and widens a little
        const shift = (hsh - 0.5) * 3 * SS;
        const k = (uu + shift) % BLOCK;
        const joint = (1.1 + hsh * 1.5) * SS;
        if (k < joint && p > 3.6 && p < 23) c = mix(c, P.ink, 0.55);
        else if (k < joint + SS && p > 3.6 && p < 23) c = mix(c, P.slatePale, 0.2);
        // each dressed block carries its own value and temperature, so the coping
        // reads as cut stone rather than an extruded metal rail
        const blockTone = 0.9 + 0.13 * hsh;
        const warm = (hsh - 0.5) * 0.06;
        c = [c[0] * (blockTone + warm), c[1] * blockTone, c[2] * (blockTone - warm)];
        // a worn top edge: the highlight thins and brightens along the run
        if (side !== 's' && p > 2.2 && p < 5.2) {
          const wear = 0.82 + 0.18 * Math.sin((u / DIM) * Math.PI * 2 * 5 + blockIndex * 1.7);
          c = mix(P.slatePale, c, wear);
        }
      }
      // fine stone grain, periodic in both axes so it continues across a tile edge
      if (p > 6 && p < 20) {
        const u = (x / DIM) * Math.PI * 2, v = (y / DIM) * Math.PI * 2;
        const g = 3.4 * Math.sin(u * 7 + v * 2) + 2.2 * Math.sin(v * 5 - u * 3 + 1.7);
        c = [c[0] + g, c[1] + g, c[2] + g];
      }
      const dim = side === 'n' ? 1 : side === 'w' || side === 'e' ? 0.62 : 0.35;
      if (p > 1.9 && p < 5.5) c = mix(P.slate, c, dim);
      // the dressed stone sits a step under the pale rim: the brightest thing on a
      // ground tile is the walkable edge, not the whole band
      if (p >= 4.6) c = [c[0] * 0.9, c[1] * 0.9, c[2] * 0.9];
      img.d[di] = c[0]; img.d[di + 1] = c[1]; img.d[di + 2] = c[2]; img.d[di + 3] = 255;
      continue;
    }

    // seated shadow just inside the coping, so the body sits behind the edge
    const f = 1 - (d - BAND) / (12 * SS);
    const k = 1 - 0.34 * smooth(f);
    img.d[di] *= k; img.d[di + 1] *= k; img.d[di + 2] *= k;
  }
}

/**
 * A concave corner is both sides solid and the diagonal empty, so this tile carries no
 * coping of its own: the two neighbours' bands stop at its edges. A soft pocket in the
 * corner joins them and keeps the inside of the turn reading as a recess instead of a
 * pair of cut-off beams.
 */
function concavePockets(img: Img, m: Mask) {
  const R = 40 * SS;
  const corner = (cx: number, cy: number, dx: number, dy: number) => {
    for (let y = 0; y < Math.min(DIM, R); y++) for (let x = 0; x < Math.min(DIM, R); x++) {
      const px = dx > 0 ? x : DIM - 1 - x;
      const py = dy > 0 ? y : DIM - 1 - y;
      const r = Math.hypot(x, y);
      if (r > R) continue;
      const a = Math.pow(1 - r / R, 1.25) * 0.55;
      const di = (py * DIM + px) * 4;
      img.d[di] *= 1 - a; img.d[di + 1] *= 1 - a; img.d[di + 2] *= 1 - a;
    }
  };
  if (!m.n && !m.w && m.nw) corner(0, 0, 1, 1);
  if (!m.n && !m.e && m.ne) corner(T, 0, -1, 1);
  if (!m.s && !m.w && m.sw) corner(0, T, 1, -1);
  if (!m.s && !m.e && m.se) corner(T, T, -1, -1);
}

/**
 * The outer silhouette: two pixels of near-black ink along every exposed edge and
 * nothing beyond it. Drawing this last is what removes the bright speckle that the
 * old set left along the tile outline.
 */
function strokeInk(img: Img, m: Mask) {
  const k = 2 * SS;
  for (let i = 0; i < k; i++) {
    for (let x = 0; x < DIM; x++) {
      if (m.n) { const di = (i * DIM + x) * 4; img.d[di] = P.ink[0]; img.d[di + 1] = P.ink[1]; img.d[di + 2] = P.ink[2]; }
      if (m.s) { const di = ((DIM - 1 - i) * DIM + x) * 4; img.d[di] = P.ink[0]; img.d[di + 1] = P.ink[1]; img.d[di + 2] = P.ink[2]; }
    }
    for (let y = 0; y < DIM; y++) {
      if (m.w) { const di = (y * DIM + i) * 4; img.d[di] = P.ink[0]; img.d[di + 1] = P.ink[1]; img.d[di + 2] = P.ink[2]; }
      if (m.e) { const di = (y * DIM + DIM - 1 - i) * 4; img.d[di] = P.ink[0]; img.d[di + 1] = P.ink[1]; img.d[di + 2] = P.ink[2]; }
    }
  }
}

export function renderTile(m: Mask, base: StoneBase, variant = 0): Img {
  const img = cloneStone(base);
  applyCoping(img, m);
  concavePockets(img, m);

  // keep moss out of the mitred corner and off the side copings
  const clearOfSides = (x: number, y: number) =>
    !(m.w && x < BAND) && !(m.e && x >= DIM - BAND);
  if (m.n) mossTop(img, clearOfSides, variant);
  if (m.w) mossSide(img, 'w', (x, y) => !(m.n && y < BAND) && !(m.s && y >= DIM - BAND) && x >= BAND);
  if (m.e) mossSide(img, 'e', (x, y) => !(m.n && y < BAND) && !(m.s && y >= DIM - BAND) && x < DIM - BAND);

  strokeInk(img, m);
  return down2(img);
}
