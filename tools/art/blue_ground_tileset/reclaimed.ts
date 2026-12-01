/**
 * Reclaimed: the Blue Biome floor as the Chamber of the First Weave builds it.
 *
 * Rock, brass, growth. A dark bed of large fractured slabs, brass thread still running in
 * some of its joints, moss silted into others, small ferns rooted in the stone, and ferns
 * and moss spilling out of the pavement's lip. The edge is an aged bronze rail under a
 * cool worn rim: the loom's frame, still holding after the cave grew back over it.
 *
 * It frames each platform, because a frame is the chamber's structure; what it does not
 * copy is the reference atlas's pale dressed kerb, cobbled field and continuous fringe. The
 * rock is dark faceted bedrock, the brass is a dark rail with rivets and corner castings
 * plus veins in the joints, and the growth is
 * tufts of fern hanging from the lip and rooting in the field.
 *
 * Engineering, unchanged from the previous proposals:
 *   - the body is a pure function of position with period 256 in both axes, baked once;
 *   - every mask-keyed mark lives in the edge band, keyed to a distance from an exposed
 *     side, so a join between two solid tiles is body and nothing else;
 *   - edge decoration is a function of the along-edge coordinate with period 256, so a
 *     run of ledges continues across tile borders without a seam.
 */
import { RGB, Img, mulberry32, hash, newImg } from './img';
import type { Mask } from './tiles';

export const TILE = 256;
const N = TILE * TILE;
const mod = (v: number, n: number) => ((v % n) + n) % n;
const clamp = (v: number, lo: number, hi: number) => (v < lo ? lo : v > hi ? hi : v);
/** Shortest signed distance on the 256 px torus. */
const wrapD = (d: number) => mod(d + TILE / 2, TILE) - TILE / 2;

/* ------------------------------------------------------------------ palette */

/** Cool slate body: the documented anchors with a half-step between each. */
const R0: RGB = [7, 21, 34];
const R1: RGB = [16, 38, 61];
const R2: RGB = [23, 48, 75];
const R3: RGB = [30, 58, 90];
const R4: RGB = [45, 78, 109];
const R5: RGB = [61, 99, 128];
const R6: RGB = [80, 120, 146];

/** Brass, from walnut shadow up to lantern amber and one pale glint. */
const BR0: RGB = [26, 17, 11];
const BR1: RGB = [58, 38, 20];
const BR2: RGB = [104, 70, 31];
const BR3: RGB = [156, 110, 53];
const BR4: RGB = [204, 156, 88];
const BR5: RGB = [238, 200, 136];

/** Living growth: the biome's moss base, leaf accent, and a lit leaf. */
const G0: RGB = [22, 58, 52];
const G1: RGB = [47, 136, 120];
const G2: RGB = [113, 181, 106];
const G3: RGB = [154, 206, 132];

/** Blossom, used sparingly as natural punctuation. */
const PK0: RGB = [188, 86, 130];
const PK1: RGB = [231, 141, 180];
const PK2: RGB = [247, 182, 206];

/** Walkable cool edge. */
const RIM0: RGB = [134, 191, 210];

/** Lake cyan: the thread still lying in the rail's channel. */
const CY: RGB = [49, 198, 221];
/** Verdigris, in the recesses of the bronze. */
const VG: RGB = [62, 104, 88];

/** Silhouette ink. */
export const INK: RGB = [4, 9, 15];

/**
 * Everything is quantised to these colours and drawn at native resolution, so every
 * delivered pixel is exactly one of them. Order is load-bearing: the body is baked as
 * indices into this table.
 */
export const PALETTE: RGB[] = [
  R0, R1, R2, R3, R4, R5, R6,
  BR0, BR1, BR2, BR3, BR4, BR5,
  G0, G1, G2, G3,
  PK0, PK1, PK2,
  RIM0,
  CY, VG,
  INK,
];

/**
 * Indices into `PALETTE`, derived from it rather than copied beside it. The body is baked
 * as these indices, so a hand-written table that drifted from the palette's order would
 * silently repaint every tile; this cannot drift.
 */
const AT = new Map<RGB, number>(PALETTE.map((c, i) => [c, i]));
const ix = (c: RGB): number => {
  const i = AT.get(c);
  if (i === undefined) throw new Error(`colour is not in PALETTE: ${c.join(',')}`);
  return i;
};
const C = {
  r0: ix(R0), r1: ix(R1), r2: ix(R2), r3: ix(R3), r4: ix(R4), r5: ix(R5), r6: ix(R6),
  br0: ix(BR0), br1: ix(BR1), br2: ix(BR2), br3: ix(BR3), br4: ix(BR4), br5: ix(BR5),
  g0: ix(G0), g1: ix(G1), g2: ix(G2), g3: ix(G3),
  pk0: ix(PK0), pk1: ix(PK1), pk2: ix(PK2),
  rim0: ix(RIM0),
  cy: ix(CY), vg: ix(VG),
  ink: ix(INK),
} as const;

/** The one pixel writer. Every drawn mark goes through it, so alpha is never in question. */
function plot(img: Img, x: number, y: number, idx: number) {
  if (x < 0 || y < 0 || x >= img.w || y >= img.h) return;
  const i = (y * img.w + x) * 4;
  const c = PALETTE[idx];
  img.d[i] = c[0]; img.d[i + 1] = c[1]; img.d[i + 2] = c[2]; img.d[i + 3] = 255;
}

/* ------------------------------------------------------------ slab lattice */

