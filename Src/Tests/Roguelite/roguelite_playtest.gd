extends Node2D

const BlueShorePlayer := preload("res://Src/Tests/Roguelite/blue_shore_player.gd")
const WeaveOffer := preload("res://Src/Tests/Roguelite/weave_offer.gd")
const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const SpindleTimer := preload("res://Src/Tests/Roguelite/spindle_timer.gd")
const RUN_HUD := preload("res://Src/Tests/Roguelite/roguelite_run_hud.tscn")
const FIRST_WEAVE_EXPERIENCE := 8
const WEAVE_EXPERIENCE_STEP := 2

enum EnemyRole { THREADLING, LOOMKIN, SNAGBACK, TENSIONER }

const ENEMY_SCENES := [
	preload("res://Src/Enemies/Threadling/threadling.tscn"),
	preload("res://Src/Enemies/Loomkin/loomkin.tscn"),
	preload("res://Src/Enemies/Snagback/snagback.tscn"),
	preload("res://Src/Enemies/Tensioner/tensioner.tscn"),
]
const ENEMY_BAR_HEIGHTS := [104.0, 172.0, 146.0, 210.0]
const GROUND_ENEMY_VISUAL_INSET := 7.0
const ENEMY_EXPERIENCE := [2, 3, 4, 5]
const ENEMY_EXPERIENCE_INTERVAL := 600.0
const ENEMY_EXPERIENCE_TIME_CAP := 3
const SPAWN_WEIGHTS := [6, 3, 2, 1]
const SIZE_VARIANTS := [0.91, 1.0, 1.0, 1.0, 1.09]
const ENEMY_SPACING_LAYER := 28
const BODY_OVERLAP := 4.0
const OUTLINE_SHADER := preload("res://Src/Tests/Roguelite/elite_outline.gdshader")
const ELITE_COLORS := [Color("78f080"), Color("57bfff"), Color("ffe569"), Color("ff6767")]
const ELITE_CHANCE_CAPS := [0.60, 0.45, 0.30, 0.20]
const ELITE_INTERVALS := [180.0, 300.0, 360.0, 420.0]
const ELITE_RAMP_TIME := 240.0
const SPAWN_INTERVAL_RAMP := 600.0
const LATE_HEALTH_START_MINUTES := 20.0
const LATE_HEALTH_GROWTH_PER_MINUTE := 0.015
const CLOCK_SKIP := 300.0
const MIN_SPAWN_DISTANCE := 340.0
const MAX_SPAWN_DISTANCE := 1290.0
const SPAWN_CLEARANCE := 230.0
const DESPAWN_DISTANCE := 1820.0
const FALL_Y := 1620.0
const SPAWN_SPEEDS := [0.5, 1.0, 1.5, 2.0, 3.0]
const LATE_TEST_TIME := 50.0 * 60.0
const LATE_TEST_BUILD := {
	Weaves.VENOM_THREAD: 5,
	Weaves.POTENT_STITCH: 4,
	Weaves.CREEPING_VENOM: 3,
	Weaves.VIOLET_WAKE: 1,
	Weaves.DRAW_BLOOD: 5,
	Weaves.LINGERING_CUT: 3,
	Weaves.OPEN_WOUND: 2,
	Weaves.BLOOD_DEBT: 1,
	Weaves.REINFORCED_THREAD: 8,
	Weaves.QUICK_STITCH: 6,
	Weaves.KEEN_STITCH: 5,
	Weaves.SEVERING_EDGE: 2,
	Weaves.PERFECT_SEVERANCE: 1,
	Weaves.VITAL_THREAD: 6,
	Weaves.TIGHT_WEAVE: 5,
	Weaves.REGROWTH: 2,
	Weaves.STAYING_POWER: 1,
	Weaves.DEEP_RESERVE: 1,
	Weaves.STEADY_GUARD: 1,
}

enum Stage { ENTRY, SHORE, DOCK }

@export var placed_enemies := false

