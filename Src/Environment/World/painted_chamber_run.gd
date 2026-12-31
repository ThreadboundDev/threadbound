extends "res://Src/Tests/Roguelite/roguelite_playtest.gd"

const RoomBounds := preload("res://Src/Environment/World/room_hue_grade.gd")
const PaintedChamber := preload("res://Src/Environment/World/painted_chamber_demo.gd")
const Tutorial := preload("res://Src/Environment/Tutorial/tutorial_controller.gd")
const WING_NAMES := ["Chamber of the First Weave", "Red Wing", "Blue Wing", "Yellow Wing", "Boss Arena"]

const WING_SPAWN_DISTANCES := [540.0, 800.0, 1120.0, 1280.0]
const RED_SPAWN_DISTANCES := [350.0, 460.0, 570.0, 680.0, 790.0, 900.0, 1010.0, 1120.0, 1230.0]
const RED_SPAWN_CLEARANCE := 150.0
const GENERAL_SIZE := 1.5
const GENERAL_POSTS := {
	EnemyRole.TENSIONER: Vector2(-7320, -3910),
	EnemyRole.THREADLING: Vector2(-3200, -3700),
	EnemyRole.LOOMKIN: Vector2(-6510, -650),
}
const GENERAL_EVENTS := {
	EnemyRole.TENSIONER: &"red_general_tensioner",
	EnemyRole.THREADLING: &"red_general_threadling",
	EnemyRole.LOOMKIN: &"red_general_loomkin",
}
const OPENING_THREADLING_HEALTH := 14
const THREADLING_HEALTH_RAMP_START := 2.0
const THREADLING_HEALTH_RAMP_END := 10.0

enum Room { CHAMBER, RED, BLUE, YELLOW, BOSS }

@onready var _bounds: RoomBounds = level.get_node("Atmosphere/RoomHueGrade")
@onready var _chamber_enemies := level.get_node("WorldArt/CentralChamber/Enemies")
@onready var _wing_rooms := level.get_node("WorldArt/Rooms")
@onready var _tutorial: Tutorial = level.get_node("TutorialController")
@onready var generals: Node2D = level.get_node("RunActors/Generals")
@onready var _progress := get_node("/root/DemoProgress")
var _general_count := 0
var _general_roster: Dictionary = {}
var _wounded_generals: Dictionary[int, int] = {}
var _offer_heading: Label
var _offer_controls: Label

var _pursuit_delay := 0.0
var _room := Room.CHAMBER
var _opening_encounter_started := false
var _holding_opening_floor := false


func _get_level() -> Node2D:
	return get_parent() as Node2D


func _ready() -> void:
	super._ready()
	generals.child_entered_tree.connect(_on_run_actor_entered)
	for event in GENERAL_EVENTS.values():
		if _progress.has_completed_world_event(event):
			_general_count += 1
	_refresh_power_pickup()
	_offer_heading = weave_offer.get_node("Center/Panel/Margin/Rows/Title")
	_offer_controls = weave_offer.get_node("Center/Panel/Margin/Rows/Controls")
	if not _tutorial.tutorial_enabled and not (level as PaintedChamber).should_resume_checkpoint():
		_hold_opening_floor(true)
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
	if _holding_opening_floor:
		_hold_opening_floor(false)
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

	if _room == Room.RED and not _progress.has_thread(&"power"):
		_update_generals()
	elif generals.get_child_count() > 0:
		for role: int in _general_roster:
			_remember_general(role, _general_roster[role])
		_clear_actors(generals)
		_general_roster.clear()

	if not spawns_paused:
		match _room:
			Room.CHAMBER:
				_spawn_opening_encounter()
			Room.BOSS:
				pressure_time += delta
			_:
				_update_pressure(delta)
	_offer_earned_weave()
	_refresh_hud()


func _spawn_opening_encounter() -> void:
	if not _holding_opening_floor or _opening_encounter_started:
		return
	_opening_encounter_started = true
	var marker := _tutorial.get_node("TutorialEnemySpawn") as Marker2D
	_spawn_enemy(EnemyRole.THREADLING, marker.global_position, roaming)


func _hold_opening_floor(held: bool) -> void:
	_holding_opening_floor = held
	_tutorial.set_opening_floor_held(held)


func _open_weave_offer(test_crits := false) -> bool:
	if not super._open_weave_offer(test_crits):
		return false
	var first_earned := earned_weaves == 0 and run_experience >= experience_to_next_weave()
	_offer_heading.text = "Choose Your First Weave" if first_earned else "Choose a Weave"
	_offer_controls.text = "Choose one upgrade for this run   •   1–3 or controller confirm" \
		if first_earned else "1–3 on keyboard   •   Choose and confirm on controller"
	return true


func _on_weave_selected(id: StringName) -> void:
	var finish_opening := _holding_opening_floor and earned_weave_offer and earned_weaves == 0
	super._on_weave_selected(id)
	if finish_opening:
		_hold_opening_floor(false)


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


