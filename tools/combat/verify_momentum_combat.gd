extends SceneTree
## Run with --fixed-fps 60 and an isolated profile. Optional --capture-combat writes to user://.
const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const FLIER := "res://Src/Enemies/Threadling/threadling.tscn"
const LOOM := "res://Src/Enemies/Loomkin/loomkin.tscn"
var failures := 0
var count := 0
var player
var frame := 0
var recording := false
var reel := "sweep"


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	count += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", detail)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		# Hit pause ends on wall time. Fast headless runs can otherwise spend
		# dozens of simulated frames inside one 50 ms contact pause.
		if not recording and Engine.time_scale < 0.2:
			OS.delay_msec(16)
		if recording:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("user://%s%03d.jpg" % [reel, frame], 0.93)
			frame += 1


func _dummy(x: float, flying := false) -> Node:
	var foe: Node = load(FLIER if flying else LOOM).instantiate()
	foe.position = player.global_position + Vector2(x, 20 if flying else 68)
	current_scene.add_child(foe)
	foe.health_component.configure(500)
	foe.state_machine.set_physics_process(false)
	return foe


func _run() -> void:
	if OS.get_environment("THREADBOUND_ISOLATED_DEMO_TEST") != "1":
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
	# The combat suite only needs swing and hit cues. Release the chamber
	# loops while the dummy audio mixer still has time to drain playback.
	root.get_node("AudioManager").stop_all_loops()
	root.get_node("AudioManager").stop_music()
	player.global_position = Vector2(-250, -1295)
	player.velocity = Vector2.ZERO
	await _frames(65)
	_check(player.is_on_floor(), "Player is on the Chamber floor.")
	_check(InputMap.action_get_events(&"MomentumFinisher").size() == 2, "Keyboard and pad can trigger the cut.")
	var bar = current_scene.get_node("HUD/CombatHUD/HUDRoot/MomentumBar")
	_check(bar._cost == player.FINISHER_COST, "HUD shows the same cost the player spends.")
	var first := _dummy(165.0)
	var second := _dummy(-350.0)
	var far := _dummy(3200.0)
	await _frames(4)
	player.set_momentum(74.0)
	player._try_horizon_cut()
	_check(not player._cut and player.momentum == 74.0, "Below threshold nothing is spent.")
	player.set_momentum(100.0)
	var ap: int = player.current_action_points
	var hp: int = player.health_component.current_health
	var start: Vector2 = player.global_position
	player.last_direction = 1
	recording = OS.get_cmdline_user_args().has("--capture-combat")
	await _frames(14)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_X
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	key.pressed = false
	Input.parse_input_event(key)
	_check(player._cut != null and player.momentum == 25.0 and not player._flow_state_active,
			"Spending 75 leaves the surplus and exits Flow.")
	var incoming := DamageData.new()
	incoming.amount = 17
	incoming.source = first
	player.get_node("Hurtbox").receive_hit(incoming)
	await _frames(22)
	_check(player.health_component.current_health == hp and not player.is_hurt, "Windup and dash are armored.")
	_check(first.health_component.current_health == 500 and second.health_component.current_health == 500,
			"Damage waits until after the dash.")
	_check(player.global_position.x > start.x + 200.0, "The body swept forward.")
	var late := _dummy(300)
	player.get_node("Hurtbox").receive_hit(incoming)
	await _frames(16)
	var remaining: int = first.health_component.current_health
	_check(remaining < 500 and remaining == second.health_component.current_health,
			"Both sides of the visible screen are struck.")
	_check(far.health_component.current_health == 500 and late.health_component.current_health == 500,
			"Offscreen and newly spawned enemies are spared.")
	_check(player.current_action_points == ap and player.combo_hits == 0 and player.momentum == 25.0,
			"No AP spent, meter refund or chain from the ultimate.")
	await _frames(27)
	recording = false
	_check(not player.is_attacking and not player._cut and first.health_component.current_health == remaining,
			"One delayed hit and a clean exit.")
	_check(player.health_component.current_health == hp, "No damage during the hold.")
	player.get_node("Hurtbox").receive_hit(incoming)
	_check(player.health_component.current_health < hp, "Vulnerability returns after the cut.")
	for foe in [first, second, far, late]:
		foe.queue_free()
	await _frames(50)
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.set_momentum(0)
	await _frames(12)
	var target := _dummy(138)
	target.state_machine.set_physics_process(true)
	await _frames(2)
	reel = "lift"
	frame = 0
	recording = OS.get_cmdline_user_args().has("--capture-combat")
	Input.action_press("aim_right")
	player.start_attack()
	await _frames(5)
	player.start_attack()
	var first_meter := 0.0
	for i in 110:
		if player.combo_hits == 1:
			first_meter = player.momentum
		if player.combo_hits == 2:
			break
		await _frames(1)
	_check(player.combo_hits == 2, "Two connected basics form a chain.")
	_check(first_meter > 0 and player.momentum > first_meter, "Hit two builds meter even for a repeated move.")
	var earned: float = player.momentum
	player._on_attack_hit_landed(target.get_node("Hurtbox"), DamageData.new())
	_check(player.momentum == earned and player.combo_hits == 2, "Crowd overlaps cannot multiply one swing's gain.")
	Input.action_release("aim_right")
	Input.action_press("move_up")
	player.start_attack(true)
	Input.action_release("move_up")
	await _frames(8)
	_check(player._rising_slash_active and not player.is_on_floor()
			and player.live_3d_visual._current_action == &"rise_ground",
			"Confirmed second swing cancels into airborne rising pose.")
	# Contact pause is timed on the wall clock. Send inputs in animation
	# windows instead of assuming a fixed number of render frames.
	for i in 100:
		if player.attack_timer >= 0.27:
			break
		await _frames(1)
	print("Rise ", player.global_position, " target ", target.global_position, " hits ", player.combo_hits)
	_check(target.global_position.y < start.y - 70 and player.combo_hits >= 3, "Loomkin follows the player up.")
	Input.action_press("aim_up")
	player.start_attack()
	for i in 100:
		if not player._rising_slash_active:
			break
		await _frames(1)
	print("Apex ", player.global_position, " target ", target.global_position, " hits ", player.combo_hits)
	Input.action_release("aim_up")
	_check(player._is_overhead_sweep(), "Buffered up air follows the launcher.")
	for i in 100:
		if not player.current_attack_uses_air_double:
			break
		await _frames(1)
	print("Air ", player.global_position, " target ", target.global_position, " hits ", player.combo_hits, " meter ",player.momentum)
	_check(player.combo_hits >= 4, "The sweep catches the launched target.")
	_check(player.momentum - earned > earned, "Varied aerial follow-ups build faster than the opener.")
	_check(is_nan(player.live_3d_visual._rising_slash_angle), "Sword orientation released.")
	recording = false
	target.queue_free()
	incoming.source = null
	await _frames(85)
	_check(player.combo_hits == 0, "The chain expires.")
	player._credit_chain(&"ground")
	player.get_node("Hurtbox").receive_hit(incoming)
	_check(player.combo_hits == 0, "Taking a hit breaks the chain.")
	await _frames(55)
	player.global_position = start
	player.velocity = Vector2.ZERO
	await _frames(8)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(32, 500)
	wall.position = start - Vector2(200, 0)
	wall.add_child(shape)
	current_scene.add_child(wall)
	await _frames(3)
	player.last_direction = -1
	player.restore_action_points(player.max_action_points)
	player.spend_action_points(player.max_action_points)
	_check(player.current_action_points == 0, "All AP is on cooldown before the cut.")
	player.set_momentum(75.0)
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_LEFT_STICK
	stick.pressed = true
	Input.parse_input_event(stick)
	await _frames(2)
	stick.pressed = false
	Input.parse_input_event(stick)
	print("L3 ", player._cut, " meter ", player.momentum, " AP ", player.current_action_points)
	_check(player._cut != null and player.momentum == 0 and player.current_action_points == 0,
			"The exact price works with no action points.")
	await _frames(30)
	_check(player.global_position.x < start.x - 75 and player.global_position.x > wall.position.x,
			"A leftward cut stops at solid terrain.")
	player.reset_run_weaves()
	_check(not player._cut and not player.is_attacking and not player.should_ignore_health_damage(incoming),
			"Run reset cancels remaining damage and protection.")
	wall.queue_free()
	await _verify_twin_cut(start)
	await _verify_sword_timing(start)
	await _verify_forward_followup(start, false)
	await _verify_forward_followup(start, true)
	await _verify_sword_spike(start)
	await _verify_sword_spike(start, -1)
	await _verify_sword_spike(start, 1, true)
	await _verify_sword_spike(start, 1, false, true)
	# Finish temporary hit feedback and release the render targets before exit.
	await _frames(60)
	current_scene.queue_free()
	await _frames(8)
	print("MOMENTUM COMBAT ", count, " checks, ", failures, " failures")
	quit(int(failures > 0))


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _verify_twin_cut(start: Vector2) -> void:
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.last_direction = 1
	player.set_momentum(0.0)
	player.restore_action_points(player.max_action_points)
	await _frames(20)
	var target := _dummy(125.0)
	target.state_machine.set_physics_process(true)
	await _frames(3)
	frame = 0
	reel = "juggle"
	recording = OS.get_cmdline_user_args().has("--capture-combat")
	await _frames(6)
	var initial_ap: int = player.current_action_points
	var cost: int = player.neutral_special_action_point_cost
	Input.action_press("move_up")
	await _tap("SpecialAttack")
	_check(player._rising_slash_active and player.is_on_floor() and player.live_3d_visual._current_action == &"rise_ground"
			and absf(player.live_3d_visual.get_current_action_position() - player.attack_timer) < 0.001,
			"Grounded rise loads from the low sword guard before leaving the floor.")
	var rig: Skeleton3D = player.live_3d_visual._skeleton
	var hips := rig.find_bone("pelvis")
	var ankle := rig.find_bone("foot.R")
	var initial_hips := rig.get_bone_global_pose(hips).origin
	var lead := rig.find_bone("foot.L")
	var lead_plant := rig.get_bone_global_pose(lead).origin
	var planted := rig.get_bone_global_pose(ankle).origin
	await _frames(2)
	_check(rig.get_bone_global_pose(hips).origin.y < initial_hips.y - 0.04
			and planted.distance_to(rig.get_bone_global_pose(ankle).origin) < 0.01,
			"The hips lower while the loaded foot stays planted.")
	var loaded_hips := rig.get_bone_global_pose(hips).origin
	_check(lead_plant.distance_to(rig.get_bone_global_pose(lead).origin) < 0.01
			and absf(loaded_hips.z - lead_plant.z) < absf(initial_hips.z - lead_plant.z) - 0.04,
			"Weight moves over the planted shield leg before takeoff.")
	for cycle in 2:
		for i in 48:
			if player._rising_slash_active and player.attack_timer >= 0.30:
				break
			await _frames(1)
		_check(player._rising_slash_active and player.current_action_points == initial_ap - (cycle + 1) * cost,
				"Each rising cut spends the regular AP price.")
		Input.action_press("aim_right")
		await _tap("Attack")
		Input.action_release("aim_right")
		for i in 24:
			if player._twin_cut:
				break
			await _frames(1)
		_check(player._twin_cut, "A horizontal attack without steering starts neutral air.")
		for i in 14:
			if player._twin_hits > 0:
				break
			await _frames(1)
		_check(absf(target.global_position.y - player.global_position.y - 45.0) < 85.0,
				"Neutral cuts reach the body of the launched target.")
		print("First ", player.global_position, " target ", target.global_position, " hits ", player.combo_hits)
		_check(player._twin_hits == 1 and is_zero_approx(player.velocity.y), "First contact briefly suspends the player.")
		if cycle == 1:
			player.spend_action_points(player.current_action_points)
		await _tap("SpecialAttack")
		for i in 20:
			if player._twin_hits == player.TWIN_BOTH_HITS:
				break
			await _frames(1)
		print("Second ", player.global_position, " target ", target.global_position, " hits ", player.combo_hits)
		_check(player._twin_hits == player.TWIN_BOTH_HITS and player.combo_hits == (cycle + 1) * 3,
				"Two distinct hits connect in each neutral air.")
		for i in 14:
			if not player._twin_cut:
				break
			await _frames(1)
		if cycle == 0:
			_check(player._rising_slash_active and not player.is_on_floor(), "Return slash confirms an airborne relaunch.")
			_check(player.live_3d_visual._current_action == &"rise_air",
					"Airborne relaunch keeps the legs tucked instead of planting the feet.")
	Input.action_release("move_up")
	_check(not player._rising_slash_active and not player._twin_cut and player.current_action_points == 0,
			"An empty AP bar prevents the third launch.")
	await _frames(30)
	recording = false
	target.queue_free()
	await _frames(65)
	_check(player.is_on_floor() and player.live_3d_visual._twin_phase < 0.0, "The fighter lands and releases the arm pose.")
	player.restore_action_points(player.max_action_points)
	Input.action_press("move_up")
	await _tap("SpecialAttack")
	await _frames(18)
	Input.action_press("aim_right")
	await _tap("Attack")
	await _frames(9)
	_check(player._twin_cut and player._twin_hits == 0 and not is_zero_approx(player.velocity.y),
			"A missed neutral air never suspends the player.")
	var ap_left: int = player.current_action_points
	await _tap("SpecialAttack")
	await _frames(16)
	_check(not player._rising_slash_active and player.current_action_points == ap_left, "A miss cannot buy a relaunch.")
	Input.action_release("move_up")
	Input.action_press("move_right")
	await _tap("Attack")
	_check(player.current_attack_uses_air_double and not player._twin_cut, "Steering preserves forward air.")
	Input.action_release("move_right")
	Input.action_release("aim_right")
	await _frames(60)


