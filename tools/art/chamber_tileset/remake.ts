/**
 * CotFW stone tileset, remade.
 *
 * The set in the chamber today is one 679x721 painting of a framed slab, sliced into nine
 * 256 px cells and stamped by the level as a 3x3 block. Because the painting is 89 px
 * narrower than the block and its frame is inset, the nine slices do not join: rails stop
 * mid-run, cobbles bleed past a frame, and the cornice is 675 px wide inside a 768 px run,
 * so every third tile leaves a 93 px hole in the valance.
 *
 * This rebuilds the same fifteen cells as an actual tileset: every cell is a valid tile on
 * its own, every band is keyed to the world grid (panel joints at multiples of 128, hedge
 * clumps on a 32 px period, corbels at cell centres), and the stone bed is a period-256
 * function, so any arrangement of cells joins without a seam.
 *
 * Vocabulary kept from the chamber: olive growth spilling over a panelled brass rail, cast
 * corner plates, a quarter-round brace sweeping out of each top corner, cold cobbles with
 * moss and ferns, and an arcade of leaf garlands with brass corbels under the lip.
 */
import { Img, newImg, save, hash } from '../blue_ground_tileset/img';

export const T = 256;
export const AW = 1024;
export const AH = 1600;

type RGB = [number, number, number];

const ink: RGB = [5, 4, 3];

// cold cobbles: bed, six faces, catch light
const st0: RGB = [16, 14, 11];
const st1: RGB = [22, 19, 15];
const st2: RGB = [30, 26, 21];
const st3: RGB = [39, 34, 27];
const st4: RGB = [50, 44, 35];
const st5: RGB = [64, 56, 45];
const st6: RGB = [84, 74, 59];
const st7: RGB = [104, 92, 74];

// brass: walnut shadow, six faces, one pale glint
const br0: RGB = [20, 13, 7];
const br1: RGB = [38, 26, 11];
const br2: RGB = [62, 43, 17];
const br3: RGB = [92, 65, 25];
const br4: RGB = [129, 94, 38];
const br5: RGB = [172, 130, 58];
const br6: RGB = [212, 174, 100];
const br7: RGB = [246, 222, 166];

// olive growth, pushed just green enough to separate from the brass
const gr0: RGB = [20, 24, 7];
const gr1: RGB = [33, 40, 9];
const gr2: RGB = [50, 62, 13];
const gr3: RGB = [64, 94, 22];
const gr4: RGB = [82, 118, 32];
const gr5: RGB = [110, 148, 54];
const gr6: RGB = [136, 166, 82];

// moss, colder and darker than the hedge
const ms0: RGB = [24, 31, 11];
const ms1: RGB = [40, 51, 16];

export const PALETTE: RGB[] = [
  ink, st0, st1, st2, st3, st4, st5, st6, st7,
  br0, br1, br2, br3, br4, br5, br6, br7,
  gr0, gr1, gr2, gr3, gr4, gr5, gr6,
  ms0, ms1,
];

const IX = new Map<string, number>(PALETTE.map((c, i) => [c.join(','), i]));
const ci = (x: RGB): number => {
  const i = IX.get(x.join(','));
  if (i === undefined) throw new Error(`off palette: ${x.join(',')}`);
  return i;
};

const K = {
  ink: ci(ink),
  st0: ci(st0), st1: ci(st1), st2: ci(st2), st3: ci(st3), st4: ci(st4),
  st5: ci(st5), st6: ci(st6), st7: ci(st7),
  br0: ci(br0), br1: ci(br1), br2: ci(br2), br3: ci(br3), br4: ci(br4),
  br5: ci(br5), br6: ci(br6), br7: ci(br7),
  gr0: ci(gr0), gr1: ci(gr1), gr2: ci(gr2), gr3: ci(gr3), gr4: ci(gr4),
  gr5: ci(gr5), gr6: ci(gr6),
  ms0: ci(ms0), ms1: ci(ms1),
};

/** Palette indices the grass mask covers: every growth tone, so the two cannot drift. */
export const GROWTH_IDS = new Set([K.gr0, K.gr1, K.gr2, K.gr3, K.gr4, K.gr5, K.gr6]);

/* ------------------------------------------------------------------- canvas */

export type Sheet = { img: Img; mask: Uint8Array };

export function sheet(): Sheet {
  return { img: newImg(AW, AH, [0, 0, 0, 0]), mask: new Uint8Array(AW * AH) };
}

let growth = false;
let S: Sheet;

function px(x: number, y: number, k: number, wrap = false) {
  x |= 0; y |= 0;
  if (x < 0 || y < 0 || x >= T || y >= T) {
    if (!wrap) return;
    x = ((x % T) + T) % T;
    y = ((y % T) + T) % T;
  }
  const i = (y * T + x) * 4;
  const p = PALETTE[k];
  S.img.d[i] = p[0]; S.img.d[i + 1] = p[1]; S.img.d[i + 2] = p[2]; S.img.d[i + 3] = 255;
  S.mask[i / 4] = growth ? 255 : 0;
}