func _general_tier(role: int) -> int:
	# Each lower roll is only reached when every higher roll missed.
	var remaining := 1.0
	var peak := 0.0
	var mode := 0
	for tier in range(ELITE_COLORS.size(), 0, -1):
		var probability := remaining * elite_roll_chance(role, tier, pressure_time)
		remaining -= probability
		if probability > peak:
			peak = probability
			mode = tier
	if remaining > peak:
		mode = 0
	return mini(mode + 1, ELITE_COLORS.size())


func _within_two_screens(point: Vector2) -> bool:
	var viewport := get_viewport()
	var offset := viewport.get_canvas_transform().basis_xform(point - player.global_position).abs()
	var limit := viewport.get_visible_rect().size * 2.0
	return offset.x <= limit.x and offset.y <= limit.y


func _remember_general(role: int, enemy: EnemyBase) -> void:
	if is_instance_valid(enemy) and enemy.health_component.current_health < enemy.health_component.max_health:
		_wounded_generals[role] = enemy.health_component.current_health


func _update_generals() -> void:
	for role: int in GENERAL_POSTS:
		if _progress.has_completed_world_event(GENERAL_EVENTS[role]):
			continue
		var post: Vector2 = GENERAL_POSTS[role]
		var enemy := _general_roster.get(role) as EnemyBase
		if is_instance_valid(enemy):
			if not _within_two_screens(enemy.global_position):
				_remember_general(role, enemy)
				_general_roster.erase(role)
				_retire_actor(enemy)
			continue
		if _within_two_screens(post):
			enemy = _spawn_enemy(role, post, generals, _general_tier(role), GENERAL_SIZE)
			_general_roster[role] = enemy
			if _wounded_generals.has(role):
				var health := enemy.health_component
				health.current_health = mini(health.max_health, _wounded_generals[role])
				health.health_changed.emit(health.current_health, health.max_health)
			enemy.health_component.died.connect(_on_general_defeated.bind(role), CONNECT_ONE_SHOT)


func _on_general_defeated(_damage: DamageData, role: int) -> void:
	_general_roster.erase(role)
	_progress.complete_world_event(GENERAL_EVENTS[role])
	_general_count += 1
	_refresh_power_pickup()


func _refresh_power_pickup() -> void:
	var pickup := level.get_node_or_null("WorldArt/Rooms/RedWing/ThreadOfPowerPickup") as Area2D
	if pickup and _general_count == GENERAL_POSTS.size() and not _progress.has_thread(&"power"):
		pickup.show()
		pickup.set_deferred("monitoring", true)


func _maintain_roaming(delta: float) -> void:
	_pursuit_delay -= delta
	if _pursuit_delay > 0.0:
		return
	_pursuit_delay = 0.15
	var chamber := level as PaintedChamber
	var room := chamber._room_contour(player.global_position)
	if not room:
		return
	var active := _live_enemies(roaming)
	# Ground pivots can sit just outside the floor. Identify their pocket by spawn point.
	for enemy in active:
		if _within_two_screens(enemy.global_position) and _room_at(enemy.global_position) == _room \
				and chamber._room_contour(enemy.home_position) == room:
			continue
		var point := _find_roaming_point(enemy is Threadling, active, true, enemy is Tensioner)
		if point.is_finite():
			enemy.rejoin_pursuit(point, player)
			# Stagger arrivals and bound the number of terrain probes per tick.
			return


func _try_spawn_enemy(role: int) -> bool:
	var active := _live_enemies(roaming)
	if active.size() >= live_cap():
		return false
	var point := _find_roaming_point(role == EnemyRole.THREADLING, active, false, role == EnemyRole.TENSIONER)
	if not point.is_finite():
		return false
	_spawn_enemy(role, point, roaming)
	return true


var _tensioner_clearance: PhysicsShapeQueryParameters2D


func _fits_tensioner(point: Vector2) -> bool:
	# The player's four sample points miss overhangs and narrow notches.
	# Sweep the largest ordinary body from placement down to its footing.
	if not _tensioner_clearance:
		var sample := ENEMY_SCENES[EnemyRole.TENSIONER].instantiate() as EnemyBase
		_configure_enemy_size(sample, SIZE_VARIANTS.max())
		var collider := sample.get_node("CollisionShape2D") as CollisionShape2D
		_tensioner_clearance = PhysicsShapeQueryParameters2D.new()
		_tensioner_clearance.shape = collider.shape
		_tensioner_clearance.collision_mask = 1
		_tensioner_clearance.exclude = [player.get_rid()]
		_tensioner_clearance.transform = collider.transform
		_tensioner_clearance.motion = Vector2(0, 62)
		sample.free()
	var probe := _tensioner_clearance
	var rest := probe.transform
	probe.transform = rest.translated(point)
	var clear := get_world_2d().direct_space_state.intersect_shape(probe, 1).is_empty()
	probe.transform = rest
	return clear