/**
 * A period-256 lattice of large irregular slabs. The column and row breaks are uneven,
 * and none of them sits on the tile border, so the joint pattern never lines up with the
 * edge of a tile and two solid tiles butting together show no line at the join.
 */
const COLS = [41, 137, 213];
const ROWS = [63, 151, 219];
const SLABS = 3;
const JIT = 15;
const CELLS = SLABS * SLABS;

type Pt = { x: number; y: number };

/** Vertex offset, periodic in the lattice so the vertex at x = 41 and x = 297 agree. */
function jitter(i: number, j: number): Pt {
  return {
    x: (hash(i % SLABS, j % SLABS, 17) - 0.5) * 2 * JIT,
    y: (hash(i % SLABS, j % SLABS, 29) - 0.5) * 2 * JIT,
  };
}

function vertex(i: number, j: number): Pt {
  const x = COLS[i % SLABS] + TILE * Math.floor(i / SLABS);
  const y = ROWS[j % SLABS] + TILE * Math.floor(j / SLABS);
  const d = jitter(i, j);
  return { x: x + d.x, y: y + d.y };
}

const QUADS: Pt[][] = [];
for (let j = 0; j < SLABS; j++) for (let i = 0; i < SLABS; i++) {
  QUADS.push([vertex(i, j), vertex(i + 1, j), vertex(i + 1, j + 1), vertex(i, j + 1)]);
}

function tri(p: Pt, a: Pt, b: Pt, c: Pt): boolean {
  const s = (p1: Pt, p2: Pt, p3: Pt) =>
    (p1.x - p3.x) * (p2.y - p3.y) - (p2.x - p3.x) * (p1.y - p3.y);
  const d1 = s(p, a, b), d2 = s(p, b, c), d3 = s(p, c, a);
  const neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0;
  return !(neg && pos);
}

const insideQuad = (p: Pt, q: Pt[]) => tri(p, q[0], q[1], q[2]) || tri(p, q[0], q[2], q[3]);

function segDist(px: number, py: number, a: Pt, b: Pt): number {
  const vx = b.x - a.x, vy = b.y - a.y;
  const wx = px - a.x, wy = py - a.y;
  const t = clamp((wx * vx + wy * vy) / (vx * vx + vy * vy || 1), 0, 1);
  return Math.hypot(wx - vx * t, wy - vy * t);
}

const INF = 1e9;

/* ---------------------------------------------------------- baked body field */

const CELL = new Int8Array(N);
const SD = new Float32Array(N);          // distance to the nearest slab edge
const TONE = new Int8Array(CELLS);
const FOLD_A = new Float32Array(CELLS);
const FOLD_ON = new Uint8Array(CELLS);
const FOLD_R = new Float32Array(CELLS);
const BODY = new Uint8Array(N);
const CENTRE: Pt[] = [];

{
  // Cell membership and distance to the nearest joint, both periodic in 256.
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    let cell = -1;
    for (let c = 0; c < CELLS && cell < 0; c++) {
      for (let sx = 0; sx < 2 && cell < 0; sx++) for (let sy = 0; sy < 2 && cell < 0; sy++) {
        // Cells that straddle the border sit at x > 255, so test the point shifted up a
        // tile rather than shifting the cell down.
        if (insideQuad({ x: x + sx * TILE, y: y + sy * TILE }, QUADS[c])) cell = c;
      }
    }
    if (cell < 0) throw new Error(`no slab at ${x},${y}`);
    CELL[y * TILE + x] = cell;

    let best = INF;
    for (const q of QUADS) for (let k = 0; k < 4; k++) {
      const a = q[k], b = q[(k + 1) % 4];
      for (let sx = 0; sx < 2; sx++) for (let sy = 0; sy < 2; sy++) {
        const d = segDist(x + sx * TILE, y + sy * TILE, a, b);
        if (d < best) best = d;
      }
    }
    SD[y * TILE + x] = best;
  }

  // Slab centres, wrapped, so a slab that straddles a border is decorated identically by
  // both tiles that own part of it.
  for (const q of QUADS) {
    const cx = q.reduce((s, p) => s + p.x, 0) / 4;
    const cy = q.reduce((s, p) => s + p.y, 0) / 4;
    CENTRE.push({ x: mod(cx, TILE), y: mod(cy, TILE) });
  }

  // Slab values stay dark and close together; the light in this material belongs to the
  // edge and to the crest of each broken face, not to the floor's interior mass.
  for (let c = 0; c < CELLS; c++) {
    const h = hash(c, 3, 41);
    const t = 2 + (h < 0.26 ? -1 : h > 0.74 ? 1 : 0) + (h > 0.45 && h < 0.58 ? 1 : 0);
    TONE[c] = clamp(t, 1, 4);
    FOLD_A[c] = hash(c, 5, 43) * Math.PI;
    // Not every slab broke twice, and the break does not always cross the whole face: a
    // crease that splits every cell end to end turns the floor into a quilt of identical
    // petals. About half the slabs are one plane, and the rest are cut partway through.
    FOLD_ON[c] = h > 0.55 ? 1 : 0;
    // Long enough that most fractures run into a joint at one end: a crease that stops in
    // the middle of a slab reads as a scratch, not as a break.
    FOLD_R[c] = 38 + hash(c, 7, 47) * 30;
  }
}

/** Damp field: where the cave has silted the joints. Periodic in 256. */
function damp(x: number, y: number): number {
  const u = (x / TILE) * Math.PI * 2, v = (y / TILE) * Math.PI * 2;
  return (Math.sin(2 * u + 1.3) + Math.sin(3 * v + 2.7) + Math.sin(u + v + 0.4)) / 3;
}

