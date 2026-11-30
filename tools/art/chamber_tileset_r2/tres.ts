/**
 * Writes the Godot 4 TileSet from tileset_r2_layout.json, so tile indices, terrain
 * peering bits and collision polygons can never drift apart.
 */
const OUT = '../../../Assets/chamber_of_first_weave/TilesR2/';
const layout = JSON.parse(await Bun.file(OUT + 'tileset_r2_layout.json').text());
const T = layout.tileSize;

const bitsToPeer = (bits: number): string[] => {
  const out: string[] = [];
  if (bits & 1) out.push('top_side');
  if (bits & 2) out.push('right_side');
  if (bits & 4) out.push('bottom_side');
  if (bits & 8) out.push('left_side');
  if (bits & 16) out.push('top_right_corner');
  if (bits & 32) out.push('bottom_right_corner');
  if (bits & 64) out.push('bottom_left_corner');
  if (bits & 128) out.push('top_left_corner');
  return out;
};
const rect = (x0: number, y0: number, x1: number, y1: number) => `PackedVector2Array(${x0}, ${y0}, ${x1}, ${y0}, ${x1}, ${y1}, ${x0}, ${y1})`;

const lines: string[] = [];
lines.push('[gd_resource type="TileSet" format=3]');
lines.push('');
lines.push('[ext_resource type="Texture2D" path="res://Assets/chamber_of_first_weave/TilesR2/cotfw_tileset_r2_ground_256.png" id="1_ground"]');
lines.push('[ext_resource type="Texture2D" path="res://Assets/chamber_of_first_weave/TilesR2/cotfw_tileset_r2_structures_256.png" id="2_structures"]');
lines.push('[ext_resource type="Texture2D" path="res://Assets/chamber_of_first_weave/TilesR2/cotfw_tileset_r2_detail_256.png" id="3_detail"]');
lines.push('');

/* ---- ground source ---- */
lines.push('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_r2_ground"]');
lines.push('texture = ExtResource("1_ground")');
lines.push(`texture_region_size = Vector2i(${T}, ${T})`);
for (const t of layout.ground) {
  const base = `${t.x}:${t.y}/0`;
  lines.push(`${base} = 0`);
  lines.push(`${base}/terrain_set = 0`);
  lines.push(`${base}/physics_layer_0/polygon_0/points = ${rect(-128, -128, 128, 128)}`);
  for (const peer of bitsToPeer(t.mask)) lines.push(`${base}/terrains_peering_bit/${peer} = 0`);
}
lines.push('');

/* ---- structure source ---- */
lines.push('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_r2_structures"]');
lines.push('texture = ExtResource("2_structures")');
lines.push(`texture_region_size = Vector2i(${T}, ${T})`);

const slopeShape = (y0: number, y1: number) => {
  // surface height measured from the top of the tile, in pixels; convert to tile-centred coords
  const lx = -T / 2, rx = T / 2;
  const ly = y0 - T / 2, ry = y1 - T / 2;
  return `PackedVector2Array(${lx}, ${ly}, ${rx}, ${ry}, ${rx}, ${T / 2}, ${lx}, ${T / 2})`;
};
const slopePts: Record<string, string> = {
  slope_45_ur: slopeShape(0, T),
  slope_45_ul: slopeShape(T, 0),
  slope_gentle_ur_low: slopeShape(0, 128),
  slope_gentle_ur_high: slopeShape(128, 0),
  slope_gentle_ul_low: slopeShape(T, 128),
  slope_gentle_ul_high: slopeShape(128, T),
};
for (const [name, at] of Object.entries<any>(layout.structure)) {
  const base = `${at.x}:${at.y}/0`;
  lines.push(`${base} = 0`);
  if (name.startsWith('slope_')) {
    const pts = slopePts[name];
    if (pts) lines.push(`${base}/physics_layer_0/polygon_0/points = ${pts}`);
  } else if (name.startsWith('one_way_')) {
    lines.push(`${base}/physics_layer_0/polygon_0/points = ${rect(-124, -124, 124, -84)}`);
    lines.push(`${base}/physics_layer_0/polygon_0/one_way = true`);
    lines.push(`${base}/physics_layer_0/polygon_0/one_way_margin = 8.0`);
  } else if (name.startsWith('ceiling_')) {
    lines.push(`${base}/physics_layer_0/polygon_0/points = ${rect(-128, -128, 128, 128)}`);
  }
}
lines.push('');

/* ---- detail source (no collision) ---- */
lines.push('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_r2_detail"]');
lines.push('texture = ExtResource("3_detail")');
lines.push(`texture_region_size = Vector2i(${T}, ${T})`);
for (const at of Object.values<any>(layout.detail)) {
  lines.push(`${at.x}:${at.y}/0 = 0`);
}
lines.push('');

lines.push('[resource]');
lines.push(`tile_size = Vector2i(${T}, ${T})`);
lines.push('physics_layer_0/collision_layer = 1');
lines.push('terrain_set_0/mode = 0');
lines.push('terrain_set_0/terrain_0/name = "Chamber Stone"');
lines.push('terrain_set_0/terrain_0/color = Color(0.42, 0.36, 0.22, 1)');
lines.push('sources/0 = SubResource("TileSetAtlasSource_r2_ground")');
lines.push('sources/1 = SubResource("TileSetAtlasSource_r2_structures")');
lines.push('sources/2 = SubResource("TileSetAtlasSource_r2_detail")');
lines.push('');

await Bun.write(OUT + 'cotfw_chamber_tileset_r2.tres', lines.join('\n'));
console.log('tres written', lines.length, 'lines');