@onready var level: Node2D = _get_level()
@onready var player: BlueShorePlayer = level.get_node("Player")
@onready var camera: Camera2D = _get_camera()
@onready var player_health: HealthComponent = player.get_node("HealthComponent")
@onready var entry := level.get_node_or_null("Markers/Entry") as Marker2D
@onready var shore_start := level.get_node_or_null("Markers/ShoreStart") as Marker2D
@onready var dock_threshold := level.get_node_or_null("Markers/DockThreshold") as Marker2D
@onready var cache := level.get_node_or_null("Markers/CisternCache") as Node2D
@onready var roaming: Node2D = level.get_node("RunActors/Roaming")
@onready var hud: CanvasLayer = level.get_node("HUD")
@onready var combat_hud: CombatHUD = hud.get_node("CombatHUD")
@onready var spawn_lanes: Array[Node] = _get_spawn_lanes()

var spindle_timer: SpindleTimer
var run_panel: PanelContainer
var objective: Label
var stats: Label
var controls: Label
var weave_status: Label
var weave_list_toggle: Button
var owned_weaves: Label
var weave_offer: WeaveOffer

var stage := Stage.ENTRY
var pressure_time := 0.0
var next_wave := 0.0
var defeated_count := 0
var run_experience := 0
var earned_weaves := 0
var earned_weave_offer := false
var total_spawned := 0
var spawn_bag: Array[int] = []
var spawn_speed_index := 1
var spawns_paused := false
var retry_queued := false
var cache_collected := false
var rng := RandomNumberGenerator.new()
var elite_rng := RandomNumberGenerator.new()
var weave_rng := RandomNumberGenerator.new()
var _dev_weave_picker: Control
var _dev_weave_buttons: Dictionary[StringName, Button] = {}
var _ap_reserve_badge: Label


func _get_level() -> Node2D:
	return self


func _get_camera() -> Camera2D:
	var scene_camera := level.get_node_or_null("Camera2D") as Camera2D
	return scene_camera if scene_camera else player.get_node("Camera2D") as Camera2D


func _get_spawn_lanes() -> Array[Node]:
	var lanes := level.get_node_or_null("SpawnLanes")
	var result: Array[Node] = []
	if lanes:
		result = lanes.get_children()
	return result


func _bind_run_hud() -> void:
	var run_hud: Node = hud.get_node_or_null("RunHUD")
	if not run_hud:
		if hud.has_node("SpindleTimer"):
			run_hud = hud
		else:
			# Older Blue Shore scenes have a prototype panel without the current controls.
			hud.get_node("RunPanel").hide()
			run_hud = RUN_HUD.instantiate()
			hud.add_child(run_hud)
	spindle_timer = run_hud.get_node("SpindleTimer")
	run_panel = run_hud.get_node("RunPanel")
	objective = run_panel.get_node("Margin/Rows/Objective")
	stats = run_panel.get_node("Margin/Rows/Stats")
	controls = run_panel.get_node("Margin/Rows/Controls")
	weave_status = run_panel.get_node("Margin/Rows/Weaves")
	weave_list_toggle = run_panel.get_node("Margin/Rows/WeaveListToggle")
	owned_weaves = run_panel.get_node("Margin/Rows/OwnedWeaves")
	weave_offer = run_hud.get_node("WeaveOffer")


func _ready() -> void:
	_bind_run_hud()
	level.add_to_group(&"roguelite_damage_numbers")
	roaming.child_entered_tree.connect(_on_run_actor_entered)
	weave_offer.weave_selected.connect(_on_weave_selected)
	weave_list_toggle.toggled.connect(_on_weave_list_toggled)
	run_panel.minimum_size_changed.connect(_fit_run_panel)
	_build_dev_weave_picker()
	_ap_reserve_badge = Label.new()
	_ap_reserve_badge.name = "APReserveBadge"
	_ap_reserve_badge.position = Vector2(118.0, 268.0)
	_ap_reserve_badge.add_theme_font_size_override("font_size", 17)
	_ap_reserve_badge.add_theme_color_override("font_outline_color", Color("171323"))
	_ap_reserve_badge.add_theme_constant_override("outline_size", 5)
	_ap_reserve_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_hud.get_node("HUDRoot").add_child(_ap_reserve_badge)
	elite_rng.randomize()
	weave_rng.randomize()
	restart()


