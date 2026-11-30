# Headless in-engine check for the Chamber R2 tileset.
#
#   godot --headless --path . -s res://tools/art/chamber_tileset_r2/godot_check.gd
#
# (Close the editor first: Godot does not like two instances on one project.)
#
# It loads the shipped TileSet, asserts the source/tile/terrain/collision structure,
# then paints a 12x12 region with a one-cell hole using the terrain tool and verifies
# that every auto-chosen tile's peering bits match its actual neighbours. That is the
# "does it autotile without gaps" check that cannot be done by reading the .tres.
extends SceneTree

const TILESET_PATH := "res://Assets/chamber_of_first_weave/TilesR2/cotfw_chamber_tileset_r2.tres"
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

	# paint with the terrain tool and read back what it chose
	var layer := TileMapLayer.new()
	layer.tile_set = ts
	get_root().add_child(layer)

	var cells: Array[Vector2i] = []
	for x in range(-6, 6):
		for y in range(-6, 6):
			if x == 2 and y == 2:  # one-cell hole: exercises concave corners
				continue
			cells.append(Vector2i(x, y))
	layer.set_cells_terrain_connect(cells, 0, 0, true)

	var present := {}
	for c in cells:
		present[c] = true

	var neighbours := [
		TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
		TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
		TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
		TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	]

	var missing := 0
	var mismatch := 0
	var wrong_source := 0
	var used := {}
	for c in cells:
		var sid := layer.get_cell_source_id(c)
		var co := layer.get_cell_atlas_coords(c)
		if sid == -1:
			missing += 1
			continue
		if sid != 0:
			wrong_source += 1
			continue
		used[co] = true
		var set_n := present.has(c + Vector2i(0, -1))
		var set_e := present.has(c + Vector2i(1, 0))
		var set_s := present.has(c + Vector2i(0, 1))
		var set_w := present.has(c + Vector2i(-1, 0))
		var want := 0
		if set_n: want += 1
		if set_e: want += 1
		if set_s: want += 1
		if set_w: want += 1
		if set_n and set_e and present.has(c + Vector2i(1, -1)): want += 1
		if set_e and set_s and present.has(c + Vector2i(1, 1)): want += 1
		if set_s and set_w and present.has(c + Vector2i(-1, 1)): want += 1
		if set_w and set_n and present.has(c + Vector2i(-1, -1)): want += 1
		var td := (ts.get_source(sid) as TileSetAtlasSource).get_tile_data(co, 0)
		var got := 0
		for nb in neighbours:
			if td.get_terrain_peering_bit(nb) >= 0:
				got += 1
		if got != want:
			mismatch += 1
			if mismatch <= 5:
				print("  mismatch at ", c, " tile=", co, " peering=", got, " expected=", want)

	if missing != 0:
		_fail("%d painted cells came back empty" % missing)
	if wrong_source != 0:
		_fail("%d painted cells used a non-terrain source" % wrong_source)
	if mismatch != 0:
		_fail("%d painted cells have peering bits that do not match their neighbours" % mismatch)
	print("autotile: ", cells.size(), " cells, ", used.size(), " distinct tiles, ", mismatch, " peering mismatches")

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
