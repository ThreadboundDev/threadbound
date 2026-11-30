/**
 * Review sheet: every tile in the kit at 128 px on a dark backing.
 * Writes Assets/chamber_of_first_weave/TilesR2/tileset_r2_reference_sheet.png
 */
import { Jimp } from 'jimp';

const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const g = await Jimp.read(OUT + 'cotfw_tileset_r2_ground_256.png');
const s = await Jimp.read(OUT + 'cotfw_tileset_r2_structures_256.png');
const d = await Jimp.read(OUT + 'cotfw_tileset_r2_detail_256.png');

const S = 128, pad = 8;
const W = 8 * S + 9 * pad;
const H = 6 * S + pad + 2 * S + 3 * S + 6 * pad;
const sheet = new Jimp({ width: W, height: H, color: 0x14141aff });

const place = (src: typeof g, cols: number, rows: number, ox: number, oy: number) => {
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
    const t = src.clone().crop({ x: x * 256, y: y * 256, w: 256, h: 256 }).resize({ w: S, h: S });
    sheet.composite(t, ox + x * S, oy + y * S);
  }
};
place(g, 8, 6, pad, pad);
place(s, 6, 2, pad, pad + 6 * S + pad);
place(d, 6, 3, pad, pad + 6 * S + pad + 2 * S + pad);

await sheet.write(OUT + 'tileset_r2_reference_sheet.png');
console.log('sheet', sheet.bitmap.width, sheet.bitmap.height);
