/**
 * Review sheet: all 47 masks at 128 px, in mask order, on a dark backing.
 * Writes blue_ground_tileset_reference_sheet.png
 */
import { T, load, newImg, blit, crop, resize, save } from './img';

const OUT = '../../../Assets/BlueBiome/Art/Ground/Tileset/';
const layout = await Bun.file(OUT + 'blue_ground_tileset_layout.json').json();
const atlas = await load(OUT + layout.atlas);

const S = 128, G = 6, PAD = 8;
const sheet = newImg(8 * (S + G) + PAD * 2 - G, 6 * (S + G) + PAD * 2 - G, [10, 16, 22, 255]);
for (const t of layout.ground) {
  const tile = crop(atlas, t.x * T, t.y * T, T, T);
  blit(sheet, resize(tile, S, S), PAD + t.x * (S + G), PAD + t.y * (S + G));
}
await save(sheet, OUT + 'blue_ground_tileset_reference_sheet.png');
console.log('sheet', sheet.w, sheet.h);
