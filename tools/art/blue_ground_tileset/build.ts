/**
 * Blue Biome ground tileset builder.
 *
 * Output (Assets/BlueBiome/Art/Ground/Tileset/)
 *   blue_ground_tileset_256.png   8 x 6 atlas, 47 autotile masks
 *   blue_ground_tileset_layout.json
 *
 * Run: bun run build
 */
import { T, blit, newImg, save, writeText } from './img';
import { StoneBase, stoneBase } from './stone';
import { canonMask, maskFromBits, renderTile } from './tiles';

export const OUT = '../../../Assets/BlueBiome/Art/Ground/Tileset/';
const ATLAS = 'blue_ground_tileset_256.png';

/* Every reachable combination of solid neighbours, ordered so the atlas reads
 * from the most enclosed tile to the most exposed one. */
const uniq: number[] = [];
for (let i = 0; i < 256; i++) {
  const c = canonMask(i);
  if (!uniq.includes(c)) uniq.push(c);
}
const pc = (v: number) => (v & 1 ? 1 : 0) + (v & 2 ? 1 : 0) + (v & 4 ? 1 : 0) + (v & 8 ? 1 : 0);
const dc = (v: number) => (v & 16 ? 1 : 0) + (v & 32 ? 1 : 0) + (v & 64 ? 1 : 0) + (v & 128 ? 1 : 0);
const order = uniq.slice().sort((a, b) => pc(b) - pc(a) || dc(b) - dc(a) || a - b);
if (order.length !== 47) throw new Error(`expected 47 blob masks, got ${order.length}`);

const COLS = 8, ROWS = 6;
const atlas = newImg(COLS * T, ROWS * T);
const base: StoneBase = stoneBase(7);
const ground = order.map((mask, i) => {
  const x = i % COLS, y = Math.floor(i / COLS);
  blit(atlas, renderTile(maskFromBits(mask), base, mask), x * T, y * T);
  return { x, y, mask };
});

await save(atlas, OUT + ATLAS);

writeText(OUT + 'blue_ground_tileset_layout.json', JSON.stringify({
  tileSize: T,
  columns: COLS,
  rows: ROWS,
  atlas: ATLAS,
  copingBand: 30,
  tileCount: 47,
  maskBits: {
    top_side: 1, right_side: 2, bottom_side: 4, left_side: 8,
    top_right_corner: 16, bottom_right_corner: 32, bottom_left_corner: 64, top_left_corner: 128,
  },
  note: 'A set bit means that neighbour is solid (connected). 47 canonical masks.',
  ground,
}, null, 2));

console.log(`built ${ground.length} ground tiles, atlas ${COLS * T}x${ROWS * T}`);