func _physics_process(delta: float) -> void:
	if retry_queued:
		return
	if player.global_position.y > FALL_Y:
		_queue_retry()
		return
	if stage == Stage.ENTRY and player.global_position.x >= shore_start.global_position.x:
		_begin_shore()
	if stage == Stage.SHORE and player.global_position.x >= dock_threshold.global_position.x:
		_begin_dock()
	if not spawns_paused or placed_enemies:
		_update_pressure(delta)
	_check_cache()
	_refresh_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R:
			_queue_retry()
		KEY_B:
			placed_enemies = not placed_enemies
			_queue_retry()
		KEY_P:
			if not placed_enemies:
				spawns_paused = not spawns_paused
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_change_spawn_speed(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_change_spawn_speed(-1)
		KEY_T:
			if not placed_enemies:
				var previous_interval := spawn_interval()
				pressure_time += CLOCK_SKIP
				next_wave *= spawn_interval() / previous_interval
		KEY_Y:
			_open_weave_offer(event.shift_pressed)
		_:
			return
	_refresh_hud()
	get_viewport().set_input_as_handled()


# The player already delegates deaths in isolated test levels through this hook.
func handle_player_tutorial_death(body: CharacterBody2D) -> bool:
	if body != player:
		return false
	_queue_retry()
	return true


func get_exploration_music_key() -> StringName:
	return &"music_blue_night" if stage == Stage.DOCK else &"music_blue_day"


func _queue_retry() -> void:
	if not retry_queued:
		retry_queued = true
		restart.call_deferred()


func restart() -> void:
	_reset_run_progress()
	cache.show()
	player.call("revive_for_tutorial", entry.global_position)
	# Clear the short invulnerability timer after a fall or an enemy hit.
	player_health.configure(player_health.max_health)
	player.reset_physics_interpolation()
	camera.reset_smoothing()
	_refresh_hud()
	_refresh_experience()
	AudioManager.call_deferred("play_exploration_music")


func _reset_run_progress() -> void:
	_close_dev_weaves()
	stage = Stage.ENTRY
	pressure_time = 0.0
	next_wave = 0.65
	defeated_count = 0
	run_experience = 0
	earned_weaves = 0
	earned_weave_offer = false
	total_spawned = 0
	spawn_bag.clear()
	cache_collected = false
	retry_queued = false
	rng.seed = 27
	weave_offer.dismiss()
	player.reset_run_weaves()
	_clear_actors(roaming)


func _begin_shore() -> void:
	stage = Stage.SHORE
	if placed_enemies:
		for role in spawn_lanes.size():
			var marker := spawn_lanes[role].get_child(1) as Marker2D
			_spawn_enemy(role, marker.global_position, roaming)


func _update_pressure(delta: float) -> void:
	pressure_time += delta
	if placed_enemies:
		return

	_maintain_roaming(delta)

	next_wave -= delta
	if next_wave > 0.0:
		return

	if spawn_bag.is_empty():
		_refill_spawn_bag()
	if not _try_spawn_enemy(spawn_bag.back()):
		next_wave = 0.25
		return
	spawn_bag.pop_back()
	next_wave += spawn_interval()


func _maintain_roaming(_delta: float) -> void:
	for enemy in _live_enemies(roaming):
		if _should_retire(enemy):
			_retire_actor(enemy)


func _should_retire(enemy: EnemyBase) -> bool:
	return absf(enemy.global_position.x - player.global_position.x) > DESPAWN_DISTANCE or enemy.global_position.y > FALL_Y


func _try_spawn_enemy(preferred_role: int) -> bool:
	var marker := _pick_spawn_marker(preferred_role)
	if not marker:
		return false
	_make_room_for_spawn(marker.global_position)
	_spawn_enemy(marker.get_parent().get_index(), marker.global_position, roaming)
	return true


func _refill_spawn_bag() -> void:
	for role in SPAWN_WEIGHTS.size():
		for _slot in SPAWN_WEIGHTS[role]:
			spawn_bag.append(role)
	for index in range(spawn_bag.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var role := spawn_bag[index]
		spawn_bag[index] = spawn_bag[swap_index]
		spawn_bag[swap_index] = role


func spawn_interval() -> float:
	return lerpf(5.2, 1.4, pressure_time / (pressure_time + SPAWN_INTERVAL_RAMP)) / float(SPAWN_SPEEDS[spawn_speed_index])


func _change_spawn_speed(step: int) -> void:
	var previous_interval := spawn_interval()
	spawn_speed_index = clampi(spawn_speed_index + step, 0, SPAWN_SPEEDS.size() - 1)
	next_wave *= spawn_interval() / previous_interval


func live_cap() -> int:
	return 3 + mini(floori(pressure_time / 120.0), 11)


func elite_roll_chance(role: int, tier: int, elapsed: float) -> float:
	var unlock_time: float = tier * ELITE_INTERVALS[role] - ELITE_RAMP_TIME * 0.5
	var ramp := clampf((elapsed - unlock_time) / ELITE_RAMP_TIME, 0.0, 1.0)
	return ramp * ELITE_CHANCE_CAPS[tier - 1]


func roll_elite_tier(role: int, elapsed: float, random_source: RandomNumberGenerator) -> int:
	# Each chance is conditional on the higher tiers missing, like a Weave roll.
	for tier in range(ELITE_COLORS.size(), 0, -1):
		var chance := elite_roll_chance(role, tier, elapsed)
		if chance > 0.0 and random_source.randf() < chance:
			return tier
	return 0


func _pick_spawn_marker(preferred_role: int) -> Marker2D:
	var available: Array[Marker2D] = []
	var best_score := INF
	var active_roaming := _live_enemies(roaming)
	for role in spawn_lanes.size():
		for point in spawn_lanes[role].get_children():
			var marker := point as Marker2D
			var distance := marker.global_position.distance_to(player.global_position)
			if distance < MIN_SPAWN_DISTANCE or distance > DESPAWN_DISTANCE:
				continue
			# Keep the chosen role when it has a viable lane. A crowded point can
			# be reused if needed so a full roster never stops arrivals.
			var score := 0.0 if role == preferred_role else 10.0
			if _is_spawn_occupied(marker.global_position, active_roaming):
				score += 2.0
			if distance > MAX_SPAWN_DISTANCE:
				score += 4.0 + (distance - MAX_SPAWN_DISTANCE) / MAX_SPAWN_DISTANCE
			if score < best_score:
				best_score = score
				available.clear()
			if is_equal_approx(score, best_score):
				available.append(marker)
	if available.is_empty():
		return null
	return available[rng.randi_range(0, available.size() - 1)]


func _is_spawn_occupied(point: Vector2, enemies: Array[EnemyBase], clearance := SPAWN_CLEARANCE) -> bool:
	for enemy in enemies:
		if enemy.global_position.distance_squared_to(point) < clearance * clearance:
			return true
	return false


func _make_room_for_spawn(point: Vector2) -> void:
	var farthest: EnemyBase
	var farthest_distance := -1.0
	var active := _live_enemies(roaming)
	var remaining := active.size()
	for enemy in active:
		if enemy.global_position.distance_to(point) < SPAWN_CLEARANCE:
			_retire_actor(enemy)
			remaining -= 1
			continue
		var distance := enemy.global_position.distance_squared_to(player.global_position)
		if distance > farthest_distance:
			farthest = enemy
			farthest_distance = distance
	if remaining >= live_cap():
		_retire_actor(farthest)


func _live_enemies(parent: Node2D) -> Array[EnemyBase]:
	var enemies: Array[EnemyBase] = []
	for child in parent.get_children():
		if child is EnemyBase and not child.is_dead:
			enemies.append(child)
	return enemies


func _spawn_enemy(role: int, position_in_level: Vector2, parent: Node2D,
		fixed_tier: int = -1, fixed_size: float = 0.0) -> EnemyBase:
	var enemy := ENEMY_SCENES[role].instantiate() as EnemyBase
	var elapsed := 0.0 if placed_enemies else pressure_time
	var tier := fixed_tier
	if tier < 0:
		tier = 0 if placed_enemies else roll_elite_tier(role, elapsed, elite_rng)
	var minutes := elapsed / 60.0
	var stats := enemy.stats.duplicate() as EnemyStats
	var damage_multiplier := (1.0 + 0.024 * minutes) * (1.0 + 0.17 * tier)
	stats.max_health = _get_spawn_health(role, stats.max_health, minutes, tier, fixed_tier >= 0)
	stats.attack_damage = roundi(stats.attack_damage * damage_multiplier)
	stats.contact_damage = roundi(stats.contact_damage * damage_multiplier)
	stats.thread_knot_drop_count = 0
	enemy.stats = stats
	enemy.resets_at_save_points = false
	enemy.z_index = 12
	enemy.attack_sound_gain_db = -5.0
	enemy.attack_sound_pitch_variation = 0.12
	enemy.set_meta(&"roguelite_elite_tier", tier)
	enemy.set_meta(&"roguelite_damage_multiplier", damage_multiplier)
	enemy.position = parent.to_local(position_in_level)
	var size := fixed_size
	if size <= 0.0:
		size = 1.0 if placed_enemies else SIZE_VARIANTS[rng.randi_range(0, SIZE_VARIANTS.size() - 1)]
	_configure_enemy_size(enemy, size)
	if role == EnemyRole.THREADLING:
		(enemy as Threadling).use_ranged_shot = true
	else:
		# Apply before _ready captures the visual rest point used by hurt recoil.
		var visuals := enemy.get_node("Visuals") as Node2D
		visuals.position.y += GROUND_ENEMY_VISUAL_INSET
	if tier > 0:
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		outline.set_shader_parameter(&"outline_color", ELITE_COLORS[tier - 1])
		outline.set_shader_parameter(&"outline_width", 9.0)
		var sprite := enemy.get_node("Visuals/Sprite2D") as Sprite2D
		sprite.material = outline
	var health := enemy.get_node("HealthComponent") as HealthComponent
	health.died.connect(_on_enemy_defeated.bind(enemy, _enemy_experience(role, tier, elapsed)), CONNECT_ONE_SHOT)
	if role == EnemyRole.TENSIONER or role == EnemyRole.THREADLING:
		enemy.tree_exiting.connect(_release_missile_sources.bind(enemy, parent), CONNECT_ONE_SHOT)
	parent.add_child(enemy)
	if enemy.enemy_health_bar:
		enemy.enemy_health_bar.setup(health, enemy.hurtbox, true)
		enemy.enemy_health_bar.position.y = -ENEMY_BAR_HEIGHTS[role] * size
	total_spawned += 1
	return enemy


func _get_spawn_health(_role: int, base_health: float, minutes: float, tier: int, _scripted := false) -> int:
	var late_minutes := maxf(0.0, minutes - LATE_HEALTH_START_MINUTES)
	var clock_health_multiplier := 1.0 + 0.035 * minutes + LATE_HEALTH_GROWTH_PER_MINUTE * late_minutes
	return roundi(base_health * clock_health_multiplier * (1.0 + 0.27 * tier))


func _enemy_experience(role: int, tier: int, elapsed: float) -> int:
	var time_bonus := mini(floori(elapsed / ENEMY_EXPERIENCE_INTERVAL), ENEMY_EXPERIENCE_TIME_CAP)
	return ENEMY_EXPERIENCE[role] + tier + time_bonus


func _configure_enemy_size(enemy: EnemyBase, size: float) -> void:
	var visuals := enemy.get_node("Visuals") as Node2D
	visuals.scale *= size
	for path in ["Hurtbox", "ContactHitbox", "AttackHitbox", "AttackArea", "GrappleHitbox"]:
		var area := enemy.get_node_or_null(path) as Area2D
		if area:
			area.position *= size
			_resize_enemy_shape(area.get_node("CollisionShape2D"), size)
	var body := enemy.get_node("CollisionShape2D") as CollisionShape2D
	_resize_enemy_shape(body, size)
	var body_shape := body.shape as RectangleShape2D
	var hurt_shape := enemy.get_node("Hurtbox/CollisionShape2D").shape as RectangleShape2D
	body_shape.size.x = maxf(body_shape.size.x, maxf(76.0 * size, hurt_shape.size.x - BODY_OVERLAP))
	# Only the playtest actors see this layer. Player movement keeps its own mask.
	enemy.set_collision_layer_value(ENEMY_SPACING_LAYER, true)
	enemy.set_collision_mask_value(ENEMY_SPACING_LAYER, true)


func _resize_enemy_shape(collider: CollisionShape2D, size: float) -> void:
	var rectangle := collider.shape.duplicate() as RectangleShape2D
	rectangle.size *= size
	collider.shape = rectangle
	collider.position *= size


func _on_run_actor_entered(actor: Node) -> void:
	if actor is ThreadMissile:
		# Enemy projectiles assign their source after entering the tree.
		_scale_run_missile.call_deferred(actor)


func _scale_run_missile(missile: ThreadMissile) -> void:
	if is_instance_valid(missile) and is_instance_valid(missile.source):
		var multiplier: float = missile.source.get_meta(&"roguelite_damage_multiplier", 1.0)
		missile.damage_amount = roundi(missile.damage_amount * multiplier)


func _release_missile_sources(enemy: EnemyBase, parent: Node2D) -> void:
	# The faster spawner can retire an enemy while its projectiles are still airborne.
	for actor in parent.get_children():
		if actor is ThreadMissile and actor.source == enemy:
			actor.source = null


func _begin_dock() -> void:
	stage = Stage.DOCK
	AudioManager.play_exploration_music()


func _on_enemy_defeated(_damage: DamageData, enemy: EnemyBase, experience_reward: int) -> void:
	defeated_count += 1
	run_experience += experience_reward
	_refresh_experience()
	enemy.set_deferred("collision_layer", 0)
	if run_experience >= experience_to_next_weave():
		_offer_earned_weave.call_deferred()


func _offer_earned_weave() -> void:
	if run_experience >= experience_to_next_weave() and _open_weave_offer():
		earned_weave_offer = true


func _open_weave_offer(test_crits := false) -> bool:
	if get_tree().paused or retry_queued or player.is_dead:
		return false
	var preferred: Array[StringName] = []
	if test_crits:
		preferred = Weaves.CRIT_TEST_WEAVES
	weave_offer.present(Weaves.roll_offer(weave_rng, player.weave_ranks, preferred), player.weave_ranks)
	return true


func _on_weave_selected(id: StringName) -> void:
	player.add_run_weave(id)
	if earned_weave_offer:
		run_experience -= experience_to_next_weave()
		earned_weaves += 1
		earned_weave_offer = false
	_refresh_hud()
	_refresh_experience()
	_offer_earned_weave.call_deferred()


func _build_dev_weave_picker() -> void:
	var opener := Button.new()
	opener.name = "DevWeavesButton"
	opener.text = "Dev Weaves"
	opener.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	opener.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	opener.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	controls.get_parent().add_child(opener)
	opener.pressed.connect(_open_dev_weaves)

	_dev_weave_picker = Control.new()
	_dev_weave_picker.name = "DevWeaves"
	_dev_weave_picker.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_dev_weave_picker.hide()
	hud.add_child(_dev_weave_picker)
	_dev_weave_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.04, 0.07, 0.76)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dev_weave_picker.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_dev_weave_picker.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 560)
	panel.add_theme_stylebox_override("panel", run_panel.get_theme_stylebox("panel"))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	margin.add_child(rows)
	var heading := Label.new()
	heading.text = "Dev Weaves"
	heading.add_theme_font_size_override("font_size", 31)
	rows.add_child(heading)
	var instruction := Label.new()
	instruction.text = "Select a Weave to add one rank."
	instruction.add_theme_font_size_override("font_size", 20)
	rows.add_child(instruction)
	var late_test := Button.new()
	late_test.name = "StartLateRunTest"
	late_test.text = "Start 50-minute test"
	late_test.tooltip_text = "Loads the 50:00 test build with 1× spawns."
	late_test.custom_minimum_size.y = 42.0
	late_test.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	late_test.pressed.connect(_start_late_run_test)
	rows.add_child(late_test)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	rows.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for id: StringName in Weaves.WEAVES:
		var weave: Dictionary = Weaves.WEAVES[id]
		var choice := Button.new()
		choice.name = id
		choice.custom_minimum_size.y = 42.0
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choice.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		choice.icon = weave.icon
		choice.add_theme_constant_override("icon_max_width", 24)
		choice.add_theme_font_size_override("font_size", 20)
		choice.add_theme_color_override("font_color", Weaves.RARITY_COLORS[weave.rarity])
		choice.pressed.connect(_add_dev_weave.bind(id))
		grid.add_child(choice)
		_dev_weave_buttons[id] = choice
	var close := Button.new()
	close.name = "ResumeButton"
	close.text = "Resume run"
	close.custom_minimum_size.y = 42.0
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rows.add_child(close)
	close.pressed.connect(_close_dev_weaves)


