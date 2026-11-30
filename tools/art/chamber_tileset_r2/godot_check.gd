# Headless in-engine check for the Chamber R2 tileset.
#
#   godot --headless --path . -s res://tools/art/chamber_tileset_r2/godot_check.gd
#
# (Close the editor first: Godot does not like two instances on one project.)
#
# It loads the shipped TileSet, asserts the source/tile/terrain/collision structure,
# then asks the terrain tool to paint every one of the 47 ground masks from
# layout.json and compares what it chose — atlas cell and every peering side — with
# what the layout says. Finally it paints a 12x12 region with a hole to confirm a
# bulk paint works. That is the "does it autotile without gaps" check that cannot be
# done by reading the .tres.
extends SceneTree

const TILESET_PATH := "res://Assets/chamber_of_first_weave/TilesR2/cotfw_chamber_tileset_r2.tres"
const LAYOUT_PATH := "res://Assets/chamber_of_first_weave/TilesR2/tileset_r2_layout.json"
const EXPECTED_TILE_SIZE := Vector2i(256, 256)
const EXPECTED_SOURCES := [47, 12, 17]

var failures := 0

func _fail(msg: String) -> void:
	failures += 1
	print("FAIL: ", msg)

func _initialize() -> void:
	var ts: TileSet = load(TILESET_PATH)
	if ts == null:
		_fail("tileset did not load")
		quit(1)
		return

	if ts.tile_size != EXPECTED_TILE_SIZE:
		_fail("tile_size is %s, expected %s" % [ts.tile_size, EXPECTED_TILE_SIZE])
	if ts.get_source_count() != 3:
		_fail("source count is %d, expected 3" % ts.get_source_count())
	if ts.get_terrain_sets_count() != 1:
		_fail("terrain set count is %d, expected 1" % ts.get_terrain_sets_count())
	else:
		if ts.get_terrain_set_mode(0) != TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES:
			_fail("terrain mode is %d, expected Match Corners and Sides" % ts.get_terrain_set_mode(0))
		if ts.get_terrains_count(0) != 1:
			_fail("terrain count is %d, expected 1" % ts.get_terrains_count(0))
	if ts.get_physics_layers_count() != 1:
		_fail("physics layer count is %d, expected 1" % ts.get_physics_layers_count())

	var total := 0
	for i in ts.get_source_count():
		var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
		if src == null:
			_fail("source %d is not an atlas source" % i)
			continue
		if src.texture == null:
			_fail("source %d has no texture" % i)
		if src.texture_region_size != EXPECTED_TILE_SIZE:
			_fail("source %d region is %s" % [i, src.texture_region_size])
		var n := src.get_tiles_count()
		total += n
		if i < EXPECTED_SOURCES.size() and n != EXPECTED_SOURCES[i]:
			_fail("source %d has %d tiles, expected %d" % [i, n, EXPECTED_SOURCES[i]])
	print("tiles: ", total, " across ", ts.get_source_count(), " sources, size ", ts.tile_size)

	# every ground tile needs a full-tile collision box
	var src0 := ts.get_source(ts.get_source_id(0)) as TileSetAtlasSource
	for i in src0.get_tiles_count():
		var id := src0.get_tile_id(i)
		var d := src0.get_tile_data(id, 0)
		if d.get_collision_polygons_count(0) != 1:
			_fail("ground tile %s has %d collision polygons" % [id, d.get_collision_polygons_count(0)])
			break
		var pts := d.get_collision_polygon_points(0, 0)
		if pts.size() != 4 or not pts.has(Vector2(-128, -128)) or not pts.has(Vector2(128, 128)):
			_fail("ground tile %s collision is not a full 256 box: %s" % [id, pts])
			break

	var layout_text := FileAccess.get_file_as_string(LAYOUT_PATH)
	var layout = JSON.parse_string(layout_text)
	if layout == null:
		_fail("layout.json did not parse")
		quit(1)
		return
	var ground: Array = layout["ground"]
	if ground.size() != 47:
		_fail("layout has %d ground tiles, expected 47" % ground.size())

	var layer := TileMapLayer.new()
	layer.tile_set = ts
	get_root().add_child(layer)

	# our mask bit -> neighbour offset
	var offsets := {
		1: Vector2i(0, -1), 2: Vector2i(1, 0), 4: Vector2i(0, 1), 8: Vector2i(-1, 0),
		16: Vector2i(1, -1), 32: Vector2i(1, 1), 64: Vector2i(-1, 1), 128: Vector2i(-1, -1),
	}
	# Godot's peering enum -> our mask bit
	var peering := {
		TileSet.CELL_NEIGHBOR_TOP_SIDE: 1, TileSet.CELL_NEIGHBOR_RIGHT_SIDE: 2,
		TileSet.CELL_NEIGHBOR_BOTTOM_SIDE: 4, TileSet.CELL_NEIGHBOR_LEFT_SIDE: 8,
		TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER: 16, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER: 32,
		TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER: 64, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER: 128,
	}

	# ask the terrain tool for each neighbourhood and compare the answer with layout.json
	var checked := 0
	var isolated := 0
	var coords_used := {}
	for entry in ground:
		var mask: int = entry["mask"]
		var want := Vector2i(entry["x"], entry["y"])
		var cells: Array[Vector2i] = [Vector2i.ZERO]
		for bit in offsets:
			if mask & bit:
				cells.append(offsets[bit])
		layer.clear()
		layer.set_cells_terrain_connect(cells, 0, 0, true)
		var sid := layer.get_cell_source_id(Vector2i.ZERO)
		if mask == 0:
			# an isolated 1x1 block has no terrain neighbours, so the tool leaves the
			# cell empty even though the tile exists; it has to be placed by hand
			isolated += 1
			if sid != -1:
				_fail("mask 0 unexpectedly painted (source %d)" % sid)
			continue
		if sid != 0:
			_fail("mask %d painted source %d, expected 0" % [mask, sid])
			continue
		var co := layer.get_cell_atlas_coords(Vector2i.ZERO)
		if co != want:
			_fail("mask %d painted cell %s, expected %s" % [mask, co, want])
			continue
		coords_used[co] = true
		var td := (ts.get_source(sid) as TileSetAtlasSource).get_tile_data(co, 0)
		for nb in peering:
			var has := td.get_terrain_peering_bit(nb) >= 0
			var should: bool = (mask & int(peering[nb])) != 0
			if has != should:
				_fail("mask %d: peering bit %d is %s" % [mask, nb, "set" if has else "missing"])
				break
		checked += 1
	if isolated != 1:
		_fail("%d unselectable masks, expected exactly 1 (the isolated block)" % isolated)
	print("masks: ", checked, "/", ground.size(), " auto-select at the layout cell with matching peering sides; ",
		isolated, " isolated block must be placed by hand")

	# a bulk paint over a region with a hole: concave corners, long edges, interior
	layer.clear()
	var block: Array[Vector2i] = []
	for x in range(-6, 6):
		for y in range(-6, 6):
			if x == 2 and y == 2:
				continue
			block.append(Vector2i(x, y))
	layer.set_cells_terrain_connect(block, 0, 0, true)
	var missing := 0
	var wrong_source := 0
	for c in block:
		var sid := layer.get_cell_source_id(c)
		if sid == -1:
			missing += 1
		elif sid != 0:
			wrong_source += 1
	if missing != 0:
		_fail("%d painted cells came back empty" % missing)
	if wrong_source != 0:
		_fail("%d painted cells used a non-terrain source" % wrong_source)
	print("bulk paint: ", block.size(), " cells, ", missing, " empty, ", coords_used.size(), " distinct tiles")

	# one-way strips must be exactly as thick as the art
	var src1 := ts.get_source(ts.get_source_id(1)) as TileSetAtlasSource
	var one_ways := 0
	for i in src1.get_tiles_count():
		var id := src1.get_tile_id(i)
		var d := src1.get_tile_data(id, 0)
		if d.get_collision_polygons_count(0) == 0 or not d.is_collision_polygon_one_way(0, 0):
			continue
		one_ways += 1
		var pts := d.get_collision_polygon_points(0, 0)
		var ys: Array[float] = []
		for p in pts:
			ys.append(p.y)
		var thickness: float = ys.max() - ys.min()
		if absf(thickness - 64.0) > 1.0:
			_fail("one-way tile %s is %f px thick, expected 64" % [id, thickness])
	if one_ways != 3:
		_fail("%d one-way tiles, expected 3" % one_ways)
	print("one-way strips: ", one_ways, " at 64 px")

	if failures == 0:
		print("PASS: tileset loads and autotiles correctly in Godot")
		quit(0)
	else:
		print("FAILED: ", failures, " problem(s)")
		quit(1)
