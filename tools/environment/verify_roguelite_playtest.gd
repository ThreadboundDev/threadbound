extends SceneTree
## Exercises the isolated scene through the real player, health and input hooks.

const ROOM := "res://Src/Tests/Roguelite/blue_roguelite_playtest.tscn"
const SAVE := "user://demo_save.cfg"

var room
var player: CharacterBody2D
var health: Node
var roaming: Node2D
var checks := 0
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func verify() -> void:
	var save_hash := FileAccess.get_sha256(SAVE)
	var scene := load(ROOM) as PackedScene
	if scene == null or not scene.can_instantiate():
		push_error("Cannot load the roguelite playtest scene.")
		quit(1)
		return

	room = scene.instantiate()
	root.add_child(room)
	current_scene = room
	var debug_canvas := root.get_node_or_null("DebugUI/DebugCanvas") as CanvasLayer
	if debug_canvas:
		debug_canvas.hide()
	player = room.get_node("Player")
	health = player.get_node("HealthComponent")
	roaming = room.get_node("RunActors/Roaming")
	await frames(32)
	check(player.is_on_floor() and room.stage == room.Stage.ENTRY, "The real player starts on the west landing.")
	check(roaming.get_child_count() == 0, "The first arrival has a short lead-in.")
	verify_paint_and_lake()
	verify_music("bamboo_battle_1.wav")
	await capture("blue-roguelite-entry")

	var normal_health: int = health.max_health
	health.configure(10000)
	await frames(32)
	check(room.stage == room.Stage.ENTRY and room.total_spawned > 0, "Escalating spawns start on the west landing.")
	Input.action_press(&"move_right")
	for frame in 210:
		if room.stage == room.Stage.SHORE:
			break
		await physics_frame
	Input.action_release(&"move_right")
	check(room.stage == room.Stage.SHORE, "Walking out of the landing continues into the shore.")
	await frames(110)
	check(room.total_spawned > 0, "Pressure spawns enemies in reach.")
	check(roaming.get_child_count() <= room.live_cap(), "The live cap is respected.")

	var early_interval: float = room.spawn_interval()
	room.pressure_time = 39.0
	await move_to(Vector2(2240, 730))
	await frames(600)
	check(room.pressure_time > 42.0 and roaming.get_child_count() == room.live_cap(), "The roster fills its cap after 42 seconds.")
	var full_roster_count: int = room.total_spawned
	await frames(260)
	check(room.total_spawned > full_roster_count and roaming.get_child_count() <= room.live_cap(),
		"New enemies keep arriving with a full roster past the reported stall.")
	room.pressure_time = 74.0
	check(room.spawn_interval() < early_interval and room.live_cap() == 5, "Pressure reaches a bounded faster rate.")
	await verify_spawn_controls()
	verify_spawn_fallback()
	await capture("blue-roguelite-shore")
	var distant_enemy := roaming.get_child(0) as Node2D
	distant_enemy.global_position = Vector2(1510, 730)
	await move_to(Vector2(4140, 730))
	check(not is_instance_valid(distant_enemy), "Enemies left far behind free their slots for the next area.")

	await move_to(Vector2(4470, 730))
	var dock := room.get_node("RunActors/Dock") as Node2D
	check(room.stage == room.Stage.DOCK, "Crossing the dock threshold starts the authored fight.")
	check(dock.get_child_count() == 1, "The dock has one authored guard.")
	verify_music("bamboo_battle_2.wav")
	var guard: Node2D = dock.get_child(0)
	check(guard.get("dock_guard") and guard.get("role") == room.Enemy.Role.BELL, "The dock guard is a larger Bell.")
	await move_to(Vector2(4775, 730))
	await frames(22)
	await capture("blue-roguelite-bell")
	var dock_spawned: int = room.total_spawned
	await frames(100)
	check(room.total_spawned > dock_spawned and roaming.get_child_count() <= room.live_cap(), "Roaming spawns continue during the dock fight.")
	check(hit(guard.get_node("Hurtbox"), 1000, player), "The guard receives normal player damage.")
	await frames(2)
	check(room.stage == room.Stage.CLEAR, "Beating the dock Bell clears the level.")
	var cleared_spawned: int = room.total_spawned
	await move_to(Vector2(5780, 730))
	await frames(110)
	check(room.total_spawned > cleared_spawned and room.stage == room.Stage.CLEAR,
		"Pressure keeps spawning at the far end after the Bell is defeated.")

	health.configure(normal_health)
	key(KEY_B)
	await frames(32)
	check(room.placed_enemies and room.stage == room.Stage.ENTRY and health.current_health == health.max_health,
		"B changes mode and starts a fresh attempt.")
	check(room.SPAWN_SPEEDS[room.spawn_speed_index] == 3.0, "Changing modes preserves the selected spawn speed.")
	verify_music("bamboo_battle_1.wav")
	await move_to(Vector2(2210, 730))
	check(roaming.get_child_count() == 3, "Placed mode gives one of each enemy role.")
	var roster: Dictionary = {}
	for enemy in roaming.get_children():
		roster[enemy.role] = true
	check(roster.size() == 3, "The roster covers flyer, bumper and Bell.")
	await frames(350)
	check(room.total_spawned == 3, "Placed mode stays fixed over time.")

	await move_to(Vector2(2390, 922))
	check(player.call("is_in_prototype_water"), "The pier gap leads into the real swim volume.")
	await move_to(Vector2(2790, 1200))
	check(room.cache_collected and not room.cache.visible, "Swimming to the cache claims it once.")
	check(float(room.get_node("Volumes/CisternWater").get("underwater_view")) > 0.8,
		"The lake presentation switches to its submerged view around the swimmer.")
	await capture("blue-roguelite-underwater")
	await move_to(Vector2(3485, 965))
	action(&"move_right", true)
	await frames(115)
	action(&"move_right", false)
	check(player.position.x >= 4100 and not player.call("is_in_prototype_water") and player.is_on_floor(),
		"Swimming right leads up the cistern exit ramp (position %s)." % player.position)
	await move_to(Vector2(2540, 350))
	check(player.is_on_floor(), "The high route provides usable landing surfaces.")
	await move_to(Vector2(2700, 730))
	check(player.is_on_floor(), "The east end of the main pier supports the player.")
	key(KEY_R)
	await frames(26)
	check(room.placed_enemies and room.stage == room.Stage.ENTRY and not room.cache_collected,
		"R retains the comparison mode and restores the cache.")
	await verify_pier_jump()
	await verify_grapple_route()
	await verify_player_attack()

	for role in 3:
		await verify_enemy(role)
	check(FileAccess.get_sha256(SAVE) == save_hash, "The trial leaves the story save intact.")
	await capture_paint_reference()
	room.queue_free()
	await frames(3)
	print("ROGUELITE PLAYTEST: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func verify_spawn_controls() -> void:
	var default_interval: float = room.spawn_interval()
	key(KEY_EQUAL)
	key(KEY_KP_ADD)
	key(KEY_EQUAL)
	key(KEY_EQUAL)
	await frames(2)
	var fast_interval: float = room.spawn_interval()
	check(room.SPAWN_SPEEDS[room.spawn_speed_index] == 3.0 and is_equal_approx(fast_interval * 3.0, default_interval),
		"Plus and keypad plus increase cadence to the supported maximum.")
	key(KEY_MINUS)
	await frames(2)
	check(room.spawn_interval() > fast_interval, "Minus slows the cadence during the same attempt.")
	key(KEY_EQUAL)
	key(KEY_P)
	await frames(2)
	var stopped_clock: float = room.pressure_time
	var stopped_timer: float = room.next_wave
	var stopped_count: int = room.total_spawned
	await frames(100)
	check(room.spawns_paused and is_equal_approx(room.pressure_time, stopped_clock) and
		is_equal_approx(room.next_wave, stopped_timer) and room.total_spawned == stopped_count,
		"P freezes the spawn clock and pending arrival.")
	key(KEY_P)
	await frames(80)
	check(not room.spawns_paused and room.total_spawned > stopped_count, "P resumes arrivals at the selected rate.")

	paused = true
	stopped_clock = room.pressure_time
	stopped_count = room.total_spawned
	await frames(85)
	check(is_equal_approx(room.pressure_time, stopped_clock) and room.total_spawned == stopped_count,
		"Pausing the game also freezes arrivals.")
	paused = false


func verify_spawn_fallback() -> void:
	var preferred_role: int = room.Enemy.Role.BUMPER
	var originals: Dictionary = {}
	for marker: Marker2D in room.spawn_lanes[preferred_role].get_children():
		originals[marker] = marker.position
		marker.global_position = player.global_position
	var fallback: Marker2D = room._pick_spawn_marker(preferred_role)
	for marker: Marker2D in originals:
		marker.position = originals[marker]
	check(fallback != null and fallback.get_parent().get_index() != preferred_role,
		"An unavailable preferred lane falls back to another enemy role.")


func verify_enemy(role: int) -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	var spawn_position := Vector2(490, 538 if role == room.Enemy.Role.FLYER else 743)
	room._spawn_enemy(role, spawn_position, roaming)
	var enemy := roaming.get_child(0) as CharacterBody2D
	var initial_health: int = health.current_health
	await frames(115)
	check(health.current_health < initial_health, "Enemy role %d can land its telegraphed attack." % role)
	check(hit(enemy.get_node("Hurtbox"), 1000, player), "Enemy role %d receives player damage." % role)
	await frames(2)
	check(room.defeated_count == 1 and roaming.get_child_count() == 0, "Enemy role %d leaves the roster when defeated." % role)
	await frames(15)
	hit(player.get_node("Hurtbox"), 1000, null)
	await frames(30)
	check(room.stage == room.Stage.ENTRY and health.current_health == health.max_health,
		"Defeat returns to a fresh attempt for role %d." % role)


func verify_pier_jump() -> void:
	room.stage = room.Stage.CLEAR
	await move_to(Vector2(2245, 730))
	action(&"move_right", true)
	action(&"Jump", true)
	await frames(17)
	var air_position := player.position
	action(&"Jump", false)
	await frames(49)
	action(&"move_right", false)
	await frames(10)
	check(player.global_position.x > 2455.0 and player.is_on_floor(),
		"A normal jump crosses the pier gap (air %s, end %s)." % [air_position, player.position])


func verify_player_attack() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	action(&"move_right", true)
	await frames(2)
	action(&"move_right", false)
	room._spawn_enemy(room.Enemy.Role.BELL, Vector2(805, 743), roaming)
	var bell_health := roaming.get_child(0).get_node("HealthComponent")
	action(&"aim_right", true)
	action(&"Attack", true)
	await frames(15)
	action(&"Attack", false)
	action(&"aim_right", false)
	await frames(30)
	check(bell_health.current_health < bell_health.max_health, "The equipped player's normal attack damages the Bell.")


func verify_grapple_route() -> void:
	await move_to(Vector2(1600, 730))
	var gloves: Node = player.get("current_gloves")
	action(&"aim_up", true)
	action(&"Grapple", true)
	var attached := false
	for index in 42:
		await physics_frame
		if gloves.call("is_grapple_attached"):
			attached = true
			break
	action(&"Grapple", false)
	action(&"aim_up", false)
	check(attached, "The real grapple attaches to the upper gantry from the lower pier.")


func hit(hurtbox: Area2D, amount: int, source: Node) -> bool:
	var damage := DamageData.new()
	damage.source = source
	damage.amount = amount
	damage.hit_pause = 0.0
	return hurtbox.receive_hit(damage)


func verify_music(file: String) -> void:
	var music := root.get_node("AudioManager").get("_music_player") as AudioStreamPlayer
	check(music != null and music.playing and music.stream != null and music.stream.resource_path.ends_with(file),
		"The Music bus plays %s." % file)


func verify_paint_and_lake() -> void:
	var painting := room.get_node("Paint/ShorePainting") as Sprite2D
	check(painting.texture.get_size() == Vector2(6390, 1950) and painting.position == Vector2(-240, -330) and not painting.centered,
		"The Krita export lines up with the 1:1 blockout canvas.")
	var paint_image := painting.texture.get_image()
	check(paint_image.get_pixel(3180, 150).a == 0.0 and paint_image.get_pixel(570, 1210).a > 0.9,
		"The painted shore is opaque and its empty sky shows the parallax behind it.")
	var far := room.get_node("BlueVillageBackdrop/FarCliffs") as Parallax2D
	var village := room.get_node("BlueVillageBackdrop/LakesideVillage") as Parallax2D
	check(far.scroll_scale.x < village.scroll_scale.x and far.get_node("Art").texture.resource_path.ends_with("far_sky_cliffs.png") and
		village.get_node("Art").texture.resource_path.ends_with("near_lake_village.png"), "Blue Village artwork uses two parallax speeds.")
	var water: Node2D = room.get_node("Volumes/CisternWater")
	var fill := water.get_node("WaterPreviewFill") as Polygon2D
	var material := fill.material as ShaderMaterial
	check(water.get("lake_presentation") and water.get("painted_surface") and water.has_node("LakeReflectionCapture") and
		material.shader.resource_path.ends_with("polygon_lake.gdshader"), "The swimmable cistern uses the reflective Blue lake presentation.")


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)


func action(name: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = pressed
	Input.parse_input_event(event)


func move_to(point: Vector2) -> void:
	player.global_position = point
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await frames(22)


func frames(count: int) -> void:
	for index in count:
		await physics_frame
	await process_frame


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	var directory := OS.get_cmdline_user_args()[0]
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(name + ".png")) == OK, "Saved " + name)


func capture_paint_reference() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	var directory := OS.get_cmdline_user_args()[0]
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.world_2d = World2D.new()
	viewport.size = Vector2i(6390, 1950)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.canvas_transform = Transform2D(0.0, Vector2(240, 330))
	for layer_name in ["BlockoutBackdrop", "Geometry", "Volumes", "BlockoutSigns"]:
		var layer := room.get_node(layer_name).duplicate() as Node2D
		layer.show()
		if layer_name == "Geometry":
			for body in layer.get_children():
				body.show()
		elif layer_name == "Volumes":
			for volume in layer.get_children():
				volume.set("lake_presentation", false)
				volume.set("painted_surface", false)
		viewport.add_child(layer)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image().save_png(directory.path_join("blue-roguelite-krita-reference.png"))
	check(result == OK, "Saved the full-scale Krita reference.")
	viewport.queue_free()
	await process_frame
