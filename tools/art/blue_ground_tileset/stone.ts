import { DIM, Img, RGB, clamp, hash, mix, mulberry32, newImg, smooth } from './img';
import { P } from './palette';

/**
 * The stone body of every tile.
 *
 * The cobbles are a periodic Voronoi field: six jittered points per axis on a
 * 256 px wrap, each with its own radius table. Because the cell points wrap at the
 * tile size, the finished image is periodic in both axes — a tile always continues
 * into the next copy of itself, and every one of the 47 masks samples the same
 * field. Cracks and facet shading are wrapped as well, so a break that reaches the
 * tile boundary carries on into the next tile instead of stopping at it.
 *
 * This is the fix for the mirrored/welded stone of the previous set: there is no
 * mirror band, no butterfly symmetry and no seam line at the tile boundary.
 */
const N = 6;
const S = DIM / N;

type Crack = { pts: [number, number][]; weight: number };
type Stone = {
  cx: number; cy: number; base: number; tone: number; tint: number;
  table: Float32Array; cracks: Crack[];
  facets: number; facetRot: number; tones: number[];
};

export type StoneBase = { img: Img };

function buildStones(seed: number): Stone[] {
  const rand = mulberry32(seed);
  const stones: Stone[] = [];
  for (let gy = 0; gy < N; gy++) for (let gx = 0; gx < N; gx++) {
    const cx = (gx + 0.5 + (rand() - 0.5) * 0.3) * S;
    const cy = (gy + 0.5 + (rand() - 0.5) * 0.3) * S;
    // Most cobbles are one hand-sized stone; a few cells are boulders, and a few
    // are small filler, which is what stops the field reading as a regular grid.
    const roll = rand();
    const base = S * (roll > 0.9 ? 0.62 : roll > 0.12 ? 0.46 + rand() * 0.08 : 0.32 + rand() * 0.04);
    const p1 = rand() * Math.PI * 2, p2 = rand() * Math.PI * 2;
    // The third phase is not used, but the draw stays: the random stream is what fixes
    // every stone's shape, so dropping a call would re-roll the whole field.
    rand();
    // A rounded polygon, not a disc: the polygon radius is blended back toward the
    // circle so the sides read flat and the corners stay worn, and a small harmonic
    // keeps every stone from having the same silhouette.
    const sides = 5 + Math.floor(rand() * 3);
    const rot = rand() * Math.PI * 2;
    const step = (Math.PI * 2) / sides;
    const table = new Float32Array(256);
    for (let i = 0; i < 256; i++) {
      const a = (i / 256) * Math.PI * 2;
      const local = ((a + rot) % step + step) % step;
      const poly = (base * 0.94) / Math.cos(local - step / 2);
      table[i] = Math.min(poly, base * 1.14) * 0.74 + base * 0.26;
      table[i] *= 1 + 0.03 * Math.sin(3 * a + p1) + 0.02 * Math.sin(5 * a + p2);
    }
    const cracks: Crack[] = [];
    const crackCount = roll > 0.94 ? 0 : 4 + Math.floor(rand() * 2);
    for (let c = 0; c < crackCount; c++) {
      const a0 = rand() * Math.PI * 2;
      let px = cx + Math.cos(a0) * base * 0.16;
      let py = cy + Math.sin(a0) * base * 0.16;
      let ang = rand() * Math.PI * 2;
      const pts: [number, number][] = [[px, py]];
      for (let k = 0; k < 6; k++) {
        ang += (rand() - 0.5) * 0.55;
        px += Math.cos(ang) * base * 0.22;
        py += Math.sin(ang) * base * 0.22;
        pts.push([px, py]);
      }
      cracks.push({ pts, weight: 0.55 + rand() * 0.3 });
    }
    // broken faces: each stone is cut into five or six planes with their own value,
    // and the crease between two planes is drawn later. That is the slate read.
    const facets = 5 + Math.floor(rand() * 2);
    const facetRot = rand() * Math.PI * 2;
    const tones = Array.from({ length: facets }, () => 0.90 + rand() * 0.18);
    stones.push({ cx, cy, base, tone: 0.88 + rand() * 0.24, table, cracks, tint: rand(), facets, facetRot, tones });
  }
  return stones;
}

/**
 * The nearest cobble *surface*, not the nearest centre. Picking the smallest
 * (distance - radius) is the union of the stones: a small neighbour can no longer
 * carve a false hole out of a bigger stone behind it, which is what left wide black
 * gaps between the cobbles.
 */