function get(x: number, y: number): number {
  if (x < 0 || y < 0 || x >= T || y >= T) return -1;
  return ((y * T + x) * 4);
}

function rect(x0: number, y0: number, w: number, h: number, k: number) {
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) px(x, y, k);
}

function lineTo(x0: number, y0: number, x1: number, y1: number, k: number) {
  x0 = Math.round(x0); y0 = Math.round(y0); x1 = Math.round(x1); y1 = Math.round(y1);
  const dx = Math.abs(x1 - x0), dy = Math.abs(y1 - y0);
  const sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx - dy;
  for (let guard = 0; guard < 4096; guard++) {
    px(x0, y0, k, true);
    if (x0 === x1 && y0 === y1) break;
    const e2 = 2 * err;
    if (e2 > -dy) { err -= dy; x0 += sx; }
    if (e2 < dx) { err += dx; y0 += sy; }
  }
}

/** Half-plane fill of a convex polygon. */
function poly(pts: [number, number][], k: number) {
  let minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
  for (const [x, y] of pts) {
    minX = Math.min(minX, x); maxX = Math.max(maxX, x);
    minY = Math.min(minY, y); maxY = Math.max(maxY, y);
  }
  for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++)
    for (let x = Math.floor(minX); x <= Math.ceil(maxX); x++) {
      let inside = true;
      for (let i = 0; i < pts.length; i++) {
        const [ax, ay] = pts[i];
        const [bx, by] = pts[(i + 1) % pts.length];
        if ((bx - ax) * (y - ay) - (by - ay) * (x - ax) < -0.4) { inside = false; break; }
      }
      if (inside) px(x, y, k, true);
    }
}

/* -------------------------------------------------------------- stone field */

/**
 * Cobbles as stacked, irregular rounded stones on a jittered 8x8 lattice with a second,
 * smaller set in the gaps. Every stone is a 10-gon with a lit upper rim, an occluded lower
 * rim and a short catch light, so the bed reads as stone rather than as a pattern. The
 * whole bed is a function of position with period 256 in both axes.
 */
function stone(cx: number, cy: number, r: number, seed: number): [number, number][] {
  const n = 7 + Math.floor(hash(seed, 0, 3) * 2);
  const rot = hash(seed, 1, 5) * Math.PI;
  const squash = 0.7 + hash(seed, 2, 7) * 0.24;
  const pts: [number, number][] = [];
  for (let i = 0; i < n; i++) {
    const a = rot + (i / n) * Math.PI * 2;
    const rr = r * (0.78 + hash(seed, i, 11) * 0.3);
    pts.push([cx + Math.cos(a) * rr, cy + Math.sin(a) * rr * squash]);
  }
  return pts;
}

function drawStone(cx: number, cy: number, r: number, seed: number) {
  const pts = stone(cx, cy, r, seed);
  // slow tone band so patches of the floor are damper than others
  const band = hash(Math.floor(((cx + 256) % 256) / 96), Math.floor(((cy + 256) % 256) / 96), 300);
  const baseK = band < 0.34 ? K.st3 : band < 0.74 ? K.st4 : K.st5;
  const litK = baseK === K.st5 ? K.st6 : K.st6;
  const darkK = baseK === K.st3 ? K.st2 : K.st3;

  // the joint first: every stone sits in a dark bed, which is what makes cobbles read
  for (let i = 0; i < pts.length; i++) {
    const [ax, ay] = pts[i];
    const [bx, by] = pts[(i + 1) % pts.length];
    lineTo(ax, ay, bx, by, K.st0);
  }
  poly(pts, baseK);

  // bevel: lit on the upper-left run, occluded on the lower-right
  let topmost = 0;
  for (let i = 0; i < pts.length; i++) {
    const [ax, ay] = pts[i];
    const [bx, by] = pts[(i + 1) % pts.length];
    const nx = by - ay, ny = -(bx - ax);
    const mx = (ax + bx) / 2, my = (ay + by) / 2;
    const outward = (mx - cx) * nx + (my - cy) * ny > 0 ? 1 : -1;
    const light = -ny * outward * 0.9 - nx * outward * 0.6;
    if (light > 0.15) {
      lineTo(ax, ay, bx, by, litK);
      lineTo(ax - nx * 0.6, ay - ny * 0.6, bx - nx * 0.6, by - ny * 0.6, litK);
    } else if (light < -0.15) {
      lineTo(ax + 1, ay + 1, bx + 1, by + 1, darkK);
    }
    if (ay < (pts[topmost]?.[1] ?? 0)) topmost = i;
  }

  // catch light: one short bright run on the top of the stone
  if (hash(seed, 3, 13) < 0.62) {
    const i = topmost;
    const [ax, ay] = pts[i];
    const [bx, by] = pts[(i + 1) % pts.length];
    let x0 = ax + (bx - ax) * 0.2, y0 = ay + (by - ay) * 0.2;
    let x1 = ax + (bx - ax) * 0.85, y1 = ay + (by - ay) * 0.85;
    lineTo(x0, y0, x1, y1, K.st7);
  }

  // interior mottle, so no stone is a flat fill
  for (let i = 0; i < 7; i++) {
    const a = hash(seed, i, 17) * Math.PI * 2;
    const d = hash(seed, i, 19) * r * 0.7;
    const x = Math.round(cx + Math.cos(a) * d), y = Math.round(cy + Math.sin(a) * d * 0.8);
    if (hash(seed, i, 23) < 0.55) px(x, y, darkK); else px(x, y, litK);
  }
  // a fracture on a few stones
  if (hash(seed, 4, 29) < 0.2) {
    const a = hash(seed, 5, 31) * Math.PI * 2;
    const len = r * (0.5 + hash(seed, 6, 37) * 0.4);
    lineTo(cx - Math.cos(a) * len * 0.3, cy - Math.sin(a) * len * 0.4,
           cx + Math.cos(a) * len * 0.7, cy + Math.sin(a) * len * 0.5, K.st1);
  }
}

