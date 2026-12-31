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
const CONTINUE_CHECKPOINT := &"continue_painted_checkpoint"
const CHECKPOINT_OFFSET := Vector2(0, -76)
const OUTSIDE_GRACE := 0.15

@onready var player: CharacterBody2D = $Player
@onready var main_route: CollisionPolygon2D = $WorldArt/PaintedChamberLayout/TerrainCollision/RoomContour1
@onready var playable_rooms: Array[CollisionPolygon2D] = [
	main_route,
	$WorldArt/PaintedChamberLayout/TerrainCollision/RoomContour2,
	$WorldArt/PaintedChamberLayout/TerrainCollision/RoomContour3,
]
@onready var terrain: Node2D = $WorldArt/PaintedChamberLayout/PaintedTerrain

const WovenChamber := preload("res://Src/Environment/World/woven_chamber.gd")
var woven: WovenChamber
var _opening_position: Vector2
var _resume_checkpoint := false
var _last_safe_position: Vector2
var _outside_time := 0.0


func _enter_tree() -> void:
	_opening_position = ($Player as Node2D).global_position
	_resume_checkpoint = get_tree().has_meta(CONTINUE_CHECKPOINT)
	get_tree().remove_meta(CONTINUE_CHECKPOINT)


func should_resume_checkpoint() -> bool:
	return _resume_checkpoint and DemoProgress.has_checkpoint() \
		and DemoProgress.get_checkpoint_scene_path() == scene_file_path


func _ready() -> void:
	_last_safe_position = _opening_position
	if not should_resume_checkpoint():
		_place_player(_opening_position)
	# Front layers sit above the painted terrain, so the terrain draw order stays
	# fixed even when the player layer changes.
	$WorldArt/PaintedChamberLayout/FoliageStamps/FrontFoliage.z_index = terrain.z_index + 1
	$WorldArt/PaintedChamberLayout/WayfarersLoomIsland/InteriorFloorLip.z_index = terrain.z_index + 1
	$WorldArt/PaintedChamberLayout/WayfarersLoomIsland/Facade.z_index = terrain.z_index + 2
	# The terrain covers the roots of the Blossoms where the art overlaps.
	for path in SAVE_POINT_PATHS:
		var blossom := get_node(path)
		# Ignore the Blossom parent's foreground depth. The seated player
		# must stay in front of the open petals.
		var petals := blossom.get_node("SavePointSprite") as CanvasItem
		petals.z_as_relative = false
		petals.z_index = terrain.z_index - 3
		(blossom.get_node("MeditationLight") as Light2D).enabled = false
	$WorldArt/Rooms/BossArena/Doors/DemoEndingExit/Glow.enabled = false
	# Build the same chamber for scene play, New Journey, Continue and retries.
	# The live visual updates at priority 100. Apply its ink and pose after that.
	process_priority = 110
	if FileAccess.file_exists(WovenChamber.ART + "rock.png"):
		woven = WovenChamber.new()
		woven.mount(self)
	else:
		push_warning("Missing woven chamber assets. Using the source painting.")
	_restore_checkpoint_on_painted_route.call_deferred()


func _process(delta: float) -> void:
	if woven:
		woven.update(delta)


func _physics_process(delta: float) -> void:
	if not player.is_physics_processing():
		return
	if _room_contour(player.global_position):
		_outside_time = 0.0
		if player.is_on_floor() and fits_connected_route(player.global_position):
			_last_safe_position = player.global_position
		return
	_outside_time += delta
	if _outside_time >= OUTSIDE_GRACE:
		_place_player(_last_safe_position)
		_outside_time = 0.0


func _restore_checkpoint_on_painted_route() -> void:
	if not should_resume_checkpoint():
		return
	await get_tree().physics_frame
	var saved_position := DemoProgress.get_checkpoint_position()
	var safe_index := 0
	var new_index := 0
	var old_distance := INF
	var new_distance := INF
	for i in SAVE_POINT_PATHS.size():
		var current_distance := saved_position.distance_to(_checkpoint_arrival(i))
		if current_distance < new_distance:
			new_distance = current_distance
			new_index = i
		var distance := saved_position.distance_to(OLD_SAVE_POINTS[i] + CHECKPOINT_OFFSET)
		if distance < old_distance:
			old_distance = distance
			safe_index = i
	# Saves from the previous layout use the same scene path and blossom ID.
	# A saved position also needs nearby ground so a missing ledge doesn't drop the player.
	var looks_legacy := old_distance <= 180.0 and new_distance > old_distance + 72.0
	var arrival := saved_position
	if looks_legacy or not _has_checkpoint_footing(arrival):
		arrival = _checkpoint_arrival(safe_index if looks_legacy or old_distance < new_distance else new_index)
	if not _has_checkpoint_footing(arrival):
		arrival = _checkpoint_arrival(0)
	_place_player(arrival)
	if woven:
		woven.reset_entrances(arrival)
	_last_safe_position = arrival


func _checkpoint_arrival(index: int) -> Vector2:
	return (get_node(SAVE_POINT_PATHS[index]) as Node2D).global_position + CHECKPOINT_OFFSET


func _has_checkpoint_footing(world_position: Vector2) -> bool:
	if not fits_connected_route(world_position):
		return false
	var probe := PhysicsRayQueryParameters2D.create(
		world_position + Vector2(0, 36), world_position + Vector2(0, 176), 1, [player.get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(probe).is_empty()


func _place_player(world_position: Vector2) -> void:
	player.global_position = world_position
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	$Camera2D.reset_smoothing()


func _room_contour(point: Vector2) -> CollisionPolygon2D:
	for contour in playable_rooms:
		if Geometry2D.is_point_in_polygon(contour.to_local(point), contour.polygon):
			return contour
	return null


func fits_connected_route(world_position: Vector2) -> bool:
	var contour := _room_contour(world_position)
	if not contour:
		return false
	var center := contour.to_local(world_position)
	for offset in [Vector2(-22, -48), Vector2(22, -48), Vector2(-22, 52), Vector2(22, 52)]:
		if not Geometry2D.is_point_in_polygon(center + offset, contour.polygon):
			return false
	return true