/** Metal field: where the loom's thread still runs inside the stone. Periodic in 256. */
function vein(x: number, y: number): number {
  const u = (x / TILE) * Math.PI * 2, v = (y / TILE) * Math.PI * 2;
  return (Math.sin(3 * u - 0.8) + Math.sin(2 * v + 1.9) + Math.sin(u - 2 * v + 4.1)) / 3;
}

/**
 * How far the wobble may move a joint. The lattice edges are straight, and a perfectly
 * straight joint reads as cut paper; at 2.6 px the edges bend into slow curves and every
 * slab reads as a rounded blob, at 1.1 px the joint is a fracture with a hand-drawn edge.
 */
const WOBBLE = 1.1;

/** A slow wobble added to the joint distance. Continuous and periodic in 256. */
function wobble(x: number, y: number): number {
  const u = (x / TILE) * Math.PI * 2, v = (y / TILE) * Math.PI * 2;
  return (
    0.95 * Math.sin(3 * u + 0.7) + 0.8 * Math.sin(4 * v - 1.2) +
    0.55 * Math.sin(2 * u + 3 * v + 2.6) + 0.4 * Math.sin(7 * u - 5 * v + 0.9)
  );
}

/**
 * Broad painted grain. Without it every slab facet is one flat fill and the floor reads
 * as cut paper; with it the value groups wander across the stone and the edges between
 * them can be stippled, the way painted rock is.
 */
function grain(x: number, y: number): number {
  // Strong enough to move a slab through three values across its face: a floor where 40% of
  // the pixels are the same blue is a flat colour with a crack drawn on it.
  const u = (x / TILE) * Math.PI * 2, v = (y / TILE) * Math.PI * 2;
  return 0.78 * Math.sin(3 * u + 2 * v + 0.3) + 0.66 * Math.sin(2 * u - 5 * v + 1.7) +
    0.44 * Math.sin(6 * u + 3 * v + 4.2);
}

/**
 * The fold: the crease a slab broke along. Returns the signed side of the crease, and
 * whether the pixel is on the crease itself. Rock breaks into planes; a slab with one
 * flat value is a floor tile.
 */
function foldAt(x: number, y: number, c: number): boolean {
  if (!FOLD_ON[c]) return false;
  const dx = wrapD(x - CENTRE[c].x), dy = wrapD(y - CENTRE[c].y);
  const ca = Math.cos(FOLD_A[c]), sa = Math.sin(FOLD_A[c]);
  const t = ca * dx + sa * dy + wobble(x, y) * WOBBLE;
  const s = -sa * dx + ca * dy;
  // A fracture is a line, not a two-tone split: giving each side of the crease its own value
  // turns every slab into a pair of pale petals, which is the one thing bedrock never looks
  // like. The crease darkens; the plane stays one plane.
  return Math.abs(s) <= FOLD_R[c] && Math.abs(t) < 1.2;
}

const JOINT_W = 1.15;
const CREST_W = 1.9;
const BEVEL_W = 3.0;

/** Body colour index at a position. Depends on nothing but the position. */
function bodyAt(x: number, y: number): number {
  const i = mod(y, TILE) * TILE + mod(x, TILE);
  const d = SD[i] + wobble(x, y) * WOBBLE;
  const c = CELL[i];

  if (d < JOINT_W) {
    // The joints are the material's second story, but they are told in patches: moss only
    // where the cave is damp enough and the silt has gathered, brass only where the old
    // thread still runs. A continuous coloured seam would read as a drawn outline.
    const patch = Math.sin((x / TILE) * Math.PI * 2 * 5 + 1.1) +
      Math.sin((y / TILE) * Math.PI * 2 * 4 - 2.2);
    const w = damp(x, y);
    if (w > 0.38 && patch > -0.4) return w > 0.74 && patch > 0.5 ? C.g1 : C.g0;
    const m = vein(x, y);
    if (m > 0.48 && patch < 0.6) return m > 0.78 ? C.br2 : C.br1;
    return C.r0;
  }

  const crease = foldAt(x, y, c);
  const lvl = TONE[c] + grain(x, y);

  // The chamfer faces the joint. Where it faces up-light it catches the lamp; where it
  // faces away it falls into the joint. One rule at every slab, so the field is lit
  // consistently without a gradient anywhere.
  const at = (xx: number, yy: number) => SD[mod(yy, TILE) * TILE + mod(xx, TILE)] + wobble(xx, yy) * WOBBLE;
  const gx = at(x + 1, y) - at(x - 1, y);
  const gy = at(x, y + 1) - at(x, y - 1);
  const mag = Math.hypot(gx, gy) || 1;
  const lit = (0.72 * gx + 0.69 * gy) / mag;

  let add: number;
  if (d < CREST_W) add = lit > 0.15 ? 2 : -1;
  else if (d < BEVEL_W) add = lit > 0.15 ? 1 : -1;
  else if (crease) add = -2;
  else add = 0;

  // One pixel of stipple where a value group ends. It is the difference between a
  // painted surface and a vector fill, and it is exactly periodic, so it joins cleanly.
  // Floors never reach the joint's black: a dark patch that matches the joint reads as
  // a hole in the floor rather than as shadow on stone.
  const q = Math.round(lvl + add + (hash(x, y, 97) - 0.5) * 0.72);
  return C.r0 + clamp(q, 1, 6);
}