function drawField() {
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) px(x, y, K.st1, true);
  // silt and old moss in the bed
  for (let i = 0; i < 40; i++) {
    const x = hash(i, 1, 41) * T, y = hash(i, 2, 43) * T;
    const rx = 2 + hash(i, 3, 47) * 4, ry = 1.5 + hash(i, 4, 53) * 3;
    for (let yy = -ry; yy <= ry; yy++) for (let xx = -rx; xx <= rx; xx++)
      if ((xx / rx) ** 2 + (yy / ry) ** 2 <= 1) px(x + xx, y + yy, hash(i, 5, 59) < 0.7 ? K.st0 : K.ms0, true);
  }
  // large cobbles
  for (let j = 0; j < 8; j++) for (let i = 0; i < 8; i++) {
    const ox = (j % 2 ? 16 : 0);
    const cx = i * 32 + ox + (hash(i, j, 61) - 0.5) * 8;
    const cy = j * 32 + (hash(j, i, 67) - 0.5) * 8;
    drawStone(cx, cy, 15.5 + hash(i, j, 71) * 4.5, (i % 8) * 31 + (j % 8) * 97);
  }
  // a few smaller stones wedged into the widest joints
  for (let j = 0; j < 8; j++) for (let i = 0; i < 8; i++) {
    if (hash(i, j, 73) < 0.8) continue;
    const cx = i * 32 + 16 + (hash(i, j, 79) - 0.5) * 7;
    const cy = j * 32 + 16 + (hash(j, i, 83) - 0.5) * 7;
    drawStone(cx, cy, 6.5 + hash(i, j, 89) * 3, 700 + (i % 8) * 23 + (j % 8) * 71);
  }
  // moss creeping out of the joints
  for (let i = 0; i < 18; i++) {
    const x = hash(i, 6, 97) * T, y = hash(i, 7, 101) * T;
    const n = 3 + Math.floor(hash(i, 8, 103) * 4);
    for (let k = 0; k < n; k++) {
      const a = hash(i, k, 107) * Math.PI * 2;
      const rx = Math.cos(a) * 4, ry = Math.sin(a) * 4;
      for (let yy = -1; yy <= 1; yy++) for (let xx = -1; xx <= 1; xx++)
        if (xx * xx + yy * yy <= 2) px(x + rx + xx, y + ry + yy, hash(i, k, 109) < 0.5 ? K.ms0 : K.ms1, true);
    }
  }
  // ferns rooted in the stone
  fern(64, 82, 16, 211);
  fern(182, 148, 15, 223);
  fern(96, 214, 14, 227);
}

/* --------------------------------------------------------------------- fern */

function fern(cx: number, cy: number, size: number, seed: number) {
  growth = true;
  const n = 6 + Math.floor(hash(seed, 1, 233) * 3);
  for (let y = -1; y <= 1; y++) for (let x = -1; x <= 1; x++) px(cx + x, cy + y, K.gr1);
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2 + hash(seed, i, 239) * 0.5;
    const len = size * (0.75 + hash(seed, i, 241) * 0.45);
    const curl = (i % 2 ? 1 : -1) * (0.05 + hash(seed, i, 243) * 0.04);
    let x = cx, y = cy;
    let ang = a;
    for (let s = 1; s <= len; s++) {
      ang += curl;
      x += Math.cos(ang); y += Math.sin(ang);
      const k = s > len * 0.78 ? K.gr5 : s > len * 0.45 ? K.gr4 : K.gr3;
      px(Math.round(x), Math.round(y), k);
      // leaflets alternate sides and point forward, so a frond reads as a frond
      if (s > 3 && s % 2 === 1) {
        const side = s % 4 === 1 ? 1 : -1;
        const lx = -Math.sin(ang) * side, ly = Math.cos(ang) * side;
        px(Math.round(x + lx), Math.round(y + ly), K.gr3);
        if (s % 6 === 1) px(Math.round(x + lx * 1.9), Math.round(y + ly * 1.9), K.gr2);
      }
    }
    px(Math.round(x), Math.round(y), K.gr6);
  }
  growth = false;
}

/* --------------------------------------------------------------------- rail */

