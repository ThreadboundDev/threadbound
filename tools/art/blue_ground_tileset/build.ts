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
import { BW } from './moss';
import { OUT } from './paths';
import { StoneBase, stoneBase } from './stone';
import { PEER_BITS, canonMask, maskFromBits, renderTile } from './tiles';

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
  copingBand: BW,
  // Written from the same table the TileSet builder reads, so the delivered JSON and
  // the .tres cannot disagree about which bit is which neighbour.
  maskBits: PEER_BITS,
  note: 'A set bit means that neighbour is solid (connected). 47 canonical masks.',
  ground,
}, null, 2));

console.log(`built ${ground.length} ground tiles, atlas ${COLS * T}x${ROWS * T}`);