/** A pixel inside a slab face, used to keep decorations off the joints. */
const onFace = (x: number, y: number, c: number, margin: number) => {
  // Rounded, not indexed raw: these are called with the float positions of a curved stem,
  // and CELL[2.7] is undefined, which silently ended every frond on its first pixel.
  const i = mod(Math.round(y), TILE) * TILE + mod(Math.round(x), TILE);
  return CELL[i] === c && SD[i] > margin;
};

/** Stamp a colour onto the baked body, wrapping with the tile. */
function stamp(x: number, y: number, idx: number) {
  BODY[mod(Math.round(y), TILE) * TILE + mod(Math.round(x), TILE)] = idx;
}

{
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) BODY[y * TILE + x] = bodyAt(x, y);

  /* --- cracks: short, 1 px, lit on their up-light side, wrapped with the tile. */
  const rc = mulberry32(6101);
  for (let k = 0; k < 6; k++) {
    let sx = 0, sy = 0, guard = 0;
    do {
      sx = Math.floor(rc() * TILE); sy = Math.floor(rc() * TILE);
      guard++;
    } while (SD[sy * TILE + sx] < 7 && guard < 900);
    let a = rc() * Math.PI * 2;
    const len = 18 + Math.floor(rc() * 30);
    let px = sx, py = sy;
    for (let t = 0; t < len; t++) {
      px += Math.cos(a); py += Math.sin(a);
      a += (rc() - 0.5) * 0.3;
      const ix = mod(Math.round(px), TILE), iy = mod(Math.round(py), TILE);
      if (SD[iy * TILE + ix] < 3) break;
      BODY[iy * TILE + ix] = C.r0;
      const lx = mod(ix - 1, TILE), ly = mod(iy - 1, TILE);
      if (SD[ly * TILE + lx] > 6 && BODY[ly * TILE + lx] !== C.r0) BODY[ly * TILE + lx] = C.r4;
    }
  }

  /* --- clamps: a brass strap riveted across a joint, keyed to a lattice vertex. */
  for (let j = 0; j < SLABS; j++) for (let i = 0; i < SLABS; i++) {
    if (hash(i, j, 71) > 0.13) continue;
    const v = vertex(i, j);
    const cx = mod(Math.round(v.x), TILE), cy = mod(Math.round(v.y), TILE);
    const ang = 0.5 + hash(i, j, 73) * 1.2;
    const dx = Math.cos(ang), dy = Math.sin(ang);
    for (let t = -10; t <= 10; t += 0.5) for (let o = -1.6; o <= 1.6; o += 0.5) {
      const ix = mod(Math.round(cx + dx * t - dy * o), TILE);
      const iy = mod(Math.round(cy + dy * t + dx * o), TILE);
      if (SD[iy * TILE + ix] > 6) continue;
      BODY[iy * TILE + ix] = Math.abs(o) > 1.0 ? (o < 0 ? C.br1 : C.br4) : C.br2;
    }
    for (let oy = -1; oy <= 1; oy++) for (let ox = -1; ox <= 1; ox++) {
      BODY[mod(cy + oy, TILE) * TILE + mod(cx + ox, TILE)] = ox + oy === -2 ? C.br4 : C.br1;
    }
  }

  /* --- pebbles set in the bedrock: the scale cue that stops a slab reading as a panel. */
  const rp = mulberry32(7717);
  for (let k = 0; k < 5; k++) {
    let cx = 0, cy = 0, cc = 0, guard = 0;
    do {
      cx = 20 + Math.floor(rp() * 216); cy = 20 + Math.floor(rp() * 216);
      cc = CELL[cy * TILE + cx];
      guard++;
    } while (SD[cy * TILE + cx] < 9 && guard < 900);
    const rx = 3.4 + rp() * 4.6, ry = 2.6 + rp() * 3.6;
    const ang = rp() * Math.PI, ca = Math.cos(ang), sa = Math.sin(ang);
    const tone = BODY[cy * TILE + cx];
    for (let dy = -9; dy <= 9; dy++) for (let dx = -9; dx <= 9; dx++) {
      const ux = dx * ca + dy * sa, uy = -dx * sa + dy * ca;
      const q = (ux * ux) / (rx * rx) + (uy * uy) / (ry * ry);
      if (q > 1) continue;
      if (!onFace(cx + dx, cy + dy, cc, 3.4)) continue;
      const rim = q > 0.66;
      const up = ux * 0.72 + uy * 0.69 < 0;
      const idx = rim ? (up ? tone + 2 : tone - 1) : tone + 1;
      stamp(cx + dx, cy + dy, C.r0 + clamp(idx, 1, 6));
    }
  }

  /* --- fern rosettes rooted in the stone, the floor's own life. */
  // The floor is where the player looks, and a calm blue plane with a bell of brass around
  // it is still austere in the middle. A rosette is what the chamber's floor carries: a
  // dark core, a mid body, lit tips, six to eight fronds, and enough of them that the stone
  // reads as inhabited rather than decorated. Never on a joint, so no frond crosses a break.
  const rf = mulberry32(3307);
  for (let k = 0; k < 7; k++) {
    let fx = 0, fy = 0, fc = 0, guard = 0;
    do {
      fx = 30 + Math.floor(rf() * 196); fy = 30 + Math.floor(rf() * 196);
      fc = CELL[fy * TILE + fx];
      guard++;
    } while (SD[fy * TILE + fx] < 18 && guard < 900);
    stamp(fx, fy, C.g0);
    const fronds = 6 + Math.floor(rf() * 3);
    const base = rf() * Math.PI * 2;
    const size = 0.65 + rf() * 0.75;
    for (let f = 0; f < fronds; f++) {
      const a = base + (f / fronds) * Math.PI * 2 + (rf() - 0.5) * 0.45;
      const len = (15 + rf() * 7) * size;
      // Fronds bend as they grow, and each one bends differently: a rosette of dead-straight
      // rays is a starfish, and eight of them in a row is a pattern.
      const bend = (rf() - 0.5) * 1.2;
      for (let t = 1; t <= len; t++) {
        const aa = a + bend * (t / len);
        const px = fx + Math.cos(aa) * t, py = fy + Math.sin(aa) * t * 0.9;
        if (!onFace(px, py, fc, 2.4)) break;
        // Dark at the root, mid-green along the stem, lit at the tip: three values are what
        // make a fern read as a plant rather than a green scratch on the stone.
        stamp(px, py, t < 3 ? C.g0 : C.g1);
        if (t > 2 && t % 2 === 0) {
          const side = (t / 2) & 1 ? 1 : -1;
          const lx = px + Math.cos(aa + side * 1.3), ly = py + Math.sin(aa + side * 1.3) * 0.9;
          // Leaflets stay mid-green: the brightest thing on this floor has to be the brass,
          // not the plants. Only the terminal pixel of a frond is lit.
          if (onFace(lx, ly, fc, 2.4)) stamp(lx, ly, C.g1);
        }
      }
      const tx = fx + Math.cos(a + bend) * len, ty = fy + Math.sin(a + bend) * len * 0.9;
      if (onFace(tx, ty, fc, 1.6)) stamp(tx, ty, C.g2);
    }
  }
}