func _open_dev_weaves() -> void:
	if get_tree().paused or retry_queued or player.is_dead:
		return
	for id in _dev_weave_buttons:
		_update_dev_weave_button(id)
	get_tree().paused = true
	player.set_flow_state_audio_suspended(true)
	_dev_weave_picker.show()
	_dev_weave_buttons[Weaves.REINFORCED_THREAD].grab_focus()


func _close_dev_weaves() -> void:
	if not _dev_weave_picker or not _dev_weave_picker.visible:
		return
	_dev_weave_picker.hide()
	get_tree().paused = false
	player.set_flow_state_audio_suspended(false)
	_offer_earned_weave.call_deferred()


func _add_dev_weave(id: StringName) -> void:
	player.add_run_weave(id)
	_update_dev_weave_button(id)
	_refresh_hud()
	_refresh_experience()


func _start_late_run_test() -> void:
	placed_enemies = false
	spawns_paused = false
	spawn_speed_index = SPAWN_SPEEDS.find(1.0)
	_prepare_late_run_test()
	pressure_time = LATE_TEST_TIME
	for id: StringName in LATE_TEST_BUILD:
		for _rank in LATE_TEST_BUILD[id]:
			player.add_run_weave(id)
		earned_weaves += player.weave_ranks.get(id, 0)
	_refresh_hud()
	_refresh_experience()