type Dir = 'top' | 'left' | 'right' | 'bottom';

/**
 * One fascia casting, keyed to the world grid: 22 px deep, panelled on a 128 px module
 * with a cast boss on every joint and rivets on a 32 px rhythm. `dir` changes which side
 * carries the arris light, so top and side runs read as the same casting at different
 * angles to the light.
 */
function rail(along: Dir, at: number, depth = 32) {
  const horizontal = along === 'top' || along === 'bottom';
  const inward = along === 'top' || along === 'left' ? 1 : -1;
  const put = (u: number, d: number, k: number) => {
    if (horizontal) px(u, at + inward * d, k, true);
    else px(at + inward * d, u, k, true);
  };
  const arris = along === 'top' ? K.br7 : along === 'left' ? K.br6 : K.br5;
  // two beads and a groove, read as a casting rather than a flat strap
  // a 32 px casting: an arris roll, two beads split by grooves, then an undercut. The
  // frame is meant to reach the shipped stand line at 57 px into the cell.
  const base = [
    K.ink, arris, arris, K.br6, K.br4, K.br3,
    K.br5, K.br5, K.br6, K.br4, K.br3,
    K.br2, K.br1, K.br1,
    K.br4, K.br5, K.br6, K.br4, K.br3,
    K.br2, K.br1, K.br1,
    K.br3, K.br4, K.br4, K.br3, K.br2,
    K.br1, K.br0, K.br0,
  ];
  // the underside catches no light, so its profile is the same shape one step darker
  const map = along === 'bottom'
    ? (k: number) =>
        k === K.br7 ? K.br5 : k === K.br6 ? K.br4 : k === K.br5 ? K.br3
        : k === K.br4 ? K.br3 : k === K.br3 ? K.br2 : k
    : (k: number) => k;

  // the profile is the depth: a shorter array would leave a line of stone inside the
  // casting, which reads as a wooden plank rather than brass
  const D = Math.min(depth, base.length);
  for (let d = 0; d < D; d++)
    for (let u = 0; u < T; u++) put(u, d, map(base[d]));
  // contact shadow on the stone
  for (let u = 0; u < T; u++) put(u, D, K.ink);
  for (let u = 0; u < T; u++) put(u, D + 1, K.st0);

  // joints on the 128 module: continue across tiles and mirror exactly
  for (const j of [0, 128]) {
    for (let d = 0; d <= D; d++) {
      put(j, d, K.ink);
      put(j + 1, d, K.br2);
      if (d > 2 && d < D - 2) put(j + 2, d, K.br1);
    }
  }
  // rivets down the middle of the casting, where the hedge does not cover them
  const mid = Math.floor(D * 0.62);
  for (let u = 16; u < T; u += 32) {
    if (u === 128) continue;
    put(u, mid - 2, K.br6); put(u + 1, mid - 2, K.br6);
    put(u, mid - 1, K.br5); put(u + 1, mid - 1, K.br5);
    put(u, mid, K.br2); put(u + 1, mid, K.br2);
  }
}

/** A cast plate over a joint. */
function boss(cx: number, cy: number, half = 17) {
  rect(cx - half, cy - half, half * 2 + 1, half * 2 + 1, K.br1);
  rect(cx - half + 1, cy - half, half * 2 - 1, half * 2, K.br3);
  rect(cx - half + 1, cy - half, half * 2 - 1, 2, K.br6);
  rect(cx - half + 1, cy - half, 2, half * 2 - 1, K.br5);
  rect(cx + half - 2, cy - half + 2, 2, half * 2 - 3, K.br1);
  rect(cx - half + 2, cy + half - 2, half * 2 - 3, 2, K.br1);
  const s = half - 7;
  for (let i = -s; i <= s; i++) {
    px(cx + i, cy - s, K.br2); px(cx + i, cy + s + 1, K.br1);
    px(cx - s, cy + i, K.br2); px(cx + s + 1, cy + i, K.br1);
  }
  for (let i = -s + 1; i <= s - 1; i++) px(cx + i, cy - s + 1, K.br4);
  rect(cx - 3, cy - 3, 7, 7, K.br4);
  rect(cx - 3, cy - 3, 7, 1, K.br6);
  px(cx - 3, cy - 2, K.br6); px(cx - 3, cy - 1, K.br6);
  px(cx + 2, cy + 2, K.br3); px(cx + 2, cy + 1, K.br3);
  rect(cx - 1, cy - 1, 3, 3, K.br5);
}

/* ------------------------------------------------------------------- foliage */

/**
 * Growth is built as a mask of leaf mass, then shaded once. Drawing the clumps as one
 * union and outlining the union - rather than outlining every clump - is what makes it
 * read as a hedge instead of a row of eggs.
 */
const MASS = new Uint8Array(T * T);
type Clump = { x: number; y: number; rx: number; ry: number; rot: number };
const CLUMPS: Clump[] = [];