/** The ground body: an index into `PALETTE`, a pure function of position, period 256. */
export function bodyIndex(x: number, y: number): number {
  return BODY[mod(y, TILE) * TILE + mod(x, TILE)];
}

/** What a palette entry is, for the board's coverage readout. */
export type Matter = 'brass' | 'growth' | 'stone' | 'ink';
const MATTER: Matter[] = PALETTE.map((_, i) => {
  if (i === C.ink) return 'ink';
  if (i >= C.br0 && i <= C.br5) return 'brass';
  if (i === C.cy || i === C.vg) return 'brass';
  if (i >= C.g0 && i <= C.g3 || i >= C.pk0 && i <= C.pk2) return 'growth';
  return 'stone';
});

const PACKED = new Map<number, number>(PALETTE.map((c, i) => [(c[0] << 16) | (c[1] << 8) | c[2], i]));

/** Palette entry for an RGB triple, or -1. */
export function paletteIndex(r: number, g: number, b: number): number {
  return PACKED.get((r << 16) | (g << 8) | b) ?? -1;
}

/** What a rendered pixel counts as. */
export function matterOf(r: number, g: number, b: number): Matter | null {
  const i = paletteIndex(r, g, b);
  return i < 0 ? null : MATTER[i];
}

/* -------------------------------------------------------------- edge profile */

type Side = 'n' | 'e' | 's' | 'w';

/** How far the edge treatment reaches in from an exposed side. */
export const BAND = 27;
/** How far growth can hang below a top edge. */
export const GROWTH = 72;
/** Radius within which the corner fittings and elbow braces are mask-keyed. */
export const CORNER = 30;
/** The colours a growth pixel can take, for the gates that bound it. */
export const GROWTH_COLOURS: readonly RGB[] = [G0, G1, G2, G3, PK0, PK1, PK2];

/**
 * The loom's edge, as one profile eighteen pixels deep on every exposed side. Reading inward:
 * ink, a worn rim, the rail's lit face, a verdigris channel, the rail's dark body, then the
 * seated stone. Only the ramp changes with the side, because only the light does. One profile
 * means a convex corner mitres through the same structure on both faces instead of switching
 * material, and it means the frame has the same weight on all four sides.
 */
/** The loom's edge: one profile eighteen pixels deep, in the light the north side catches. */
const RAIL = [
  C.ink, C.ink, C.rim0, C.br5, C.br4, C.br4, C.br4, C.br4, C.br3, C.br3,
  C.br3, C.br3, C.br3, C.br3, C.vg, C.vg, C.br2, C.br1,
];

function railColour(d: number, side: Side): number {
  if (d < 2) return C.ink;
  const idx = RAIL[d];
  if (side === 'n') return idx;
  if (idx === C.rim0) return side === 's' ? C.r5 : C.rim0;
  if (idx === C.vg) return side === 's' ? C.r1 : C.vg;
  return shadeBrass(idx, side);
}

/** Brass on a shaded side is the same fitting catching less light: one step on the sides,
 *  three on the underside, which is enough to read as the frame turning in shadow. */
function shadeBrass(idx: number, side: Side): number {
  if (side === 'n') return idx;
  if (idx < C.br0 || idx > C.br5) return idx;
  return Math.max(C.br0, idx - (side === 's' ? 3 : 1));
}

/** A clamp every 128 px: the fitting that pins the rail to the slab. */
function railClamp(u: number, d: number): number | null {
  if (d < 4 || d > 13) return null;
  const k = mod(u - 33, 128);
  if (k > 15) return null;
  if (k <= 1 || k >= 14) return C.br1;                     // the casting's dark edges
  if (k >= 6 && k <= 9 && d >= 6 && d <= 8) return C.br5;  // its rivet
  // Lighter than the rail it sits on, so it reads as a fitting clamped over the band rather
  // than a notch cut out of it.
  if (d < 5) return C.br5;
  if (d < 9) return C.br4;
  return C.br3;
}

