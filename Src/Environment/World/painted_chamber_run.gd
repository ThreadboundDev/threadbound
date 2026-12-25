extends "res://Src/Tests/Roguelite/roguelite_playtest.gd"

const RoomBounds := preload("res://Src/Environment/World/room_hue_grade.gd")
const PaintedChamber := preload("res://Src/Environment/World/painted_chamber_demo.gd")
const WING_NAMES := ["Chamber of the First Weave", "Red Wing", "Blue Wing", "Yellow Wing", "Boss Arena"]

enum Room { CHAMBER, RED, BLUE, YELLOW, BOSS }

@onready var _bounds: RoomBounds = level.get_node("Atmosphere/RoomHueGrade")
@onready var _chamber_enemies := level.get_node("WorldArt/CentralChamber/Enemies")
@onready var _wing_rooms := level.get_node("WorldArt/Rooms")

var _room := Room.CHAMBER


func _get_level() -> Node2D:
	return get_parent() as Node2D


func _ready() -> void:
	super._ready()
	get_tree().node_added.connect(_on_scene_node_added)
	player.live_3d_visual.ground_contact_inset = GROUND_ENEMY_VISUAL_INSET
	for node in get_tree().get_nodes_in_group(&"enemies"):
		_register_encounter_enemy(node as EnemyBase)


func restart() -> void:
	_reset_run_progress()
	_refresh_hud()
	_refresh_experience()


func _queue_retry() -> void:
	if not retry_queued:
		retry_queued = true
		get_tree().reload_current_scene.call_deferred()


func _prepare_late_run_test() -> void:
	_reset_run_progress()
	player_health.configure(player_health.max_health)
	player.refill_action_points()


func _physics_process(delta: float) -> void:
	if retry_queued or player.is_dead or player.death_reset_started:
		return

	var room := _room_at(player.global_position)
	if room != _room:
		_room = room
		_clear_actors(roaming)
		next_wave = minf(next_wave, 0.65)

	if not spawns_paused and _room != Room.CHAMBER:
		if _room == Room.BOSS:
			pressure_time += delta
		else:
			_update_pressure(delta)
	_refresh_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	# The painted wings always keep their authored objective encounters.
	if event is InputEventKey and event.physical_keycode == KEY_B:
		return
	super._unhandled_key_input(event)


func _room_at(point: Vector2) -> Room:
	if _bounds.center_neutral_room.has_point(point):
		return Room.CHAMBER
	if Geometry2D.is_point_in_polygon(point, _bounds.bottom_right_polygon):
		return Room.BOSS
	if Geometry2D.is_point_in_polygon(point, _bounds.bottom_left_polygon):
		return Room.YELLOW
	if Geometry2D.is_point_in_polygon(point, _bounds.top_right_polygon):
		return Room.BLUE
	if Geometry2D.is_point_in_polygon(point, _bounds.top_left_polygon):
		return Room.RED
	return Room.CHAMBER


func _should_retire(enemy: EnemyBase) -> bool:
	return enemy.global_position.distance_to(player.global_position) > DESPAWN_DISTANCE \
		or _room_at(enemy.global_position) != _room


func _try_spawn_enemy(role: int) -> bool:
	var preferred_side := 1.0 if rng.randf() < 0.5 else -1.0
	var chamber := level as PaintedChamber
	for distance: float in [540.0, 800.0, 1120.0, 1280.0]:
		for direction: float in [preferred_side, -preferred_side]:
			var probe := player.global_position + Vector2(distance * direction, 0.0)
			var starting_point := probe - Vector2(0.0, 200.0)
			var bottom := probe + Vector2(0.0, 470.0)
			var query := PhysicsRayQueryParameters2D.create(starting_point, bottom, 1, [player.get_rid()])
			var ground := get_world_2d().direct_space_state.intersect_ray(query)
			if ground.is_empty() or (ground.normal as Vector2).y > -0.7:
				continue
			var offset := 240.0 if role == EnemyRole.THREADLING else 68.0
			var point: Vector2 = (ground.position as Vector2) - Vector2(0.0, offset)
			if _room_at(point) != _room or not chamber.fits_connected_route(point):
				continue
			_make_room_for_spawn(point)
			_spawn_enemy(role, point, roaming)
			return true
	return false


func _on_scene_node_added(node: Node) -> void:
	if node is EnemyBase and node.get_parent() != roaming:
		_register_encounter_enemy.call_deferred(node)


func _register_encounter_enemy(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(player) or not enemy.is_inside_tree():
		return
	if enemy.is_in_group(&"bosses"):
		return
	if not (_chamber_enemies.is_ancestor_of(enemy) or _wing_rooms.is_ancestor_of(enemy)):
		return

	var role := -1
	if enemy is Threadling:
		role = EnemyRole.THREADLING
		(enemy as Threadling).use_ranged_shot = true
	elif enemy is Loomkin:
		role = EnemyRole.LOOMKIN
	elif enemy is Snagback:
		role = EnemyRole.SNAGBACK
	elif enemy is Tensioner:
		role = EnemyRole.TENSIONER
	var on_defeat := _on_encounter_enemy_defeated.bind(role)
	if role < 0 or enemy.health_component.died.is_connected(on_defeat):
		return

	enemy.attack_sound_gain_db = -5.0
	enemy.attack_sound_pitch_variation = 0.12
	if enemy.enemy_health_bar:
		enemy.enemy_health_bar.setup(enemy.health_component, enemy.hurtbox, true)
	enemy.health_component.died.connect(on_defeat, CONNECT_ONE_SHOT)


func _on_encounter_enemy_defeated(_damage: DamageData, role: int) -> void:
	defeated_count += 1
	run_experience += _enemy_experience(role, 0, pressure_time)
	_refresh_experience()
	_offer_earned_weave.call_deferred()


func _refresh_run_display() -> void:
	spindle_timer.set_elapsed_time(pressure_time)
	objective.text = WING_NAMES[_room]
	var mode := "Combat clock paused"
	if not spawns_paused and _room != Room.CHAMBER:
		if _room == Room.BOSS:
			mode = "Boss encounter"
		else:
			mode = "Spawns %.1f×  •  %d/%d active" % [SPAWN_SPEEDS[spawn_speed_index], _live_enemies(roaming).size(), live_cap()]
	stats.text = "%s  •  %d defeated" % [mode, defeated_count]
	controls.text = "R Retry   P %s   +/− Rate   T +5m" % ["Resume" if spawns_paused else "Pause"]