function massEllipse(
  cx: number, cy: number, rx: number, ry: number, rot = 0,
  wrapX = false, wrapY = false,
) {
  const ca = Math.cos(rot), sa = Math.sin(rot);
  const R = Math.max(rx, ry) + 1;
  for (let y = Math.floor(cy - R); y <= Math.ceil(cy + R); y++)
    for (let x = Math.floor(cx - R); x <= Math.ceil(cx + R); x++) {
      const dx = x - cx, dy = y - cy;
      const u = (dx * ca + dy * sa) / rx, v = (-dx * sa + dy * ca) / ry;
      if (u * u + v * v > 1) continue;
      let xx = x, yy = y;
      if (xx < 0 || xx >= T) { if (!wrapX) continue; xx = ((xx % T) + T) % T; }
      if (yy < 0 || yy >= T) { if (!wrapY) continue; yy = ((yy % T) + T) % T; }
      MASS[yy * T + xx] = 1;
    }
}

type Band = 'top' | 'left' | 'right' | 'bottom';

/**
 * A band of clumps along one lip, generated in band space (u along the edge, d across it)
 * and mapped to the tile. The top band spills over the outer lip; side bands sit inside
 * it; bottom bands hang under it.
 */
function leafBand(dir: Band, lip: number, thick: number, start = 2) {
  const map = (u: number, d: number): [number, number] =>
    dir === 'top' ? [u, lip + d]
    : dir === 'bottom' ? [u, lip - d]
    : dir === 'left' ? [lip + d, u]
    : [lip - d, u];
  const sign = dir === 'top' ? -1 : 1;
  const d0 = sign < 0 ? -thick + start : start;

  const vertical = dir === 'left' || dir === 'right';
  // Three strata spanning the band, on a step that divides 256 and with the hash keyed to
  // the index modulo the count, so the band is exactly 256-periodic and a run of cells
  // joins without a cliff at the seam.
  const fr = [0.26, 0.56, 0.84];
  const step = 32;
  const count = T / step;
  for (let s = 0; s < fr.length; s++) {
    const baseD = d0 + thick * fr[s];
    for (let i = 0; i < count; i++) {
      const j = (i + s * 3) % count;
      // phase the clumps off the seam: a clump centred on x=0 puts its hard light/shadow
      // split exactly at the tile join, which shows as a vertical line every 256 px
      const u = i * step + 20 + (hash(j, s, 313) - 0.5) * 16;
      const wave = Math.sin((i / count) * Math.PI * 2 + s * 1.7) * thick * 0.22;
      const d = baseD + wave + (hash(j, s, 317) - 0.5) * thick * 0.3;
      const [x, y] = map(u, d);
      const rx = thick * 0.62 * (0.62 + hash(j, s, 319) * 0.95);
      const ry = thick * 0.34 * (0.66 + hash(j, s, 323) * 0.8);
      const rot = (hash(j, s, 331) - 0.5) * 0.7;
      massEllipse(x, y, vertical ? ry : rx, vertical ? rx : ry, rot, !vertical, vertical);
      CLUMPS.push({ x, y, rx: vertical ? ry : rx, ry: vertical ? rx : ry, rot });
      // a second lobe makes the clump read as leaves, not a ball
      const [x2, y2] = map(u + rx * 0.55, d - ry * 0.45);
      massEllipse(x2, y2, rx * 0.58, ry * 0.62,
                  (hash(j, s, 337) - 0.5) * 1.0, !vertical, vertical);
      // and a third, smaller, further out
      const [x3, y3] = map(u - rx * 0.6, d + ry * 0.55);
      massEllipse(x3, y3, rx * 0.42, ry * 0.5,
                  (hash(j, s, 347) - 0.5) * 1.2, !vertical, vertical);
    }
  }
  // tendrils reaching past the band, on a 64 px period
  for (let i = 0; i < 4; i++) {
    const u = 20 + i * 64 + hash(i, 41, 353) * 12;
    const [x, y] = map(u, d0 + thick * 1.15);
    const rx = thick * 0.42, ry = thick * 0.3;
    massEllipse(x, y, vertical ? ry : rx, vertical ? rx : ry, 0.3, !vertical, vertical);
  }

  // leaf blades standing out of the top band, eight to the tile so they repeat at 256
  if (dir === 'top') {
    for (let i = 0; i < 8; i++) {
      const u = 12 + i * 32 + (hash(i, 17, 151) - 0.5) * 12;
      const h = 8 + hash(i, 18, 157) * 14;
      const lean = (hash(i, 19, 163) - 0.5) * 6;
      for (let s = 0; s < h; s++) {
        const x = Math.round(u + (lean * s) / h);
        const y = Math.round(lip - thick * 0.55 - s);
        if (x >= 0 && x < T && y >= 0 && y < T) {
          MASS[y * T + x] = 1;
          if (x + 1 < T) MASS[y * T + x + 1] = 1;
        }
      }
    }
  }
}

/** Write only inside the leaf mass. */
function pxm(x: number, y: number, k: number) {
  const xi = Math.round(x), yi = Math.round(y);
  if (xi < 0 || yi < 0 || xi >= T || yi >= T) return;
  if (!MASS[yi * T + xi]) return;
  px(xi, yi, k);
}