# Check the projected weapon after the draw, just before the next physics step.
# Sample inside the blade so reach bonuses and the sector's chord don't change
# the result. This also catches a paused crossfade silently freezing the sword.
func _verify_sword_timing(start: Vector2) -> void:
	for facing in [1, -1]:
		for move in ["ground", "rise", "airrise", "twin", "fair"]:
			player.global_position = start
			player.velocity = Vector2.ZERO
			await _frames(20)
			player.last_direction = facing
			player.set_momentum(0.0)
			if move in ["airrise", "twin", "fair"]:
				player.global_position.y -= 520.0
				await physics_frame
			var steer := &"move_right" if facing == 1 else &"move_left"
			match move:
				"ground": player._begin_ground_combo_attack(&"forward")
				"rise", "airrise": player._begin_rising_slash()
				"fair", "twin":
					if move == "fair":
						Input.action_press(steer)
					player._begin_air_double_attack(Vector2(facing, 0))
			var tick := 0
			var hits: Array[int] = []
			var aligned := true
			var cancel_matches := true
			var drew_from_hip := false
			var extended_high := false
			var clean_reset := true
			var first_extended := false
			var lowered := false
			var raised := false
			var wrist_error := 0.0
			while player.is_attacking and tick < 90:
				if move == "ground" and player.ground_combo_step < 2 and not player.ground_combo_queued:
					player.start_attack()
				await physics_frame
				tick += 1
				if move == "twin" and player._is_attack_in_dash_cancel_window() == player.attack_hitbox.active:
					cancel_matches = false
				var points: PackedVector2Array = player.live_3d_visual._get_blade_world_points()
				if move in ["rise", "airrise", "twin"]:
					var rig: Skeleton3D = player.live_3d_visual._skeleton
					var seats: Dictionary = player.live_3d_visual.MASTER_WRIST_SEATS
					for side: String in seats:
						var offsets: Array = seats[side]
						var center: Vector3 = rig.get_bone_global_pose(rig.find_bone("hand." + side)) * offsets[0]
						var seat: Vector3 = rig.get_bone_global_pose(rig.find_bone("forearm." + side)) * offsets[1]
						wrist_error = maxf(wrist_error, center.distance_to(seat))
					if move == "airrise" and tick == 1:
						var tucked := rig.get_bone_global_pose(rig.find_bone("foot.R")).origin
						var hips := rig.get_bone_global_pose(rig.find_bone("pelvis")).origin
						_check(hips.y > 0.90 and tucked.y > 0.50,
								"Airborne gather tucks the back leg without a ground dip facing %d." % facing)
					if move != "twin" and tick == (12 if move == "rise" else 10):
						var hand := rig.get_bone_global_pose(rig.find_bone("hand.R")).origin
						var mask := rig.get_bone_global_pose(rig.find_bone("head")).origin
						var front := rig.get_bone_global_pose(rig.find_bone("foot.L")).origin
						var back := rig.get_bone_global_pose(rig.find_bone("foot.R")).origin
						_check(hand.y > mask.y + 0.22 and front.y > back.y + 0.24 and absf(front.z - back.z) > 0.25,
								"%s reaches overhead with a distinct lead knee facing %d." % [move, facing])
				if move == "twin" and points.size() == 2:
					var tip: Vector2 = points[1] - player.global_position
					var grip: Vector2 = points[0] - player.global_position
					var rig: Skeleton3D = player.live_3d_visual._skeleton
					var wrist := rig.get_bone_global_pose(rig.find_bone("hand.R")).origin
					var head := rig.get_bone_global_pose(rig.find_bone("head")).origin
					var hip := rig.get_bone_global_pose(rig.find_bone("thigh.L")).origin
					if tick <= 2 and tip.x * facing < 0.0 and grip.y > -50.0 and wrist.x > 0 and wrist.distance_to(hip) < 0.31:
						drew_from_hip = true
					if tick <= 9 and wrist.y > head.y + 0.1 and wrist.x < -0.25:
						extended_high = true
					if tick in range(8, 15):
						var sweep: Dictionary = player.get_sword_sweep_state()
						var active_trail: bool = not sweep.is_empty() and sweep.phase >= 0.0 and sweep.phase <= 1.0
						if player.attack_hitbox.active or active_trail:
							clean_reset = false
					if drew_from_hip and tick <= 8 and tip.x * facing > 100.0 and tip.y < -105.0:
						first_extended = true
					if first_extended and tick <= 15 and tip.y > 45.0 and wrist.x < -0.18:
						lowered = true
					if lowered and tip.y < -180.0 and grip.y < -120.0 and absf(tip.x - grip.x) < 15.0:
						raised = true
				if not player.attack_hitbox.active:
					continue
				hits.append(tick)
				var shape := player.attack_collision_polygon as CollisionPolygon2D
				if points.size() != 2 or not Geometry2D.is_point_in_polygon(
						shape.to_local(points[0].lerp(points[1], 0.8)), shape.polygon):
					print("Blade mismatch ", move, " ", facing, " tick ", tick, " ", points)
					aligned = false
			Input.action_release(steer)
			if move in ["rise", "airrise", "twin"]:
				_check(wrist_error < 0.0001, "%s both wrists seated facing %d (max %.5f mm)." % [move, facing, wrist_error * 1000.0])
			if move == "twin":
				_check(cancel_matches, "Twin Cut protects both contacts and releases the gap.")
				_check(extended_high, "Draw finishes above the head on the sword side.")
				_check(clean_reset, "Outside windup carries no damage or swing trail.")
				_check(raised, "Twin Cut draws across the hip, extends, drops and rises overhead facing %d." % facing)
			var expected := {
				"ground": range(8, 12) + range(22, 26) + range(43, 49),
				"rise": range(5, 14), "airrise": range(3, 12),
				"twin": range(3, 7) + range(16, 20), "fair": range(8, 13)
			}
			_check(tick < 90 and hits == expected[move], "%s facing %d active ticks %s" % [move, facing, hits])
			_check(aligned and not hits.is_empty(), "%s facing %d covers the visible edge." % [move, facing])

	player.global_position = start
	player.velocity = Vector2.ZERO
	player.last_direction = 1
	player.set_momentum(0.0)
	await _frames(30)
	var enemy := _dummy(125)
	enemy.state_machine.set_physics_process(true)
	await _frames(3)
	var ap: int = player.current_action_points
	reel = "ground"
	frame = 0
	recording = OS.get_cmdline_user_args().has("--capture-combat")
	Input.action_press("aim_right")
	player.start_attack()
	for i in 120:
		if not player.is_attacking:
			break
		if player.ground_combo_step < 2 and player.attack_timer > 0.08 and not player.ground_combo_queued:
			player.start_attack()
		await _frames(1)
	Input.action_release("aim_right")
	recording = false
	_check(player.combo_hits == 3, "A queued ground string lands all three swings against a moving Loomkin.")
	_check(player.is_on_floor() and player.current_action_points == ap and not player._rising_slash_active,
			"Basic attacks stay grounded and spend no launch AP.")
	enemy.queue_free()
	await _frames(30)

	# Speed upgrades should shorten a full chain without skipping its edge
	# contacts or squeezing out the follow-up input windows.
	player.add_run_weave(&"swift_form")
	player.add_run_weave(&"quick_stitch")
	player.set_momentum(95.0)
	player._begin_ground_combo_attack(&"forward")
	var counts := [0, 0, 0]
	var total := 0
	var safe := true
	while player.is_attacking and total < 90:
		if player.ground_combo_step < 2 and not player.ground_combo_queued:
			player.start_attack()
		safe = safe and player.ground_combo_attack_duration >= player.MIN_GROUND_COMBO_SEGMENT_TIME - 0.0001
		await physics_frame
		total += 1
		if player.attack_hitbox.active:
			counts[player.ground_combo_step] += 1
	_check(safe and total < 62 and counts.min() >= 3, "Speed weaves preserve three readable contacts %s." % [counts])
	player.reset_run_weaves()


