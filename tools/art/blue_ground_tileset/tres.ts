import { writeText } from './img';
import { PEER_BITS } from './tiles';

/**
 * Writes the Godot 4 TileSet from the same layout.json the atlas was painted from,
 * so cell indices, peering bits and collision cannot drift away from the art.
 */
const OUT = '../../../Assets/BlueBiome/Art/Ground/Tileset/';
const RES = 'res://Assets/BlueBiome/Art/Ground/Tileset/';
const layout = JSON.parse(await Bun.file(OUT + 'blue_ground_tileset_layout.json').text());
const T = layout.tileSize;

const peers = (bits: number) => Object.entries(PEER_BITS).filter(([, b]) => bits & b).map(([name]) => name);
const box = `PackedVector2Array(${-T / 2}, ${-T / 2}, ${T / 2}, ${-T / 2}, ${T / 2}, ${T / 2}, ${-T / 2}, ${T / 2})`;

const lines: string[] = [];
lines.push('[gd_resource type="TileSet" format=3]');
lines.push('');
lines.push(`[ext_resource type="Texture2D" path="${RES}${layout.atlas}" id="1_ground"]`);
lines.push('');
lines.push('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_blue_ground"]');
lines.push('texture = ExtResource("1_ground")');
lines.push(`texture_region_size = Vector2i(${T}, ${T})`);
for (const t of layout.ground) {
  const base = `${t.x}:${t.y}/0`;
  lines.push(`${base} = 0`);
  lines.push(`${base}/terrain_set = 0`);
  lines.push(`${base}/physics_layer_0/polygon_0/points = ${box}`);
  for (const peer of peers(t.mask)) lines.push(`${base}/terrains_peering_bit/${peer} = 0`);
}
lines.push('');
lines.push('[resource]');
lines.push(`tile_size = Vector2i(${T}, ${T})`);
lines.push('physics_layer_0/collision_layer = 1');
lines.push('terrain_set_0/mode = 0');
lines.push('terrain_set_0/terrain_0/name = "Blue Slate Ground"');
lines.push('terrain_set_0/terrain_0/color = Color(0.239, 0.388, 0.502, 1)');
lines.push('sources/0 = SubResource("TileSetAtlasSource_blue_ground")');
lines.push('');

writeText(OUT + 'blue_ground_tileset_256.tres', lines.join('\n'));
console.log('tres written', lines.length, 'lines');