function nearest(stones: Stone[], x: number, y: number) {
  const gx0 = Math.floor(x / S), gy0 = Math.floor(y / S);
  let best = Infinity, bi = 0;
  for (let oy = -1; oy <= 1; oy++) for (let ox = -1; ox <= 1; ox++) {
    const gx = (gx0 + ox + N) % N, gy = (gy0 + oy + N) % N;
    const st = stones[gy * N + gx];
    let dx = x - st.cx; if (dx > DIM / 2) dx -= DIM; else if (dx < -DIM / 2) dx += DIM;
    let dy = y - st.cy; if (dy > DIM / 2) dy -= DIM; else if (dy < -DIM / 2) dy += DIM;
    const dist = Math.sqrt(dx * dx + dy * dy);
    const ang = Math.atan2(dy, dx);
    const idx = Math.round((ang / (Math.PI * 2) + 0.5) * 256) & 255;
    const s = dist - st.table[idx];
    if (s < best) { best = s; bi = gy * N + gx; }
  }
  return { bi, s: best };
}

export function stoneBase(seed = 7): StoneBase {
  const stones = buildStones(seed);
  const img = newImg(DIM, DIM, [P.deep[0], P.deep[1], P.deep[2], 255]);
  const field = new Float32Array(DIM * DIM);
  const owner = new Int32Array(DIM * DIM);

  // signed distance to the nearest cobble surface: negative inside a stone,
  // positive in the mortar gap
  for (let y = 0; y < DIM; y++) for (let x = 0; x < DIM; x++) {
    const i = y * DIM + x;
    const n = nearest(stones, x, y);
    field[i] = n.s;
    owner[i] = n.bi;
  }

  const at = (x: number, y: number) => field[((y + DIM) % DIM) * DIM + ((x + DIM) % DIM)];

  for (let y = 0; y < DIM; y++) for (let x = 0; x < DIM; x++) {
    const i = y * DIM + x;
    const s = field[i];
    const st = stones[owner[i]];
    const di = i * 4;

    if (s > 0) {
      // mortar: deep blue shadow, darkest in the middle of the joint, with a cool
      // bounce at the top so the gap reads as a recess and not a hole
      const k = smooth(clamp(s / (6 * 2)));
      let c = mix(P.gap, P.gapDeep, 0.1 + 0.35 * k);
      const above = at(x, y - 3);
      if (above < 0) c = mix(c, P.indigo, 0.18 * clamp(1 - s / 5));
      if (hash(x >> 2, y >> 2, seed + 11) > 0.86) c = mix(c, P.mossDeep, 0.22);
      const grain = (hash(x, y, seed + 3) - 0.5) * 5;
      img.d[di] = c[0] + grain; img.d[di + 1] = c[1] + grain; img.d[di + 2] = c[2] + grain; img.d[di + 3] = 255;
      continue;
    }

    const t = clamp(-s / (8 * 2));           // 0 at the edge of the cobble, 1 inside
    const gx = at(x + 1, y) - at(x - 1, y);
    const gy = at(x, y + 1) - at(x, y - 1);
    const gl = Math.hypot(gx, gy) || 1;
    const nyv = gy / gl;
    const lit = clamp((gx / gl) * -0.62 + nyv * -0.78, -1, 1); // light from upper left

    let c = mix(P.slateDeep, P.slate, 0.24 + 0.56 * t);
    c = mix(c, P.slateLight, 0.30 * t * clamp(0.5 - lit * 0.5));
    // a broad chamfer, not a hairline: the stone has a lit face plane and a shadowed
    // one, which is what makes the slate look cut rather than inflated
    const rim = Math.pow(1 - t, 1.7);
    c = mix(c, P.slateLight, 0.34 * clamp(lit) * rim);
    c = mix(c, P.ink, 0.52 * clamp(-lit) * rim);
    // the broad top light is what makes it a broken slab rather than a bubble
    c = mix(c, P.slatePale, 0.10 * clamp(-nyv) * t);
    // planar facets: the cobble is a broken block, not a bubble. The angle uses the
    // wrapped offset, so the plane on one side of a tile boundary is the same plane
    // that continues on the other side.
    let fdx = x - st.cx; if (fdx > DIM / 2) fdx -= DIM; else if (fdx < -DIM / 2) fdx += DIM;
    let fdy = y - st.cy; if (fdy > DIM / 2) fdy -= DIM; else if (fdy < -DIM / 2) fdy += DIM;
    const fa = Math.atan2(fdy, fdx) + st.facetRot;
    const sector = Math.floor(((fa + Math.PI * 2) % (Math.PI * 2)) / ((Math.PI * 2) / st.facets)) % st.facets;
    const facet = st.tones[sector];
    c = [c[0] * facet, c[1] * facet, c[2] * facet];

    // a few stones sit cooler and a few sit lighter, so a floor is not one flat blue
    if (st.tint < 0.28) c = mix(c, P.indigo, 0.18);
    else if (st.tint > 0.78) c = mix(c, P.slateLight, 0.13);
    // the biome's stone reads deep navy-slate, not chalk blue; keep the value down and
    // let the rims carry the contrast
    c = [c[0] * 0.80, c[1] * 0.87, c[2] * 0.96];
    // integer frequencies: the broad value drift closes exactly at the tile boundary
    const tone = st.tone * (0.97 + 0.05 * Math.sin(((x / DIM) * 3 + (y / DIM) * 2) * Math.PI * 2 + 0.7));
    const grain = (hash(x, y, seed + 5) - 0.5) * 7;
    img.d[di] = c[0] * tone + grain;
    img.d[di + 1] = c[1] * tone + grain;
    img.d[di + 2] = c[2] * tone + grain;
    img.d[di + 3] = 255;
  }

  // faceted crack network, the blue-slate feature from the biome reference
  const wrap = (v: number) => ((v % DIM) + DIM) % DIM;
  const crease = (x: number, y: number, c: RGB, a: number) => {
    const wx = wrap(x), wy = wrap(y);
    if (field[wy * DIM + wx] > -3) return;
    const di = (wy * DIM + wx) * 4;
    img.d[di] = img.d[di] * (1 - a) + c[0] * a;
    img.d[di + 1] = img.d[di + 1] * (1 - a) + c[1] * a;
    img.d[di + 2] = img.d[di + 2] * (1 - a) + c[2] * a;
  };
  // irregular breaks, not radial spokes: the stone is cracked, not sliced
  for (const st of stones) for (const crack of st.cracks) {
    for (let p = 1; p < crack.pts.length; p++) {
      const [x0, y0] = crack.pts[p - 1];
      const [x1, y1] = crack.pts[p];
      const len = Math.hypot(x1 - x0, y1 - y0);
      for (let k = 0; k <= len; k += 0.5) {
        const f = k / len;
        const x = Math.round(x0 + (x1 - x0) * f);
        const y = Math.round(y0 + (y1 - y0) * f);
        crease(x, y, P.inkDeep, 0.42 * crack.weight);
        crease(x + 1, y, P.inkDeep, 0.2 * crack.weight);
        crease(x - 1, y - 1, P.slatePale, 0.18 * crack.weight);
        crease(x, y - 1, P.slatePale, 0.12 * crack.weight);
      }
    }
  }

  // The tile boundary is a column and a row of this material like any other, but a
  // stone contact edge or a mortar line that happens to land exactly on it would read
  // as a repeating groove every 256 px. Shift the field by a whole number of pixels so
  // the boundary falls on an ordinary, mid-value part of a face instead. A circular
  // shift cannot break periodicity.
  const lum = (i: number) => img.d[i] * 0.2126 + img.d[i + 1] * 0.7152 + img.d[i + 2] * 0.0722;
  const colPair = new Float32Array(DIM), rowPair = new Float32Array(DIM);
  const colLum = new Float32Array(DIM), rowLum = new Float32Array(DIM);
  let totalLum = 0;
  for (let y = 0; y < DIM; y++) for (let x = 0; x < DIM; x++) {
    const i = (y * DIM + x) * 4;
    totalLum += lum(i);
    colLum[x] += lum(i) / DIM;
    rowLum[y] += lum(i) / DIM;
  }
  const avgLum = totalLum / (DIM * DIM);
  for (let x = 0; x < DIM; x++) {
    let s = 0;
    for (let y = 0; y < DIM; y++) s += Math.abs(lum((y * DIM + (x + DIM - 1) % DIM) * 4) - lum((y * DIM + x) * 4));
    colPair[x] = s / DIM;
  }
  for (let y = 0; y < DIM; y++) {
    let s = 0;
    for (let x = 0; x < DIM; x++) s += Math.abs(lum(((y + DIM - 1) % DIM * DIM + x) * 4) - lum((y * DIM + x) * 4));
    rowPair[y] = s / DIM;
  }
  const score = (pair: number, l: number) => pair + Math.abs(l - avgLum) * 0.35;
  let sx = 0, sy = 0, bestX = Infinity, bestY = Infinity;
  for (let x = 0; x < DIM; x++) { const s = score(colPair[x], colLum[x]); if (s < bestX) { bestX = s; sx = x; } }
  for (let y = 0; y < DIM; y++) { const s = score(rowPair[y], rowLum[y]); if (s < bestY) { bestY = s; sy = y; } }
  const src = new Uint8ClampedArray(img.d);
  for (let y = 0; y < DIM; y++) for (let x = 0; x < DIM; x++) {
    const si = (((y + sy) % DIM) * DIM + ((x + sx) % DIM)) * 4;
    const di = (y * DIM + x) * 4;
    img.d[di] = src[si]; img.d[di + 1] = src[si + 1]; img.d[di + 2] = src[si + 2]; img.d[di + 3] = src[si + 3];
  }

  return { img };
}

export function cloneStone(base: StoneBase): Img {
  return { w: DIM, h: DIM, d: new Uint8ClampedArray(base.img.d) };
}