func _prepare_late_run_test() -> void:
	restart()


func _update_dev_weave_button(id: StringName) -> void:
	var rank: int = player.weave_ranks.get(id, 0)
	var choice := _dev_weave_buttons[id]
	var weave: Dictionary = Weaves.WEAVES[id]
	choice.disabled = not Weaves.can_rank_up(id, rank)
	choice.text = "%s   ×%d   %s" % [weave.name, rank, "Max" if choice.disabled else "+1"]
	var preview_rank := rank if choice.disabled else rank + 1
	var details := "%s %s" % [Weaves.bonus_text(id, preview_rank), weave.effect]
	var activation := Weaves.activation_text(id, preview_rank)
	choice.tooltip_text = details if activation.is_empty() else details + "\n" + activation
	choice.accessibility_description = choice.tooltip_text


func experience_to_next_weave() -> int:
	return FIRST_WEAVE_EXPERIENCE + earned_weaves * WEAVE_EXPERIENCE_STEP


func _refresh_experience() -> void:
	combat_hud.set_experience(run_experience, experience_to_next_weave())
	_refresh_weave_status()


func _check_cache() -> void:
	if stage != Stage.SHORE or cache_collected:
		return
	if player.global_position.distance_to(cache.global_position) <= 85.0:
		cache_collected = true
		cache.hide()
		player_health.heal(35)
		player.call("refill_action_points")


