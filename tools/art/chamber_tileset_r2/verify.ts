/**
 * Structural check of the delivered tileset. Godot is not required: this parses the
 * .tres and cross-checks it against layout.json and the atlas dimensions, so indices,
 * peering bits, collision and file paths cannot silently disagree.
 *
 *   bun run verify.ts
 */
import { Jimp } from 'jimp';

const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const fails: string[] = [];
const ok = (cond: boolean, msg: string) => { if (!cond) fails.push(msg); };

const layout = JSON.parse(await Bun.file(OUT + 'tileset_r2_layout.json').text());
const tresText = await Bun.file(OUT + 'cotfw_chamber_tileset_r2.tres').text();

/* ---- atlas geometry ---- */
const expected: [string, number, number][] = [
  ['cotfw_tileset_r2_ground_256.png', 8, 6],
  ['cotfw_tileset_r2_structures_256.png', 6, 2],
  ['cotfw_tileset_r2_detail_256.png', 6, 3],
];
for (const [file, cols, rows] of expected) {
  const im = await Jimp.read(OUT + file);
  ok(im.bitmap.width === cols * 256 && im.bitmap.height === rows * 256,
    `${file} is ${im.bitmap.width}x${im.bitmap.height}, expected ${cols * 256}x${rows * 256}`);
}

/* ---- ground masks ---- */
const canon = (b: number) => {
  const N = b & 1, E = b & 2, S = b & 4, W = b & 8;
  if (!(N && E)) b &= ~16;
  if (!(E && S)) b &= ~32;
  if (!(S && W)) b &= ~64;
  if (!(W && N)) b &= ~128;
  return b;
};
const masks: number[] = layout.ground.map((t: any) => t.mask);
ok(masks.length === 47, `ground has ${masks.length} tiles, expected 47`);
ok(new Set(masks).size === 47, 'ground masks are not unique');
for (const m of masks) ok(canon(m) === m, `mask ${m} is not canonical`);

const cells = new Set<string>();
for (const t of layout.ground) {
  ok(t.x >= 0 && t.x < 8 && t.y >= 0 && t.y < 6, `ground cell ${t.x},${t.y} outside the atlas`);
  const key = `${t.x}:${t.y}`;
  ok(!cells.has(key), `duplicate ground cell ${key}`);
  cells.add(key);
}
ok(cells.size === 47, `ground occupies ${cells.size} cells, expected 47`);

/* ---- .tres resource block ---- */
ok(tresText.includes('[gd_resource type="TileSet" format=3]'), 'missing TileSet header');
ok(tresText.includes('tile_size = Vector2i(256, 256)'), 'wrong tile_size');
ok(tresText.includes('terrain_set_0/mode = 0'), 'terrain mode is not Match Corners and Sides');
ok(tresText.includes('physics_layer_0/collision_layer = 1'), 'wrong collision layer');

const extPaths = [...tresText.matchAll(/\[ext_resource type="Texture2D" path="([^"]+)"/g)].map((m) => m[1]);
ok(extPaths.length === 3, `expected 3 atlas sources, found ${extPaths.length}`);
for (const p of extPaths) {
  const rel = p.replace('res://Assets/chamber_of_first_weave/TilesR2/', '');
  ok(await Bun.file(OUT + rel).exists(), `missing texture ${p}`);
}

/* ---- per-tile entries ---- */
const peerOf: Record<string, number> = {
  top_side: 1, right_side: 2, bottom_side: 4, left_side: 8,
  top_right_corner: 16, bottom_right_corner: 32, bottom_left_corner: 64, top_left_corner: 128,
};
const sections = tresText.split('[sub_resource type="TileSetAtlasSource"');
ok(sections.length === 4, `expected 3 atlas sources, found ${sections.length - 1}`);
const [groundSec, structSec, detailSec] = sections.slice(1);

for (const t of layout.ground) {
  const base = `${t.x}:${t.y}/0`;
  ok(groundSec.includes(`${base} = 0`), `ground tile ${base} missing`);
  ok(groundSec.includes(`${base}/terrain_set = 0`), `ground tile ${base} has no terrain`);
  ok(groundSec.includes(`${base}/physics_layer_0/polygon_0/points = PackedVector2Array(-128, -128, 128, -128, 128, 128, -128, 128)`),
    `ground tile ${base} collision is not a full 256 box`);
  const popcount = (v: number) => [1, 2, 4, 8, 16, 32, 64, 128].filter((b) => v & b).length;
  let drawn = 0;
  for (const [name, bit] of Object.entries(peerOf)) {
    const has = groundSec.includes(`${base}/terrains_peering_bit/${name} = 0`);
    ok(has === Boolean(t.mask & bit), `mask ${t.mask}: peering bit ${name} is ${has ? 'set' : 'missing'}`);
    if (has) drawn++;
  }
  ok(drawn === popcount(t.mask), `mask ${t.mask}: ${drawn} peering bits, expected ${popcount(t.mask)}`);
}

for (const [name, at] of Object.entries<any>(layout.structure)) {
  const base = `${at.x}:${at.y}/0`;
  ok(structSec.includes(`${base} = 0`), `structure tile ${name} (${base}) missing`);
  ok(structSec.includes(`${base}/physics_layer_0/polygon_0/points`), `structure tile ${name} has no collision`);
  if (name.startsWith('one_way_')) {
    ok(structSec.includes(`${base}/physics_layer_0/polygon_0/one_way = true`), `${name} is not one-way`);
    ok(structSec.includes(`${base}/physics_layer_0/polygon_0/one_way_margin`), `${name} has no one-way margin`);
  }
}
ok(Object.keys(layout.structure).length === 12, `structure has ${Object.keys(layout.structure).length} tiles, expected 12`);

for (const [name, at] of Object.entries<any>(layout.detail)) {
  const base = `${at.x}:${at.y}/0`;
  ok(detailSec.includes(`${base} = 0`), `detail tile ${name} (${base}) missing`);
  ok(!detailSec.includes(`${base}/physics_layer_0`), `detail tile ${name} should have no collision`);
}
ok(Object.keys(layout.detail).length === 13, `detail has ${Object.keys(layout.detail).length} tiles, expected 13`);

const totalTiles = (tresText.match(/^\d+:\d+\/0 = 0$/gm) || []).length;
ok(totalTiles === 72, `${totalTiles} tile entries, expected 72 (47 + 12 + 13)`);

/* ---- report ---- */
if (fails.length) {
  console.error(`FAIL (${fails.length})`);
  for (const f of fails) console.error('  -', f);
  process.exit(1);
}
console.log(`PASS  47 ground (all masks canonical, peers and 256 px collision)  |  12 structure (6 ramps, 3 one-way, 3 ceilings)  |  13 detail (no collision)`);
console.log(`      ${totalTiles} tile entries, 3 atlas sources, textures present at 256 px`);
