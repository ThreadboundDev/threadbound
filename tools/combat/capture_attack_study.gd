extends SceneTree
## Offline reference for docs/art/attack-study/index.html. Run with a rendered
## Godot 4.8 build, --fixed-fps 60 and a disposable profile (see guide).
## Each sheet uses eight columns of raw character viewport frames, in tick order.
## The rig is shown in place, before 2D transform, outline and world effects.
const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
var player

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	if OS.get_environment("THREADBOUND_ISOLATED_DEMO_TEST") != "1" or Engine.physics_ticks_per_second != 60 or DisplayServer.get_name() == "headless":
		push_error("Use a disposable profile, 60 Hz physics and a rendering device.")
		quit(2)
		return
	change_scene_to_file(DEMO)
	await scene_changed
	player = current_scene.get_node("Player")
	var welcome = current_scene.get_node_or_null("PlaytestWelcome")
	if welcome:
		welcome.begin_button.pressed.emit()
		await create_timer(0.4, true).timeout
	current_scene.get_node("TutorialController").debug_complete_tutorial()
	current_scene.get_node("Run").spawns_paused = true
	player.global_position = Vector2(-250, -1295)
	player.velocity = Vector2.ZERO
	await _frames(65)
	var moves := [
		"first", "second", "ground", "low", "rise", "twin", "fair", "uair", "dair",
		"airrise", "spin", "burst", "water1", "water2", "water3", "wetspin",
		"wetburst", "shield", "cut", "grapple"
	]
	print("Writing character sheets in ", OS.get_user_data_dir())
	for move in moves:
		player.global_position = Vector2(-250, -1295)
		player.velocity = Vector2.ZERO
		player.restore_action_points(player.max_action_points)
		await _frames(30)
		player.last_direction = 1
		player.set_momentum(0.0)
		if move in ["twin", "fair", "uair", "dair", "airrise"] or move.begins_with("water") or move.begins_with("wet"):
			player.global_position.y -= 520
			await physics_frame
		player.ground_combo_reset_timer = 0
		match move:
			"grapple":
				var fixture = load("res://tools/grapple/verify_base_grapple.gd").new()
				var target = fixture._create_grapple_strike_target(player.global_position + Vector2(480, 0))
				current_scene.add_child(target.enemy)
				await physics_frame
				fixture._attach_gloves_to_enemy(player.current_gloves, target.hurtbox, target.shape)
				fixture.free()
				player.start_attack()
				assert(player.current_attack_uses_grapple_strike)
			"low", "ground", "first", "second":
				player.is_crouching = move == "low"
				player._begin_ground_combo_attack(&"forward")
			"rise", "airrise": player._begin_rising_slash()
			"twin": player._begin_air_double_attack(Vector2.RIGHT)
			"fair":
				Input.action_press("move_right")
				player._begin_air_double_attack(Vector2.RIGHT)
			"uair": player._begin_air_double_attack(Vector2.UP)
			"dair": player._begin_air_double_attack(Vector2.DOWN)
			"spin": player._begin_spin_special(1)
			"burst": player.start_attack(true)
			"shield":
				player._begin_shield_plant()
				await _frames(9)
				player._shield_plant_charge = player._shield_plant_capacity
				player._release_shield_plant()
			"cut":
				player.set_momentum(75.0)
				player._try_horizon_cut()
			_:
				# Simulate the rectangular water interface in the same empty room.
				player.debug_blue_water_power_unlocked = true
				player.enter_prototype_water(self.root, -2100)
				if move == "wetspin": player._begin_spin_special(1)
				elif move == "wetburst": player.start_attack(true)
				else: player._begin_air_double_attack(Vector2.RIGHT, int(move.right(1))-1)
		var windows := []
		# Begin on physics_frame. Pair the ensuing draw with the hitbox state
		# observed before the next physics step. Direct damage uses event markers.
		var frames: Array[Image] = []
		var impact := 0
		var tick := 0
		while player.is_attacking and tick < 160:
			if move in ["second", "ground"] and player.ground_combo_step < (1 if move == "second" else 2):
				player.ground_combo_queued = true
				player.ground_combo_queued_family = &"forward"
			await RenderingServer.frame_post_draw
			var img: Image = player.live_3d_visual._viewport.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(256, 288, Image.INTERPOLATE_LANCZOS)
			frames.append(img)
			await physics_frame
			tick += 1
			if player.attack_hitbox.active:
				windows.append(tick)
			if move == "grapple" and player.current_grapple_strike_landed and impact == 0:
				impact = tick
			if move == "shield" and player.attack_active_started and impact == 0:
				impact = tick
			if move == "cut" and player._cut_elapsed >= 0.57 and impact == 0:
				impact = tick
		if tick == 0 or tick == 160 or (windows.is_empty() and impact == 0):
			push_error(move)
			quit(1)
			return
		var sheet := Image.create(8*256, ceili(tick/8.0)*288, false, Image.FORMAT_RGBA8)
		for i in tick:
			sheet.blit_rect(frames[i], Rect2i(0, 0, 256, 288), Vector2i(i%8*256, floori(i/8.0)*288))
		if sheet.save_webp("user://" + move + ".webp", true, 0.91) != OK:
			push_error("Could not save " + move)
			quit(1)
			return
		print("SAMPLE ", move, " ", windows, " end=", tick, " impact ", impact)
		Input.action_release("move_right")
		player._prototype_water_surfaces.clear()
	current_scene.queue_free()
	await _frames(8)
	quit()