/**
 * Shade the leaf mass. Each cushion of leaves is shaded on its own - a lit crown, a body
 * and a shadowed base - and the union is then given a silhouette. Per-cushion shading is
 * what gives the hedge clumps you can read; shading the union as one shape flattens it.
 */
function renderMass() {
  growth = true;

  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) if (MASS[y * T + x]) px(x, y, K.gr2);

  for (const c of CLUMPS) {
    // body
    const ca = Math.cos(c.rot), sa = Math.sin(c.rot);
    const light = -0.55 + (hash(Math.round(c.x), Math.round(c.y), 401) - 0.5) * 0.6;
    const rimAt = 0.7 + hash(Math.round(c.x), Math.round(c.y), 409) * 0.14;
    for (let y = Math.floor(c.y - c.ry - 2); y <= Math.ceil(c.y + c.ry + 2); y++)
      for (let x = Math.floor(c.x - c.rx - 2); x <= Math.ceil(c.x + c.rx + 2); x++) {
        const dx = x - c.x, dy = y - c.y;
        const u = (dx * ca + dy * sa) / c.rx, v = (-dx * sa + dy * ca) / c.ry;
        const d = u * u + v * v;
        if (d > 1) continue;
        if (d > rimAt) {
          // rim only, and each clump is lit from a slightly different angle
          const ang = Math.atan2(v, u);
          pxm(x, y, ang < light ? (d > 0.92 ? K.gr5 : K.gr4) : ang > 0.4 ? K.gr1 : K.gr2);
        }
      }
    // a bright crest on the very top of the cushion
    for (let a = -2.9; a <= -0.25; a += 0.06) {
      const u = Math.cos(a), v = Math.sin(a);
      const x = c.x + (u * ca - v * sa) * c.rx, y = c.y + (u * sa + v * ca) * c.ry;
      pxm(x, y, hash(Math.round(x), Math.round(y), 311) < 0.3 ? K.gr5 : K.gr3);
    }
    // and a hard shadow under it
    for (let a = 0.95; a <= 2.3; a += 0.05) {
      const u = Math.cos(a), v = Math.sin(a);
      const x = c.x + (u * ca - v * sa) * c.rx * 1.02, y = c.y + (u * sa + v * ca) * c.ry * 1.02;
      pxm(x, y, K.gr1);
      pxm(x, y + 1, K.gr0);
    }
  }

  // single leaves over the clumps: a pointed blade, lit at the tip, dark underneath.
  // This is what stops the union reading as a row of identical cushions.
  for (let gy = 4; gy < T - 3; gy += 11) for (let gx = 3; gx < T - 3; gx += 11) {
    const jx = gx + (hash(gx, gy, 421) - 0.5) * 7, jy = gy + (hash(gx, gy, 431) - 0.5) * 6;
    if (!MASS[Math.round(jy) * T + Math.round(jx)]) continue;
    if (hash(gx, gy, 433) < 0.45) continue;
    const len = 5 + hash(gx, gy, 439) * 5;
    const ang = -0.9 + hash(gx, gy, 443) * 1.8;
    const dx = Math.cos(ang), dy = Math.sin(ang);
    for (let t = 0; t < len; t++) {
      const x = Math.round(jx + dx * t), y = Math.round(jy + dy * t);
      pxm(x, y, t < len * 0.4 ? K.gr4 : K.gr3);
      pxm(x, y + 1, K.gr1);
      pxm(x, y + 2, K.gr0);
      if (t > 1 && t < len - 1) pxm(x + (dy > 0 ? 1 : -1), y, K.gr3);
    }
    pxm(jx + dx * len, jy + dy * len, K.gr5);
  }

  // silhouette: a lit crown, a dark base, and a mid side
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (!MASS[y * T + x]) continue;
    const up = y > 0 ? MASS[(y - 1) * T + x] : 0;
    const dn = y < T - 1 ? MASS[(y + 1) * T + x] : 0;
    const lf = x > 0 ? MASS[y * T + x - 1] : 0;
    const rt = x < T - 1 ? MASS[y * T + x + 1] : 0;
    if (!dn && !lf && !rt) { px(x, y, K.ink); S.mask[y * T + x] = 0; continue; }
    if (!dn) { px(x, y, hash(x, y, 397) < 0.5 ? K.gr1 : K.gr0); continue; }
    if (!up) { px(x, y, hash(x, y, 167) < 0.3 ? K.gr5 : K.gr4); continue; }
    if (!lf || !rt) { px(x, y, K.gr3); continue; }
  }
  growth = false;
}

function startMass() {
  MASS.fill(0);
  CLUMPS.length = 0;
}

/** A crest of growth over one lip. */
function crest(dir: Band, lip: number, thick: number, start = 2) {
  startMass();
  leafBand(dir, lip, thick, start);
  renderMass();
}

/** Two bands into one mass, so a corner shades and outlines as a single plant. */
function crest2(
  d1: Band, lip1: number, thick1: number, start1: number,
  d2: Band, lip2: number, thick2: number, start2: number,
) {
  startMass();
  leafBand(d1, lip1, thick1, start1);
  leafBand(d2, lip2, thick2, start2);
  renderMass();
}

