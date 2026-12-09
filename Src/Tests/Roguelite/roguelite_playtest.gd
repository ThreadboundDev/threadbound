extends Node2D

const ENEMY_SCENE := preload("res://Src/Tests/Roguelite/blockout_enemy.tscn")
const Enemy := preload("res://Src/Tests/Roguelite/blockout_enemy.gd")
const WAVE_ORDER := [Enemy.Role.BUMPER, Enemy.Role.FLYER, Enemy.Role.BUMPER, Enemy.Role.BELL, Enemy.Role.FLYER]
const MIN_SPAWN_DISTANCE := 340.0
const MAX_SPAWN_DISTANCE := 1290.0
const DESPAWN_DISTANCE := 1820.0
const FALL_Y := 1620.0

enum Stage { ENTRY, SHORE, DOCK, CLEAR }

@export var placed_enemies := false

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var player_health: HealthComponent = $Player/HealthComponent
@onready var entry: Marker2D = $Markers/Entry
@onready var shore_start: Marker2D = $Markers/ShoreStart
@onready var dock_threshold: Marker2D = $Markers/DockThreshold
@onready var dock_guard: Marker2D = $Markers/DockGuard
@onready var cache: Node2D = $Markers/CisternCache
@onready var roaming: Node2D = $RunActors/Roaming
@onready var guards: Node2D = $RunActors/Dock
@onready var objective: Label = $HUD/RunPanel/Margin/Rows/Objective
@onready var stats: Label = $HUD/RunPanel/Margin/Rows/Stats
@onready var controls: Label = $HUD/RunPanel/Margin/Rows/Controls
@onready var spawn_lanes: Array[Node] = $SpawnLanes.get_children()

var stage := Stage.ENTRY
var pressure_time := 0.0
var next_wave := 0.0
var defeated_count := 0
var total_spawned := 0
var wave_index := 0
var retry_queued := false
var cache_collected := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	restart()


func _physics_process(delta: float) -> void:
	if retry_queued:
		return
	if player.global_position.y > FALL_Y:
		_queue_retry()
		return
	if stage == Stage.ENTRY and player.global_position.x >= shore_start.global_position.x:
		_begin_shore()
	if stage == Stage.SHORE:
		if player.global_position.x >= dock_threshold.global_position.x:
			_begin_dock()
		else:
			_update_shore(delta)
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
		_:
			return
	get_viewport().set_input_as_handled()


# The player already delegates deaths in isolated test levels through this hook.
func handle_player_tutorial_death(body: CharacterBody2D) -> bool:
	if body != player:
		return false
	_queue_retry()
	return true


func get_exploration_music_key() -> StringName:
	return &"music_blue_night" if stage == Stage.DOCK or stage == Stage.CLEAR else &"music_blue_day"


func _queue_retry() -> void:
	if not retry_queued:
		retry_queued = true
		restart.call_deferred()


func restart() -> void:
	stage = Stage.ENTRY
	pressure_time = 0.0
	next_wave = 0.65
	defeated_count = 0
	total_spawned = 0
	wave_index = 0
	cache_collected = false
	cache.show()
	retry_queued = false
	rng.seed = 27
	_clear_actors(roaming)
	_clear_actors(guards)
	player.call("revive_for_tutorial", entry.global_position)
	# Clear the short invulnerability timer after a fall or an enemy hit.
	player_health.configure(player_health.max_health)
	player.reset_physics_interpolation()
	camera.reset_smoothing()
	_refresh_hud()
	AudioManager.call_deferred("play_exploration_music")


func _begin_shore() -> void:
	stage = Stage.SHORE
	if placed_enemies:
		for role in spawn_lanes.size():
			var marker := spawn_lanes[role].get_child(1) as Marker2D
			_spawn_enemy(role, marker.global_position, roaming)


func _update_shore(delta: float) -> void:
	pressure_time += delta
	if placed_enemies:
		return

	for enemy in roaming.get_children():
		if absf(enemy.global_position.x - player.global_position.x) > DESPAWN_DISTANCE or enemy.global_position.y > FALL_Y:
			roaming.remove_child(enemy)
			enemy.queue_free()

	next_wave -= delta
	if next_wave > 0.0:
		return
	next_wave = 0.45
	if roaming.get_child_count() >= live_cap():
		return

	var role: int = WAVE_ORDER[wave_index % WAVE_ORDER.size()]
	var marker := _pick_spawn_marker(role)
	if marker == null:
		return
	_spawn_enemy(role, marker.global_position, roaming)
	wave_index += 1
	next_wave = spawn_interval()


func spawn_interval() -> float:
	return lerpf(5.2, 1.9, clampf(pressure_time / 70.0, 0.0, 1.0))


func live_cap() -> int:
	return 3 + mini(floori(pressure_time / 30.0), 2)


func _pick_spawn_marker(role: int) -> Marker2D:
	var available: Array[Marker2D] = []
	for point in spawn_lanes[role].get_children():
		var marker := point as Marker2D
		var distance := marker.global_position.distance_to(player.global_position)
		if distance < MIN_SPAWN_DISTANCE or distance > MAX_SPAWN_DISTANCE:
			continue
		var open := true
		for enemy in roaming.get_children():
			if enemy.global_position.distance_to(marker.global_position) < 150.0:
				open = false
				break
		if open:
			available.append(marker)
	if available.is_empty():
		return null
	return available[rng.randi_range(0, available.size() - 1)]


func _spawn_enemy(role: int, position_in_level: Vector2, parent: Node2D, guard := false) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.role = role
	enemy.player = player
	enemy.dock_guard = guard
	enemy.position = parent.to_local(position_in_level)
	enemy.defeated.connect(_on_enemy_defeated.bind(guard))
	parent.add_child(enemy)
	total_spawned += 1


func _begin_dock() -> void:
	stage = Stage.DOCK
	_clear_actors(roaming)
	_spawn_enemy(Enemy.Role.BELL, dock_guard.global_position, guards, true)
	AudioManager.play_exploration_music()


func _on_enemy_defeated(guard: bool) -> void:
	defeated_count += 1
	if guard:
		stage = Stage.CLEAR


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
		parent.remove_child(child)
		child.queue_free()


func _refresh_hud() -> void:
	match stage:
		Stage.ENTRY:
			objective.text = "Reach the eastern dock"
		Stage.SHORE:
			objective.text = "Cross the shore  →"
		Stage.DOCK:
			objective.text = "Defeat the dock Bell"
		Stage.CLEAR:
			objective.text = "Shore cleared"

	var mode := "Placed enemies" if placed_enemies else "Escalating spawns"
	var active := roaming.get_child_count()
	stats.text = "%s  •  %02ds  •  %d defeated" % [mode, floori(pressure_time), defeated_count]
	if stage == Stage.SHORE and not placed_enemies:
		stats.text += "  •  %d/%d active" % [active, live_cap()]
	controls.text = "R  Restart     B  %s" % ["Switch to escalating spawns" if placed_enemies else "Switch to placed enemies"]
