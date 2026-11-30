/**
 * Moss extraction: pulls the painted moss clumps out of the demo atlas so the new kit
 * uses the original art rather than an imitation. Writes
 * ArtSource/Chamber/TilesetR2/moss_fern.png, moss_tuft.png, moss_star.png
 * (plus moss_candidate_0..4.png for provenance).
 */
import { load, save, newImg, blit, smooth } from './img';

const ROOT = '../../../';
const atlas = await load(ROOT + 'Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png');
const OUT = ROOT + 'ArtSource/Chamber/TilesetR2/';

// the moss band of the demo's painted panel
const X0 = 60, Y0 = 60, W = 680, H = 380;
const isMoss = (r: number, g: number, b: number) => g > 26 && g >= r - 6 && (g - b) > 22;

const mask = new Uint8Array(W * H);
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  const i = ((Y0 + y) * atlas.w + (X0 + x)) * 4;
  if (atlas.d[i + 3] < 200) continue;
  if (isMoss(atlas.d[i], atlas.d[i + 1], atlas.d[i + 2])) mask[y * W + x] = 1;
}
const dil = new Uint8Array(W * H);
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (mask[y * W + x])
  for (let dy = -4; dy <= 4; dy++) for (let dx = -4; dx <= 4; dx++) {
    const nx = x + dx, ny = y + dy; if (nx >= 0 && ny >= 0 && nx < W && ny < H) dil[ny * W + nx] = 1;
  }

const seen = new Uint8Array(W * H);
const blobs: { x: number; y: number; w: number; h: number; area: number }[] = [];
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  if (!mask[y * W + x] || seen[y * W + x]) continue;
  const st = [[x, y]]; seen[y * W + x] = 1;
  let minX = x, maxX = x, minY = y, maxY = y, area = 0;
  while (st.length) {
    const [cx, cy] = st.pop()!; area++;
    minX = Math.min(minX, cx); maxX = Math.max(maxX, cx); minY = Math.min(minY, cy); maxY = Math.max(maxY, cy);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]] as const) {
      const nx = cx + dx, ny = cy + dy;
      if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
      if (mask[ny * W + nx] && !seen[ny * W + nx]) { seen[ny * W + nx] = 1; st.push([nx, ny]); }
    }
  }
  if (area > 900) blobs.push({ x: minX, y: minY, w: maxX - minX + 1, h: maxY - minY + 1, area });
}
blobs.sort((p, q) => q.area - p.area);
const picks = blobs.slice(0, 5);
const names = ['moss_candidate_0', 'moss_candidate_1', 'moss_candidate_2', 'moss_candidate_3', 'moss_candidate_4'];
const sheet = newImg(picks.length * 230, 240, [60, 60, 66, 255]);

for (let k = 0; k < picks.length; k++) {
  const bb = picks[k], pad = 6, spr = newImg(bb.w + pad * 2, bb.h + pad * 2);
  for (let y = 0; y < spr.h; y++) for (let x = 0; x < spr.w; x++) {
    const gx = bb.x + x - pad, gy = bb.y + y - pad;
    if (gx < 0 || gy < 0 || gx >= W || gy >= H) continue;
    const si = ((Y0 + gy) * atlas.w + (X0 + gx)) * 4, di = (y * spr.w + x) * 4;
    const r = atlas.d[si], g = atlas.d[si + 1], b = atlas.d[si + 2];
    let alpha = smooth(((g - b) - 14) / 26) * smooth((g - 20) / 16);
    if (alpha <= 0.02 && dil[gy * W + gx]) {
      const lum = 0.299 * r + 0.587 * g + 0.114 * b;
      const dc = Math.hypot(x - pad - bb.w / 2, y - pad - bb.h / 2);
      if (lum < 90 && dc < Math.max(bb.w, bb.h) / 2 + 5) alpha = 0.9;
    }
    spr.d[di] = r; spr.d[di + 1] = g; spr.d[di + 2] = b; spr.d[di + 3] = alpha * 255;
  }
  blit(sheet, spr, 10 + k * 230, 10);
  await save(spr, `${OUT}${names[k]}.png`);
}
// the three the tileset uses
await save(await load(`${OUT}moss_candidate_2.png`), `${OUT}moss_fern.png`);
await save(await load(`${OUT}moss_candidate_3.png`), `${OUT}moss_tuft.png`);
await save(await load(`${OUT}moss_candidate_4.png`), `${OUT}moss_star.png`);
await save(sheet, OUT + 'moss_candidates_sheet.png');
console.log('moss clumps', picks.length);