func _clear_actors(parent: Node2D) -> void:
	for child in parent.get_children():
		_retire_actor(child)


func _retire_actor(actor: Node) -> void:
	actor.get_parent().remove_child(actor)
	actor.queue_free()


func _refresh_hud() -> void:
	_refresh_run_display()
	_refresh_weave_status()


func _refresh_run_display() -> void:
	spindle_timer.set_elapsed_time(pressure_time, placed_enemies)
	match stage:
		Stage.ENTRY:
			objective.text = "Reach the eastern dock"
		Stage.SHORE:
			objective.text = "Cross the shore  →"
		Stage.DOCK:
			objective.text = "Eastern dock" if placed_enemies else "Dock reached  •  Keep fighting"

	var mode := "Spawns paused" if spawns_paused else "Spawns %.1f×" % SPAWN_SPEEDS[spawn_speed_index]
	if placed_enemies:
		mode = "Placed enemies"
	stats.text = "%s  •  %d defeated" % [mode, defeated_count]
	if placed_enemies:
		controls.text = "R  Restart    B  Switch to spawns"
	else:
		stats.text += "  •  %d/%d active" % [_live_enemies(roaming).size(), live_cap()]
		controls.text = "R Retry   B Mode   P %s   +/− Rate   T +5m" % ["Resume" if spawns_paused else "Pause"]


