extends Node2D

const SAVE_POINT_PATHS: Array[NodePath] = [
	^"WorldArt/Rooms/TutorialArea/SavePoints/BlossomOfEryndor3",
	^"WorldArt/Rooms/RedWing/SavePoints/BlossomOfEryndor3",
	^"WorldArt/Rooms/BlueWing/SavePoints/BlossomOfEryndor2",
	^"WorldArt/Rooms/YellowWing/SavePoints/BlossomOfEryndor4",
	^"WorldArt/Rooms/MerchantRoom/SavePoints/BlossomOfEryndor",
	^"WorldArt/Rooms/BossArena/SavePoints/BlossomOfEryndor",
]
const OLD_SAVE_POINTS: Array[Vector2] = [
	Vector2(0, -4577), Vector2(-4158, -723), Vector2(3337, -473),
	Vector2(-3707, 4397), Vector2(7424, 1063), Vector2(768, 4381),
]

@onready var player: CharacterBody2D = $Player
@onready var main_route: CollisionPolygon2D = $WorldArt/PaintedChamberLayout/TerrainCollision/RoomContour1


func _ready() -> void:
	$WorldArt/PaintedChamberLayout/FoliageStamps/FrontFoliage.z_index = player.z_index + 1
	$WorldArt/PaintedChamberLayout/WayfarersLoomIsland/Facade.z_index = player.z_index + 2
	_restore_checkpoint_on_painted_route.call_deferred()


func _restore_checkpoint_on_painted_route() -> void:
	if not DemoProgress.has_checkpoint() or DemoProgress.get_checkpoint_scene_path() != scene_file_path:
		return
	var saved_position := DemoProgress.get_checkpoint_position()
	var safe_index := 0
	var old_distance := INF
	var new_distance := INF
	for i in SAVE_POINT_PATHS.size():
		var point := get_node(SAVE_POINT_PATHS[i]) as Node2D
		var arrival := point.global_position + Vector2(0, -76)
		new_distance = minf(new_distance, saved_position.distance_to(arrival))
		var distance := saved_position.distance_to(OLD_SAVE_POINTS[i] + Vector2(0, -76))
		if distance < old_distance:
			old_distance = distance
			safe_index = i
	# Saves from the previous layout use the same scene path and blossom ID.
	# Retain safe current positions and move old anchors to their matching blossom.
	if _fits_connected_route(saved_position) and (old_distance > 180 or new_distance <= old_distance + 72):
		return
	var target := get_node(SAVE_POINT_PATHS[safe_index]) as Node2D
	player.global_position = target.global_position + Vector2(0, -76)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	$Camera2D.reset_smoothing()


func _fits_connected_route(world_position: Vector2) -> bool:
	var center := main_route.to_local(world_position)
	for offset in [Vector2(-22, -48), Vector2(22, -48), Vector2(-22, 52), Vector2(22, 52)]:
		if not Geometry2D.is_point_in_polygon(center + offset, main_route.polygon):
			return false
	return true
