extends SceneTree
## Checks the Demo 2.0 foreground layering: the painted terrain and platform art
## draw above the player. Captures the old and new order at the same spots.

const SCENE := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const OUT := "C:/Users/chase/AppData/Local/Temp/"

var scene: Node
var player: CharacterBody2D
var layout: Node2D
var terrain: Node2D
var ledges: Array[CanvasItem] = []
var front_foliage: CanvasItem
var lip: CanvasItem
var facade: CanvasItem
var interior: CanvasItem
var report := {}


func _initialize() -> void:
	call_deferred("run")


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	(root.get_texture().get_image() as Image).save_png(OUT + name + ".png")
	var canvas_point: Vector2 = root.get_canvas_transform() * player.global_position
	var texture_size: Vector2 = Vector2(root.get_texture().get_size())
	var factor := texture_size.x / root.get_visible_rect().size.x
	report["captures"] = report.get("captures", {})
	report["captures"][name] = {
		"player_world": str(player.global_position),
		"player_screen": str(canvas_point * factor),
		"factor": factor,
	}


func apply_old_order() -> void:
	terrain.z_index = -4
	for ledge in ledges:
		ledge.z_index = -4
	front_foliage.z_index = 2
	lip.z_index = 3
	facade.z_index = 4


func apply_new_order() -> void:
	terrain.z_index = 11
	for ledge in ledges:
		ledge.z_index = 11
	front_foliage.z_index = terrain.z_index + 1
	lip.z_index = terrain.z_index + 1
	facade.z_index = terrain.z_index + 2


func place_player(pos: Vector2, settle := 40) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	scene.get_node("Camera2D").reset_smoothing()
	await frames(settle)


func run() -> void:
	scene = load(SCENE).instantiate()
	var tutorial := scene.get_node_or_null("TutorialController")
	if tutorial != null:
		tutorial.tutorial_enabled = false
	var welcome := scene.get_node_or_null("PlaytestWelcome")
	if welcome != null:
		welcome.free()
	root.add_child(scene)
	current_scene = scene
	await frames(30)
	# Stop the route snap so review positions hold.
	scene.set_physics_process(false)
	player = scene.get_node("Player")
	layout = scene.get_node("WorldArt/PaintedChamberLayout")
	terrain = scene.get_node("WorldArt/PaintedChamberLayout/PaintedTerrain")
	ledges = [
		scene.get_node("WorldArt/PaintedChamberLayout/BlueUpperLongLedge"),
		scene.get_node("WorldArt/PaintedChamberLayout/BlueMiddleLongLedge"),
	]
	front_foliage = scene.get_node("WorldArt/PaintedChamberLayout/FoliageStamps/FrontFoliage")
	interior = scene.get_node("WorldArt/PaintedChamberLayout/WayfarersLoomIsland/Interior")
	lip = scene.get_node("WorldArt/PaintedChamberLayout/WayfarersLoomIsland/InteriorFloorLip")
	facade = scene.get_node("WorldArt/PaintedChamberLayout/WayfarersLoomIsland/Facade")
	report["layers"] = {
		"player": player.z_index,
		"terrain": terrain.z_index,
		"blue_ledges": ledges.map(func(ledge: CanvasItem) -> int: return ledge.z_index),
		"front_foliage": front_foliage.z_index,
		"island_interior": interior.z_index,
		"island_floor_lip": lip.z_index,
		"island_facade": facade.z_index,
		"back_foliage": layout.get_node("FoliageStamps/BackFoliage").z_index,
		"live_enemy": (
			(get_nodes_in_group("enemies")[0] as CanvasItem).z_index
			if not get_nodes_in_group("enemies").is_empty() else null
		),
	var button := root.get_node_or_null("DebugUI/DebugCanvas/PlayerLookToggle") as Button
	report["button_visible"] = button != null and button.visible

	# 1. Original spawn: the character stands on the collision terrain rim.
	await place_player(Vector2(3, -3612))
	report["spawn_position"] = str(player.global_position)
	apply_new_order()
	await capture("30_layers_new_spawn")
	apply_old_order()
	await capture("31_layers_old_spawn")
	apply_new_order()

	# 2. Nearest one-way ledge: standing on the slab, then sunk behind the slab.
	var stack := scene.get_node("WorldArt/PaintedChamberLayout/PlatformCollision")
	var best: CollisionPolygon2D = null
	var best_top := INF
	var best_x := 0.0
	var best_distance := INF
	for child in stack.get_children():
		var polygon := child as CollisionPolygon2D
		if polygon == null or polygon.polygon.size() < 4:
			continue
		var top_y := INF
		var left_x := INF
		var right_x := -INF
		for point in polygon.polygon:
			var world_point: Vector2 = stack.global_transform * point
			top_y = minf(top_y, world_point.y)
			left_x = minf(left_x, world_point.x)
			right_x = maxf(right_x, world_point.x)
		var ledge_x := (left_x + right_x) * 0.5
		var distance := Vector2(ledge_x, top_y).distance_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best = polygon
			best_top = top_y
			best_x = ledge_x
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	var foot_offset: float = collider.position.y + collider.shape.get_rect().end.y
	report["foot_offset"] = foot_offset
	if best != null:
		report["platform"] = {"name": best.name, "top_y": best_top, "x": best_x}
		await place_player(Vector2(best_x, best_top - foot_offset - 1.0))
		report["on_platform_position"] = str(player.global_position)
		apply_new_order()
		await capture("32_layers_new_on_platform")
		apply_old_order()
		await capture("33_layers_old_on_platform")
		apply_new_order()
		player.set_physics_process(false)
		await place_player(Vector2(best_x, best_top + 40.0), 2)
		apply_new_order()
		await capture("34_layers_new_behind_platform")
		apply_old_order()
		await capture("35_layers_old_behind_platform")
		apply_new_order()
		player.set_physics_process(true)

	# 3. Hub workshop: the character stands inside the island on its sill.
	await place_player(Vector2(0, 2880.0 - foot_offset - 1.0))
	apply_new_order()
	await capture("36_layers_new_island")
	report["island_position"] = str(player.global_position)

	FileAccess.open(OUT + "verify_demo_layers_report.json", FileAccess.WRITE).store_string(JSON.stringify(report, "\t"))
	print("VERIFY_LAYERS_DONE ", JSON.stringify(report))
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