func _verify_forward_followup(start: Vector2, hold: bool) -> void:
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.last_direction = 1
	player.set_momentum(0.0)
	player.restore_action_points(player.max_action_points)
	await _frames(40)
	var target := _dummy(155)
	target.state_machine.set_physics_process(true)
	await _frames(10)
	var hp: int = player.health_component.current_health
	Input.action_press("aim_right")
	Input.action_press("move_up")
	player.start_attack(true)
	Input.action_release("move_up")
	for i in 60:
		if player._rising_slash_active and player.attack_timer >= 0.28:
			break
		await _frames(1)
	Input.action_press("move_right")
	player.start_attack()
	for i in 42:
		if player.current_attack_uses_air_double:
			break
		await _frames(1)
	_check(player._is_forward_air(), "Steering during the launch buffer selects forward air.")
	await _frames(7)
	_check(target.global_position.x - player.global_position.x > 80.0,
			"Buffered steering leaves room for the edge to extend before contact.")
	if not hold:
		Input.action_release("move_right")
	await _frames(24)
	Input.action_release("move_right")
	Input.action_release("aim_right")
	print("Forward hold=", hold, " separation=", target.global_position.x - player.global_position.x, " hp=", player.health_component.current_health)
	_check(player.combo_hits == 2 and player.health_component.current_health == hp
			and target.global_position.x > player.global_position.x + 85.0,
			"Forward air sends a suspended Loomkin clear without trading body damage.")
	target.queue_free()