/** A hanging drape of leaves below a lip. */
function garland(lipY: number, depth: number) {
  startMass();
  leafBand('bottom', lipY, depth);
  renderMass();
}

/** A brass corbel: capital, tapered shaft, diamond boss, spike. */
function corbel(cx: number, yTop: number, depth: number) {
  rect(cx - 11, yTop, 23, 2, K.br6);
  rect(cx - 11, yTop + 2, 23, 3, K.br4);
  rect(cx - 10, yTop + 5, 21, 1, K.br2);
  const shaft = Math.max(4, depth - 30);
  for (let d = 0; d < shaft; d++) {
    const w = Math.max(2, Math.round(7 - (d / shaft) * 4));
    for (let x = -w; x <= w; x++) {
      const k = x < -w + 2 ? K.br6 : x > w - 2 ? K.br1 : K.br4;
      px(cx + x, yTop + 6 + d, k);
    }
  }
  const by = yTop + 6 + shaft;
  rect(cx - 7, by, 15, 2, K.br5);
  rect(cx - 6, by + 2, 13, 3, K.br4);
  rect(cx - 6, by + 2, 13, 1, K.br6);
  for (let d = 0; d < 7; d++) {
    const w = d < 3 ? d + 2 : 8 - d;
    for (let x = -w; x <= w; x++) px(cx + x, by + 5 + d, Math.abs(x) === w ? K.br2 : x < 0 ? K.br5 : K.br3);
  }
  const sy = by + 12;
  for (let d = 0; d < Math.max(4, depth - (sy - yTop)); d++) {
    const w = Math.max(0, 3 - Math.floor(d / 4));
    for (let x = -w; x <= w; x++) px(cx + x, sy + d, x < 0 ? K.br6 : x > 0 ? K.br2 : K.br4);
  }
}

/** The quarter-round moulding sweeping out of a top corner. */
function brace(cx: number, cy: number, r: number, sx: number, sy: number) {
  for (let a = 0; a <= 90; a += 0.2) {
    const rad = (a * Math.PI) / 180;
    const ux = Math.cos(rad) * sx, uy = Math.sin(rad) * sy;
    const x = cx + ux * r, y = cy + uy * r;
    px(Math.round(x), Math.round(y), K.br6);
    px(Math.round(x + ux), Math.round(y + uy), K.br6);
    px(Math.round(x - ux), Math.round(y - uy), K.br4);
    px(Math.round(x - ux * 2), Math.round(y - uy * 2), K.br3);
    px(Math.round(x - ux * 3), Math.round(y - uy * 3), K.br1);
    px(Math.round(x + ux * 2), Math.round(y + uy * 2), K.br5);
    // cast shadow on the stone
    px(Math.round(x - ux * 6), Math.round(y - uy * 6), K.st0);
    px(Math.round(x - ux * 7), Math.round(y - uy * 7), K.st0);
  }
  // terminal blocks
  for (const [tx, ty] of [[cx + r * sx, cy], [cx, cy + r * sy]] as const) {
    rect(Math.round(tx) - 4, Math.round(ty) - 4, 9, 9, K.br4);
    rect(Math.round(tx) - 4, Math.round(ty) - 4, 9, 2, K.br6);
    rect(Math.round(tx) - 4, Math.round(ty) + 3, 9, 1, K.br2);
    px(Math.round(tx), Math.round(ty), K.br5);
  }
}

/* --------------------------------------------------------------------- tiles */

const TOP = 22;
const SIDE = 22;
const RIGHT = 234;

/**
 * Beyond a lip there is nothing: clear it rather than paint floor, so the hedge makes a
 * ragged transparent silhouette instead of a cobble shelf hanging over the void.
 */
function lipVoid(dir: 'top' | 'left' | 'right' | 'bottom', depth = 18) {
  const x = dir === 'left' ? 0 : dir === 'right' ? T - depth : 0;
  const y = dir === 'top' ? 0 : dir === 'bottom' ? T - depth : 0;
  const w = dir === 'left' || dir === 'right' ? depth : T;
  const h = dir === 'top' || dir === 'bottom' ? depth : T;
  for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) {
    const i = (yy * T + xx) * 4;
    S.img.d[i] = S.img.d[i + 1] = S.img.d[i + 2] = S.img.d[i + 3] = 0;
    S.mask[yy * T + xx] = 0;
  }
}