/** Below the rail: a seated shadow, then the stone's own value, slightly darkened. */
function underRail(d: number): number {
  if (d < 20) return C.r1;
  if (d < 23) return C.r2;
  return -1;
}

/** A cast plate at every convex corner: the frame's own corner fitting. */
function cornerPlate(x: number, y: number, m: Mask): number | null {
  const at = (px: number, py: number): number | null => {
    if (px < 2 || py < 2 || px > 25 || py > 25) return null;
    if (px + py < 7) return null;              // chamfered outer corner
    if (px <= 5 && py <= 5) return C.br4;
    if (px === 2 || py === 2) return C.br0;
    if (px === 25 || py === 25) return C.br1;
    if (px >= 10 && px <= 19 && py >= 10 && py <= 19) {
      if (px === 10 || py === 10) return C.br4;
      if (px === 19 || py === 19) return C.br1;
      if (px >= 14 && px <= 15 && py >= 14 && py <= 15) return C.br5;
      return C.br3;
    }
    if (px === 24 || py === 24) return C.br1;
    return C.br2;
  };
  // `m.n` is true when the north side is exposed, so a convex corner is both sides true.
  if (m.n && m.w) { const c = at(x, y); if (c !== null) return c; }
  if (m.n && m.e) { const c = at(TILE - 1 - x, y); if (c !== null) return c; }
  if (m.s && m.w) { const c = at(x, TILE - 1 - y); if (c !== null) return c; }
  if (m.s && m.e) { const c = at(TILE - 1 - x, TILE - 1 - y); if (c !== null) return c; }
  return null;
}

/**
 * A concave corner is both sides solid and the diagonal empty, so this tile owns no band
 * there: the neighbours' rails close the turn on their own. What is missing is the fitting
 * that holds the inside of the turn, so the tile carries an elbow brace, inset six pixels
 * so that neither arm touches a solid join. It is the only mark that exists because of the
 * mask alone, and it is why the 47 images are 47 images.
 */
function elbow(x: number, y: number, m: Mask): number | null {
  const arm = (px: number, py: number): number | null => {
    const ax = px >= 6 && px <= 26 && py >= 6 && py <= 10;
    const ay = py >= 6 && py <= 26 && px >= 6 && px <= 10;
    if (!ax && !ay) return null;
    if (px === 6 || py === 6) return C.br0;                       // outline
    if ((px === 26 && ax) || (py === 26 && ay)) return C.br1;      // end shadow
    if ((px === 7 && ax) || (py === 7 && ay)) return C.br4;        // lit edge
    if (px >= 13 && px <= 15 && py >= 13 && py <= 15) return px + py === 28 ? C.br5 : C.br2;
    return C.br3;
  };
  // `m.n` is true when the north side is exposed, so a concave corner is both sides solid.
  // Each corner is tested in turn: a tile can carry four of them, and an early return on
  // the first would leave the other three plain.
  const corners: [boolean, number, number][] = [
    [!m.n && !m.w && m.nw, x, y],
    [!m.n && !m.e && m.ne, TILE - 1 - x, y],
    [!m.s && !m.w && m.sw, x, TILE - 1 - y],
    [!m.s && !m.e && m.se, TILE - 1 - x, TILE - 1 - y],
  ];
  for (const [on, px, py] of corners) {
    if (!on) continue;
    const c = arm(px, py);
    if (c !== null) return c;
  }
  return null;
}

/* -------------------------------------------------------------------- growth */

/**
 * Growth hanging out of the lip. The tufts are laid out as a function of the along-edge
 * coordinate with period 256, so a run of ledges keeps growing across a tile border. They
 * never break the silhouette ink at rows 0-1: the black outline stays whole and the pale
 * rim is what the leaves cross.
 */
type Tuft = { u: number; half: number; depth: number; seed: number };

const TUFTS: Tuft[] = [
  // The first tuft keeps its leaves clear of the tile border: a blob clipped by x = 0
  // cannot be finished by the next tile, because the next tile owns the same layout, not
  // the continuation of this one.
  // Spacing and depth are deliberately uneven: a row of same-sized bushes at regular
  // intervals is the one thing that makes a repeating tile obvious, and the layout has to
  // carry that job because every tile owns the same 256 px period.
  { u: 26, half: 15, depth: 38, seed: 13 },
  { u: 98, half: 19, depth: 30, seed: 29 },
  { u: 170, half: 12, depth: 42, seed: 41 },
  { u: 224, half: 16, depth: 26, seed: 7 },
];

/** A leaf: a small rounded blob with a lit shoulder, which is how a hedge is built. */
function blob(img: Img, x: number, y: number, r: number, fill: number, seed: number) {
  const rr = Math.ceil(r) + 1;
  // A blob the tile border would cut is not drawn at all: the next tile owns the same
  // layout, not the continuation of this one, so a half leaf could never be finished.
  if (x - rr < 3 || x + rr > TILE - 4) return;
  for (let dy = -rr; dy <= rr; dy++) for (let dx = -rr; dx <= rr; dx++) {
    const a = Math.atan2(dy, dx);
    const edge = r * (1 + 0.24 * Math.sin(a * 3 + seed));
    if (Math.hypot(dx, dy) > edge) continue;
    plot(img, Math.round(x + dx), Math.round(y + dy), fill);
  }
}