func _verify_sword_spike(start: Vector2, facing := 1, flying := false, miss_return := false) -> void:
	player.reset_run_weaves()
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.last_direction = facing
	player.set_momentum(0.0)
	player.restore_action_points(player.max_action_points)
	await _frames(40)
	var target := _dummy(facing * 125.0, flying)
	target.state_machine.set_physics_process(true)
	await _frames(3)
	frame = 0
	reel = "chop_left" if facing < 0 else ("chop_flying" if flying else "chop")
	recording = not miss_return and OS.get_cmdline_user_args().has("--capture-combat")
	await _frames(6)
	var aim := "aim_right" if facing > 0 else "aim_left"
	Input.action_press(aim)
	Input.action_press("move_up")
	await _tap("SpecialAttack")
	Input.action_release("move_up")
	for i in 48:
		if player._rising_slash_active and player.attack_timer >= 0.30:
			break
		await _frames(1)
	await _tap("Attack")
	Input.action_release(aim)
	for i in 30:
		if player._twin_hits == 1:
			break
		await _frames(1)
	_check(player._twin_hits == 1, "Rising Slash sets up the optional overhead branch.")
	if facing < 0:
		player.spend_action_points(player.current_action_points)
	var ap: int = player.current_action_points
	await _tap("Attack")
	if miss_return:
		target.queue_free()
		await _frames(24)
		_check(not player.is_attacking and player.combo_hits == 2 and player.live_3d_visual._sword_spike_phase < 0.0,
				"A missed return cut drops a buffered sword spike.")
		return
	for i in 30:
		if player.live_3d_visual._sword_spike_phase >= 0.0:
			break
		await _frames(1)
	_check(player._twin_hits == player.TWIN_BOTH_HITS and player.combo_hits == 3,
			"Overhead windup waits for both confirmed cuts.")
	var before: Vector2 = target.global_position
	var contact := false
	var aligned := true
	var braced := false
	var chopped := false
	for i in 38:
		if not player._twin_cut:
			break
		await _frames(1)
		var blade: PackedVector2Array = player.live_3d_visual._get_blade_world_points()
		if blade.size() == 2:
			var support: Vector2 = player.live_3d_visual.get_shield_plant_offset()
			var grip: Vector2 = blade[0] - player.global_position
			if grip.y < -135.0 and support.y < -110.0 and support.distance_to(grip) < 48.0:
				braced = true
			if braced and blade[1].y > player.global_position.y + 35.0:
				chopped = true
		if player.air_attack_active_strike == 2:
			var shape := player.attack_collision_polygon as CollisionPolygon2D
			aligned = aligned and not player.get_sword_sweep_state().is_empty() and blade.size() == 2 \
					and Geometry2D.is_point_in_polygon(shape.to_local(blade[0].lerp(blade[1], 0.8)), shape.polygon)
			contact = contact or (target.velocity.y > 850.0 and target.velocity.x * facing > 0.0)
	_check(chopped, "Both arms gather above the head before the sword cuts down.")
	_check(aligned, "Overhead contact follows the mirrored blade and its trail.")
	_check(contact and player.combo_hits == 4, "One sword strike spikes the suspended %s." % ("Threadling" if flying else "Loomkin"))
	_check(player.current_action_points == ap, "Sword finish costs no extra AP.")
	_check(not player._twin_cut and player.live_3d_visual._sword_spike_phase < 0.0 and not player.attack_hitbox.active,
			"Sword follow-through releases the rig and attack volume.")
	# Fliers resume hovering as soon as Hurt ends. Observe the floor contact
	# itself, even if the target has lifted off by the end of the capture.
	var landed := false
	var inverted := false
	var visual = player.live_3d_visual
	var rig: Skeleton3D = visual._skeleton
	for i in 38:
		await _frames(1)
		if visual._spin_recovery >= 0.0:
			var head := rig.get_bone_global_pose(rig.find_bone("head")).origin
			var pelvis := rig.get_bone_global_pose(rig.find_bone("pelvis")).origin
			if head.y < pelvis.y - 0.22 and player.velocity.y > 0.0 and not player.is_attacking and not player.attack_hitbox.active:
				inverted = true
		if flying and i == 3:
			Input.action_press("move_right")
			await _tap("Attack")
			Input.action_release("move_right")
			_check(player.is_attacking and not player._twin_cut and visual._spin_recovery < 0.0,
					"Forward air can take over during the airborne spin.")
		if target.global_position.y > before.y + 180.0 and target.is_on_floor():
			landed = true
	_check(inverted and visual._spin_recovery < 0.0, "The somersault carries through the fall and releases the pose.")
	_check(landed, "Spike sends the target back to solid ground.")
	recording = false
	target.queue_free()