func _find_roaming_point(flying: bool, active: Array[EnemyBase], returning: bool, wide := false) -> Vector2:
	var red_wing := _room == Room.RED
	var preferred_side := 1.0 if rng.randf() < 0.5 else -1.0
	var chamber := level as PaintedChamber
	var distances := RED_SPAWN_DISTANCES if red_wing else WING_SPAWN_DISTANCES
	var contour := chamber._room_contour(player.global_position)
	var clearance := RED_SPAWN_CLEARANCE if red_wing else SPAWN_CLEARANCE
	var fallback := Vector2.INF
	if returning:
		# Try the screen edges first. Narrow rooms may only have visible footing.
		distances = [1380.0, 1220.0, 1050.0, 860.0, 670.0, 500.0, 350.0]
	var viewport := get_viewport()
	var visible := viewport.get_visible_rect().grow(90.0)
	# Sample around the player's current position, with slight variation on each attempt.
	var variation := rng.randf_range(-24.0, 24.0) if red_wing else 0.0
	for distance: float in distances:
		for direction: float in [preferred_side, -preferred_side]:
			var probe := player.global_position + Vector2((distance + variation) * direction, 0.0)
			var starting_point := probe - Vector2(0.0, 200.0)
			var bottom := probe + Vector2(0.0, 470.0)
			var query := PhysicsRayQueryParameters2D.create(starting_point, bottom, 1, [player.get_rid()])
			var ground := get_world_2d().direct_space_state.intersect_ray(query)
			if ground.is_empty() or (ground.normal as Vector2).y > -0.7:
				continue
			var offset := 240.0 if flying else 68.0
			var point: Vector2 = (ground.position as Vector2) - Vector2(0.0, offset)
			if not _within_two_screens(point) or _room_at(point) != _room or not chamber.fits_connected_route(point):
				continue
			if chamber._room_contour(point) != contour or _is_spawn_occupied(point, active, clearance):
				continue
			if wide and not _fits_tensioner(point):
				continue
			if returning and visible.has_point(viewport.get_canvas_transform() * point):
				if not fallback.is_finite():
					fallback = point
				continue
			return point
	return fallback


func _get_spawn_health(role: int, base_health: float, minutes: float, tier: int, scripted := false) -> int:
	if role == EnemyRole.THREADLING and not scripted:
		var ramp := smoothstep(THREADLING_HEALTH_RAMP_START, THREADLING_HEALTH_RAMP_END, minutes)
		base_health = lerpf(OPENING_THREADLING_HEALTH, base_health, ramp)
	return super._get_spawn_health(role, base_health, minutes, tier)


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
	var on_defeat := _on_encounter_enemy_defeated.bind(role, enemy)
	if role < 0 or enemy.health_component.died.is_connected(on_defeat):
		return
	if role == EnemyRole.THREADLING and _chamber_enemies.is_ancestor_of(enemy):
		enemy.stats = enemy.stats.duplicate() as EnemyStats
		enemy.stats.max_health = OPENING_THREADLING_HEALTH
		enemy.health_component.configure(OPENING_THREADLING_HEALTH)

	enemy.attack_sound_gain_db = -5.0
	enemy.attack_sound_pitch_variation = 0.12
	if enemy.enemy_health_bar:
		enemy.enemy_health_bar.setup(enemy.health_component, enemy.hurtbox, true)
	enemy.health_component.died.connect(on_defeat, CONNECT_ONE_SHOT)


func _on_encounter_enemy_defeated(damage: DamageData, role: int, enemy: EnemyBase) -> void:
	_on_enemy_defeated(damage, enemy, _enemy_experience(role, 0, pressure_time))


func _on_enemy_defeated(damage: DamageData, enemy: EnemyBase, reward: int) -> void:
	var first_kill := defeated_count == 0 and earned_weaves == 0
	super._on_enemy_defeated(damage, enemy, maxi(reward, experience_to_next_weave()) if first_kill else reward)


func _refresh_run_display() -> void:
	spindle_timer.set_elapsed_time(pressure_time)
	objective.text = WING_NAMES[_room]
	if _room == Room.RED and not _progress.has_thread(&"power"):
		objective.text = "Red Wing   •   Generals %d/3" % _general_count
		if _general_count == 3:
			objective.text = "Claim Power by the Red Blossom"
	var mode := "Combat clock paused"
	if not spawns_paused and _room != Room.CHAMBER:
		if _room == Room.BOSS:
			mode = "Boss encounter"
		else:
			mode = "Spawns %.1f×  •  %d/%d active" % [SPAWN_SPEEDS[spawn_speed_index], _live_enemies(roaming).size(), live_cap()]
	stats.text = "%s  •  %d defeated" % [mode, defeated_count]
	controls.text = "R Retry   P %s   +/− Rate   T +5m" % ["Resume" if spawns_paused else "Pause"]