function leaf(img: Img, x: number, y: number, ang: number, len: number, wid: number, fill: number) {
  // Same rule as a blob: no shape that a side border would cut.
  const ext = len + wid + 2;
  if (x - ext < 3 || x + ext > TILE - 4) return;
  const dx = Math.cos(ang), dy = Math.sin(ang);
  for (let t = 0; t <= len; t += 0.5) {
    const w = wid * (1 - t / len);
    for (let o = -w; o <= w; o += 0.7) {
      plot(img, Math.round(x + dx * t - dy * o), Math.round(y + dy * t + dx * o), fill);
    }
  }
}

function frond(img: Img, x: number, y: number, ang: number, len: number, seed: number) {
  const rc = mulberry32(seed);
  let a = ang;
  for (let t = 1; t < len; t++) {
    a += (rc() - 0.48) * 0.055;
    const px = x + Math.cos(a) * t * 0.9;
    const py = y + Math.sin(a) * t * 0.98;
    if (px < 0 || py < 0 || px >= TILE || py >= TILE) break;
    plot(img, Math.round(px), Math.round(py), C.g0);

    if (t % 2 === 0 && t > 2) {
      const taper = 1 - t / len;
      const side = (t / 2) & 1 ? 1 : -1;
      const ll = 3 + Math.round(5.4 * taper);
      leaf(img, px, py, a + side * (1.12 - 0.22 * taper), ll, 1.35 + 0.5 * taper, side > 0 ? C.g2 : C.g1);
    }
  }
  leaf(img, x + Math.cos(a) * len * 0.9, y + Math.sin(a) * len, a, 3.6, 1.3, C.g2);
}

/** A cushion of leaves: the mass, then the fern fronds that give it a silhouette. */
function cushion(img: Img, t: Tuft) {
  const rc = mulberry32(t.seed * 977 + 5);
  const depthAt = (u: number) => {
    const q = Math.abs(u - t.u) / t.half;
    if (q >= 1) return 0;
    const wob = Math.sin((u - t.u) * 0.33 + t.seed) * 2.4 + (hash(Math.round(u), t.seed, 9) - 0.5) * 3;
    return 5 + t.depth * Math.pow(1 - q, 0.5) + wob;
  };

  // Back to front, so the lower leaves lie over the upper ones and the lower edge ends in
  // points instead of a cut line.
  const n = Math.round(90 + t.depth * 2.4);
  for (let i = 0; i < n; i++) {
    const u = t.u + (rc() * 2 - 1) * t.half;
    const dmax = depthAt(u);
    if (dmax < 5) continue;
    const v = 4 + Math.pow(rc(), 0.8) * dmax;
    const r = 1.2 + rc() * 1.5;
    const depth = (v - 4) / dmax;
    // Lit crown, mid mass, dark skirt: the same three bands a painted bush uses. Without
    // the gradient the growth reads as a bright green trim instead of a plant.
    const base = depth > 0.66 ? C.g0 : C.g1;
    blob(img, u, v, r, base, i * 1.7);
    if (depth < 0.14 && rc() > 0.72) blob(img, u - r * 0.5, v - r * 0.55, r * 0.34, C.g3, i * 3.1);
    else if (depth < 0.26 && rc() > 0.55) blob(img, u - r * 0.45, v - r * 0.5, r * 0.38, C.g2, i * 2.3);
    else if (depth < 0.5 && rc() > 0.88) blob(img, u - r * 0.4, v - r * 0.45, r * 0.34, C.g2, i * 2.7);
  }

  const fronds = 2 + (t.seed % 2);
  for (let k = 0; k < fronds; k++) {
    const spread = fronds === 1 ? 0 : (k / (fronds - 1) - 0.5) * 2;
    const ang = Math.PI / 2 + spread * 1.25 + (rc() - 0.5) * 0.3;
    const len = 14 + Math.floor(rc() * (t.depth * 0.55));
    frond(img, t.u + spread * (t.half * 0.8), 4, ang, len, t.seed * 31 + k * 7);
  }

  if (t.seed % 2 === 1) {
    const sx = t.u + t.half * 0.66;
    for (let v = 4; v < 18 + (t.seed % 6); v++) {
      plot(img, Math.round(sx + Math.sin(v * 0.55) * 1.6), v, v > 16 ? C.g2 : C.g1);
    }
  }
  if (t.seed % 3 === 1) {
    const bx = t.u - t.half * 0.45, by = 7 + (t.seed % 5);
    leaf(img, bx, by, 1.9, 6.5, 2.0, C.pk1);
    leaf(img, bx + 2, by + 1, 1.2, 5.2, 1.6, C.pk2);
    leaf(img, bx - 1, by + 2, 2.5, 4.2, 1.3, C.pk0);
  }
}

/**
 * Vines off the lip and down the face. This is the part that makes the terrace read as
 * reclaimed rather than built: the stone is being covered, not decorated. They start at
 * the rail so they never break the silhouette, and two per tile is enough to be a habit.
 */
function vines(img: Img) {
  const rc = mulberry32(5171);
  for (const [u0, len, seed] of [[64, 62, 3], [198, 44, 8]] as [number, number, number][]) {
    let u = u0;
    for (let v = 5; v < 4 + len; v++) {
      u += Math.sin(v * 0.16 + seed) * 0.9 + (rc() - 0.5) * 0.5;
      const px = Math.round(u), py = v;
      if (px < 1 || px >= TILE - 1 || py >= TILE - 1) continue;
      plot(img, px, py, C.g0);
      if (v % 11 === 0) {
        blob(img, px + (rc() > 0.5 ? 1.4 : -1.4), py, 1.5, C.g1, v);
        blob(img, px + (rc() > 0.5 ? 1.1 : -1.1), py - 0.5, 0.8, C.g2, v + 3);
      }
    }
  }
}