func _refresh_weave_status() -> void:
	var reserve := player.get_reserve_action_points()
	_ap_reserve_badge.visible = reserve.y > 0
	_ap_reserve_badge.text = "+%d/%d" % [reserve.x, reserve.y]
	var required := experience_to_next_weave()
	var progress := mini(run_experience, required)
	var lines := PackedStringArray(["Y Weaves   •   Shift+Y Crit test   •   EXP %d/%d" % [progress, required]])
	_refresh_owned_weaves()
	if player.weave_ranks.has(Weaves.SPARE_STEP) or player.weave_ranks.has(Weaves.OPEN_SKY):
		lines.append("Air jumps %d/%d" % [player.air_jumps_remaining, player.get_air_jump_capacity()])
	var followup: float = player.get_breakthrough_followup_time()
	if followup > 0.0:
		lines.append("Breakthrough ready   %.1fs" % followup)
	if player.open_spool_left > 0.0:
		lines.append("Open Spool   %.1fs" % player.open_spool_left)
	if player.weave_ranks.has(Weaves.STEADY_GUARD):
		lines.append("Steady Guard   %.1fs" % player.steady_guard_left if player.steady_guard_left > 0.0 else "Steady Guard ready")
	if player.iron_brace_left > 0.0:
		lines.append("Iron Weave · Brace   %.1fs" % player.iron_brace_left)
	if player.second_wind_left > 0.0:
		lines.append("Second Wind   +%.1f Momentum   %.1fs" % [player.get_second_wind_recovery(), player.second_wind_left])
	if player.is_overflow_active():
		lines.append("Overflow   %.1f / 125 Momentum" % player.momentum)
	if player.weave_empowerment_left > 0.0:
		lines.append("Woven Momentum ready   %.1fs" % player.weave_empowerment_left)
	weave_status.text = "\n".join(lines)


func _on_weave_list_toggled(_expanded: bool) -> void:
	_refresh_owned_weaves()


func _refresh_owned_weaves() -> void:
	var count := player.weave_ranks.size()
	var expanded := weave_list_toggle.button_pressed
	weave_list_toggle.text = "%s Weaves (%d)" % ["Hide" if expanded else "Show", count]
	owned_weaves.visible = expanded and count > 0
	if not owned_weaves.visible:
		return
	var ranks := PackedStringArray()
	for id: StringName in Weaves.WEAVES:
		var rank: int = player.weave_ranks.get(id, 0)
		if rank > 0:
			ranks.append("%s ×%d" % [Weaves.WEAVES[id].name, rank])
	owned_weaves.text = "   ·   ".join(ranks)


func _fit_run_panel() -> void:
	run_panel.size.y = run_panel.get_combined_minimum_size().y