function tileTL() {
  drawField();
  lipVoid('top'); lipVoid('left');
  rail('top', TOP); rail('left', SIDE);
  boss(24, TOP + 14);
  brace(26, TOP + 26, 52, 1, 1);
  crest2('top', 10, 30, 8, 'left', 10, 30, 8);
}
function tileT() {
  drawField();
  lipVoid('top');
  rail('top', TOP);
  crest('top', 10, 30, 8);
}
function tileTR() {
  drawField();
  lipVoid('top'); lipVoid('right');
  rail('top', TOP); rail('right', RIGHT);
  boss(231, TOP + 14);
  brace(229, TOP + 26, 52, -1, 1);
  crest2('top', 10, 30, 8, 'right', 250, 30, 8);
}
function tileL() {
  drawField();
  lipVoid('left');
  rail('left', SIDE);
  crest('left', 10, 30, 8);
}
function tileM() {
  drawField();
}
function tileR() {
  drawField();
  lipVoid('right');
  rail('right', RIGHT);
  crest('right', 250, 30, 8);
}
function tileBL() {
  drawField();
  lipVoid('left'); lipVoid('bottom');
  rail('left', SIDE); rail('bottom', 212, 26);
  boss(24, 190);
  brace(26, 190, 44, 1, -1);
  crest('left', 10, 30, 8);
  garland(214, 34);
}
function tileB() {
  drawField();
  lipVoid('bottom');
  rail('bottom', 212, 26);
  garland(214, 38);
  corbel(128, 198, 54);
}
function tileBR() {
  drawField();
  lipVoid('right'); lipVoid('bottom');
  rail('right', RIGHT); rail('bottom', 212, 26);
  boss(231, 190);
  brace(229, 190, 44, -1, -1);
  crest('right', 250, 30, 8);
  garland(214, 34);
}
/** 3,0: a heavier fascia for a platform that should read deeper. */
function tileDeep() {
  drawField();
  rail('bottom', 168, 26);
  garland(170, 42);
  corbel(128, 148, 104);
}
/** 3,1: a heavy hanging ledge; corbels sit on the seam so runs join. */
function tileLedge() {
  rail('top', 4);
  garland(26, 36);
  corbel(0, 0, 84);
  corbel(256, 0, 84);
  corbel(128, 6, 72);
}
/** A band of leaves hanging from yTop down to yTop + depth. */
function hangFrom(yTop: number, depth: number) {
  startMass();
  leafBand('top', yTop + depth, depth, 0);
  renderMass();
}

/**
 * 0,3-2,3: three drapes, all full width, so any order tiles. They hang past y=142
 * because the shipped polygons for these cells reach that far down (56.9 .. 142.2):
 * the collision must sit inside the art, or the player stands on nothing.
 */
function tileDrape1() {
  rail('top', 2);
  hangFrom(24, 78);
  corbel(52, 0, 52);
  corbel(204, 0, 52);
}
function tileDrape2() {
  rail('top', 2);
  hangFrom(22, 80);
  corbel(0, 0, 54);
  corbel(256, 0, 54);
  corbel(128, 2, 60);
}
function tileDrape3() {
  rail('top', 2);
  hangFrom(26, 74);
  corbel(34, 0, 46);
  corbel(128, 0, 50);
  corbel(222, 0, 46);
}
/** 3,3: a single-cell platform. */
function tileSingle() {
  drawField();
  rail('top', 18); rail('left', 0); rail('right', 255); rail('bottom', 240);
  boss(20, 32); boss(235, 32); boss(20, 226); boss(235, 226);
  crest2('top', 18, 16, 6, 'left', 0, 26, 4);
  crest('right', 255, 26, 4);
  garland(242, 14);
}

const LAYOUT: [number, number, () => void][] = [
  [0, 0, tileTL], [1, 0, tileT], [2, 0, tileTR],
  [0, 1, tileL], [1, 1, tileM], [2, 1, tileR],
  [0, 2, tileBL], [1, 2, tileB], [2, 2, tileBR],
  [3, 0, tileDeep], [3, 1, tileLedge],
  [0, 3, tileDrape1], [1, 3, tileDrape2], [2, 3, tileDrape3],
  [3, 3, tileSingle],
  [1, 5, tileM],
];

export function build(): Sheet {
  const out = sheet();
  for (const [cx, cy, fn] of LAYOUT) {
    S = { img: newImg(T, T, [0, 0, 0, 0]), mask: new Uint8Array(T * T) };
    growth = false;
    fn();
    const base = cy * T * AW + cx * T;
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const si = (y * T + x) * 4;
      const di = (base + y * AW + x) * 4;
      out.img.d[di] = S.img.d[si];
      out.img.d[di + 1] = S.img.d[si + 1];
      out.img.d[di + 2] = S.img.d[si + 2];
      out.img.d[di + 3] = S.img.d[si + 3];
    }
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++)
      out.mask[base + y * AW + x] = S.mask[y * T + x];
  }
  return out;
}

export async function write(out: Sheet, atlasPath: string, maskPath: string) {
  await save(out.img, atlasPath);
  const m = newImg(AW, AH, [0, 0, 0, 0]);
  for (let i = 0; i < AW * AH; i++) {
    const v = out.mask[i];
    m.d[i * 4] = v; m.d[i * 4 + 1] = v; m.d[i * 4 + 2] = v; m.d[i * 4 + 3] = 255;
  }
  await save(m, maskPath);
}

if (import.meta.main) {
  const out = build();
  const dir = process.argv[2] ?? '.';
  await write(out, `${dir}/atlas.png`, `${dir}/mask.png`);
  console.log('wrote atlas.png and mask.png');
}