/** Leaf tips crossing the pale rim: growth over the ledge, silhouette unbroken. */
function tipsOverRim(img: Img) {
  const rc = mulberry32(4409);
  for (const t of TUFTS) {
    for (let k = 0; k < 1 + (t.seed % 2); k++) {
      const u = t.u + Math.round((rc() - 0.5) * t.half);
      leaf(img, u, 4.2, -Math.PI / 2 + (rc() - 0.5) * 1.4, 3.4, 1.1, C.g2);
    }
  }
}

/* -------------------------------------------------------------------- render */

/** One step down a palette ramp, so shading stays inside the table. */
function darken(idx: number): number {
  if (idx <= 6) return Math.max(1, idx - 1);
  if (idx <= 12) return Math.max(7, idx - 1);
  if (idx <= 16) return Math.max(13, idx - 1);
  if (idx === C.cy) return C.vg;
  return idx;
}

const SIDES: readonly Side[] = ['n', 'e', 's', 'w'];

/** A point `d` pixels inward from `side`, `u` pixels along it. The one mapping used by the
 *  rim, the hedge and the verifier, so a side cannot be treated two different ways. */
function pointAt(side: Side, u: number, d: number): [number, number] {
  if (side === 'n') return [u, d];
  if (side === 's') return [u, TILE - 1 - d];
  if (side === 'w') return [d, u];
  return [TILE - 1 - d, u];
}

/**
 * The hedge, drawn once in the north orientation and turned for every exposed edge. One
 * drawing for all four sides keeps the growth identical wherever it appears, which is what
 * makes a platform surrounded by cave look surrounded rather than decorated on one side.
 */
const HEDGE: Img = (() => {
  const img = newImg(TILE, TILE, [0, 0, 0, 0]);
  vines(img);
  for (const t of TUFTS) cushion(img, t);
  tipsOverRim(img);
  return img;
})();

function blitSide(dst: Img, src: Img, side: Side) {
  for (let v = 0; v < TILE; v++) for (let u = 0; u < TILE; u++) {
    const si = (v * TILE + u) * 4;
    if (src.d[si + 3] === 0) continue;
    const [x, y] = pointAt(side, u, v);
    const di = (y * TILE + x) * 4;
    for (let c = 0; c < 4; c++) dst.d[di + c] = src.d[si + c];
  }
}

export function renderReclaimedTile(m: Mask): Img {
  const img = newImg(TILE, TILE, [0, 0, 0, 255]);

  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const dn = m.n ? y : INF, ds = m.s ? TILE - 1 - y : INF;
    const dw = m.w ? x : INF, de = m.e ? TILE - 1 - x : INF;
    const d = Math.min(dn, ds, dw, de);

    if (d >= BAND) { plot(img, x, y, BODY[y * TILE + x]); continue; }

    const side: Side = d === dn ? 'n' : d === ds ? 's' : d === dw ? 'w' : 'e';
    const u = side === 'n' || side === 's' ? x : y;
    let idx: number;
    if (d < 18) idx = railColour(d, side);
    else {
      const under = underRail(d);
      idx = under >= 0 ? under : darken(BODY[y * TILE + x]);
    }
    const cp = railClamp(u, d);
    if (cp !== null) idx = shadeBrass(cp, side);
    // The thread that used to run in the rail's channel, still lying in the stretches the
    // clamps do not cover.
    else if (side === 'n' && d >= 13 && d <= 14 && mod(u - 55, 128) < 38) idx = C.cy;
    plot(img, x, y, idx);
  }

  // The worn rim runs the whole perimeter. Every edge is walkable, so every edge carries
  // the lit lip, and the frame reads as a frame at 128 px rather than on the north side only.
  for (const side of SIDES) {
    if (!m[side]) continue;
    for (let u = 0; u < TILE; u++) {
      const [x2, y2] = pointAt(side, u, 2);
      const [x3, y3] = pointAt(side, u, 3);
      plot(img, x2, y2, C.r6);
      plot(img, x3, y3, C.rim0);
    }
  }

  // Fittings go over the mitre and under the growth: the frame is what the cave grew back
  // over, so a hedge clump may bury a corner plate, never the other way round.
  for (let y = 0; y < TILE; y++) for (let x = 0; x < TILE; x++) {
    const plate = cornerPlate(x, y, m);
    if (plate !== null) { plot(img, x, y, plate); continue; }
    const brace = elbow(x, y, m);
    if (brace !== null) plot(img, x, y, brace);
  }

  // The hedge, turned to whatever edge is exposed: the cave grows back over all four.
  for (const side of SIDES) if (m[side]) blitSide(img, HEDGE, side);

  // Two pixels of ink along every exposed side, and nothing beyond it.
  for (let i = 0; i < 2; i++) {
    for (let x = 0; x < TILE; x++) {
      if (m.n) { const di = (i * TILE + x) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
      if (m.s) { const di = ((TILE - 1 - i) * TILE + x) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
    }
    for (let y = 0; y < TILE; y++) {
      if (m.w) { const di = (y * TILE + i) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
      if (m.e) { const di = (y * TILE + TILE - 1 - i) * 4; img.d[di] = INK[0]; img.d[di + 1] = INK[1]; img.d[di + 2] = INK[2]; }
    }
  }

  return img;
}
