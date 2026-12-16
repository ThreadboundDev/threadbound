extends SceneTree
## Exercises the isolated scene through the real player, health and input hooks.

const ROOM := "res://Src/Tests/Roguelite/blue_roguelite_playtest.tscn"
const SAVE := "user://demo_save.cfg"
const GAMEPLAY_CONFIG := "user://gameplay.cfg"
const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")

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
	var gameplay_hash := FileAccess.get_sha256(GAMEPLAY_CONFIG) if FileAccess.file_exists(GAMEPLAY_CONFIG) else ""
	var scene := load(ROOM) as PackedScene
	if scene == null or not scene.can_instantiate():
		push_error("Cannot load the roguelite playtest scene.")
		quit(1)
		return

	room = scene.instantiate()
	root.add_child(room)
	current_scene = room
	room.elite_rng.seed = 27
	var debug_canvas := root.get_node_or_null("DebugUI/DebugCanvas") as CanvasLayer
	if debug_canvas:
		debug_canvas.hide()
	player = room.get_node("Player")
	health = player.get_node("HealthComponent")
	roaming = room.get_node("RunActors/Roaming")
	await frames(32)
	check(player.is_on_floor() and room.stage == room.Stage.ENTRY, "The real player starts on the west landing.")
	check(roaming.get_child_count() == 0, "The first arrival has a short lead-in.")
	check(not room.has_node("BlockoutSigns"), "The in-world route labels were removed.")
	verify_run_timer()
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
	check(room._live_enemies(roaming).size() <= room.live_cap(), "The live cap is respected.")

	var early_interval: float = room.spawn_interval()
	room.pressure_time = 39.0
	await move_to(Vector2(2240, 730))
	await frames(600)
	check(room.pressure_time > 42.0 and room._live_enemies(roaming).size() == room.live_cap(), "The roster fills its cap after 42 seconds.")
	var full_roster_count: int = room.total_spawned
	# Observe a full interval in game time, so combat hit pause cannot shorten it.
	await create_timer(room.spawn_interval() + 0.25, false, true).timeout
	check(room.total_spawned > full_roster_count and room._live_enemies(roaming).size() <= room.live_cap(),
		"New enemies keep arriving with a full roster past the reported stall.")
	room.pressure_time = 600.0
	check(room.spawn_interval() < early_interval and room.live_cap() == 8, "Ten minutes increases spawn cadence and population.")
	await verify_spawn_controls()
	verify_spawn_fallback()
	verify_spawn_weights()
	await capture("blue-roguelite-shore")
	var distant_enemy: Node2D = room._live_enemies(roaming)[0]
	distant_enemy.global_position = Vector2(1510, 730)
	await move_to(Vector2(4140, 730))
	check(not is_instance_valid(distant_enemy), "Enemies left far behind free their slots for the next area.")

	await move_to(Vector2(4470, 730))
	check(room.stage == room.Stage.DOCK and room.objective.text == "Dock reached  •  Keep fighting",
		"Reaching the dock continues the run without a boss objective.")
	verify_music("bamboo_battle_2.wav")
	await move_to(Vector2(4775, 730))
	await frames(22)
	await capture("blue-roguelite-dock")
	var dock_spawned: int = room.total_spawned
	await frames(230)
	check(room.total_spawned > dock_spawned and room._live_enemies(roaming).size() <= room.live_cap(), "Roaming spawns continue at the dock.")
	var east_spawned: int = room.total_spawned
	await move_to(Vector2(5780, 730))
	await frames(230)
	check(room.total_spawned > east_spawned and room.stage == room.Stage.DOCK,
		"Pressure keeps spawning at the far end of the dock.")
	var before_skip: float = room.pressure_time
	key(KEY_T)
	await frames(2)
	check(room.pressure_time >= before_skip + 300.0, "T advances the difficulty clock by five minutes.")
	check(room.spindle_timer.clock.text.begins_with("%02d:" % floori(room.pressure_time / 60.0)),
		"The visible timer follows the debug time skip.")

	health.configure(normal_health)
	key(KEY_B)
	await frames(32)
	check(room.placed_enemies and room.stage == room.Stage.ENTRY and health.current_health == health.max_health,
		"B changes mode and starts a fresh attempt.")
	check(room.SPAWN_SPEEDS[room.spawn_speed_index] == 3.0, "Changing modes preserves the selected spawn speed.")
	verify_music("bamboo_battle_1.wav")
	health.configure(10000)
	await move_to(Vector2(2210, 730))
	check(room._live_enemies(roaming).size() == 4, "Placed mode gives one of each enemy role.")
	var roster: Dictionary = {}
	for enemy in room._live_enemies(roaming):
		roster[enemy.scene_file_path.get_file()] = true
	check(roster.has_all(["threadling.tscn", "loomkin.tscn", "snagback.tscn", "tensioner.tscn"]), "The roster includes Snagback alongside the three original demo scenes.")
	await frames(350)
	check(room.total_spawned == 4, "Placed mode stays fixed over time.")

	await move_to(Vector2(2390, 922))
	check(player.call("is_in_prototype_water"), "The pier gap leads into the real swim volume.")
	await move_to(Vector2(2790, 1200))
	check(room.cache_collected and not room.cache.visible, "Swimming to the cache claims it once.")
	var lake := room.get_node("Volumes/CisternWater") as GreyboxPolygonWater2D
	for _tick in range(90):
		if lake.underwater_view > 0.8:
			break
		await process_frame
	check(lake.underwater_view > 0.8,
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
	health.configure(normal_health)
	key(KEY_R)
	await frames(26)
	check(room.placed_enemies and room.stage == room.Stage.ENTRY and not room.cache_collected,
		"R retains the comparison mode and restores the cache.")
	await verify_pier_jump()
	await verify_grapple_route()
	await verify_attack_tempo()
	await verify_player_attack()

	for role in room.ENEMY_SCENES.size():
		await verify_enemy(role)
	await verify_threadling_range()
	await verify_enemy_spacing()
	await verify_elite_scaling()
	verify_experience_rewards()
	await verify_weave_offers()
	await verify_weave_card_layout()
	await verify_late_run_dev_preset()
	await verify_run_inventory()
	await verify_collapsible_weave_list()
	await verify_crit_weaves()
	await verify_advanced_crit_weaves()
	await verify_health_resistance_weaves()
	await verify_base_attack_weaves()
	await verify_attack_reach_weaves()
	await verify_tipper_and_blade_wave()
	await verify_stacked_combo()
	await verify_attack_speed_weaves()
	await verify_move_speed_weaves()
	await verify_life_weaves()
	await verify_jump_weaves()
	await verify_dash_weaves()
	await verify_skill_stagger_protection()
	await verify_shield_plant()
	await verify_rising_slash()
	await verify_skill_damage_weaves()
	await verify_ap_weaves()
	await verify_resistance_foundation()
	await verify_flow_weaves()
	await verify_bleed_weaves()
	await verify_poison_weaves()
	await verify_weave_combat()
	await verify_combat_hud()
	check(FileAccess.get_sha256(SAVE) == save_hash, "The trial leaves the story save intact.")
	var final_gameplay_hash := FileAccess.get_sha256(GAMEPLAY_CONFIG) if FileAccess.file_exists(GAMEPLAY_CONFIG) else ""
	check(gameplay_hash == final_gameplay_hash, "The HUD verification preserves the player's saved options.")
	await capture_paint_reference()
	room.queue_free()
	await frames(3)
	print("ROGUELITE PLAYTEST: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func verify_run_timer() -> void:
	var timer: Control = room.spindle_timer
	var clock := timer.get_node("Clock") as Label
	var panel := room.get_node("HUD/RunPanel") as Control
	check(timer.get_global_rect().end.y < panel.get_global_rect().position.y
		and is_equal_approx(timer.get_global_rect().end.x, panel.get_global_rect().end.x),
		"The run timer sits above the playtest controls at the right edge.")
	var original_time: float = room.pressure_time
	var badges := ["Threadling", "Loomkin", "Snagback", "Tensioner", "Demo Boss"]
	for tier in badges.size():
		room.pressure_time = tier * 600.0
		room._refresh_hud()
		check(clock.text == "%02d:00" % (tier * 10) and timer.get("difficulty_index") == tier
			and timer.tooltip_text.begins_with(badges[tier]),
			"The timer shows %s at the %d-minute difficulty threshold." % [badges[tier], tier * 10])
	room.pressure_time = 768.0
	room._refresh_hud()
	check(clock.text == "12:48" and is_equal_approx(float(timer.get("fill_ratio")), 768.0 / 3000.0)
		and not room.stats.text.contains("12:48"), "The meter fills with time and the spindle shows the only clock.")
	room.pressure_time = 3000.0
	room._refresh_hud()
	check(clock.text == "50:00" and timer.get("fill_ratio") == 1.0, "The meter is full at 50:00.")
	room.pressure_time = 6032.0
	room._refresh_hud()
	check(clock.text == "100:32" and timer.get("fill_ratio") == 1.0 and timer.get("difficulty_index") == 4,
		"The clock keeps counting after the last difficulty badge and full meter.")
	room.placed_enemies = true
	room._refresh_hud()
	check(clock.text == "100:32" and timer.get("fill_ratio") == 0.0 and timer.get("difficulty_index") == 0,
		"Placed mode still shows elapsed time at fixed difficulty.")
	room.placed_enemies = false
	room.pressure_time = original_time
	room._refresh_hud()


func verify_spawn_controls() -> void:
	var default_interval: float = room.spawn_interval()
	key(KEY_EQUAL)
	key(KEY_KP_ADD)
	key(KEY_EQUAL)
	key(KEY_EQUAL)
	await frames(2)
	var fast_interval: float = room.spawn_interval()
	check(room.SPAWN_SPEEDS[room.spawn_speed_index] == 3.0 and absf(fast_interval * 3.0 - default_interval) < 0.005,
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
	var stopped_display: String = room.spindle_timer.clock.text
	await frames(100)
	check(room.spawns_paused and is_equal_approx(room.pressure_time, stopped_clock) and
		is_equal_approx(room.next_wave, stopped_timer) and room.total_spawned == stopped_count,
		"P freezes the spawn clock and pending arrival.")
	check(room.spindle_timer.clock.text == stopped_display, "P freezes the displayed run time.")
	key(KEY_P)
	for _tick in range(300):
		if room.total_spawned > stopped_count:
			break
		await physics_frame
	check(not room.spawns_paused and room.total_spawned > stopped_count, "P resumes arrivals at the selected rate.")

	paused = true
	stopped_clock = room.pressure_time
	stopped_count = room.total_spawned
	stopped_display = room.spindle_timer.clock.text
	await frames(85)
	check(is_equal_approx(room.pressure_time, stopped_clock) and room.total_spawned == stopped_count,
		"Pausing the game also freezes arrivals.")
	check(room.spindle_timer.clock.text == stopped_display, "Pausing the game freezes the displayed run time.")
	paused = false


func verify_spawn_fallback() -> void:
	var preferred_role: int = room.EnemyRole.LOOMKIN
	var originals: Dictionary = {}
	for marker: Marker2D in room.spawn_lanes[preferred_role].get_children():
		originals[marker] = marker.position
		marker.global_position = player.global_position
	var fallback: Marker2D = room._pick_spawn_marker(preferred_role)
	for marker: Marker2D in originals:
		marker.position = originals[marker]
	check(fallback != null and fallback.get_parent().get_index() != preferred_role,
		"An unavailable preferred lane falls back to another enemy role.")


func verify_spawn_weights() -> void:
	room.spawn_bag.clear()
	room._refill_spawn_bag()
	var bag: Array[int] = room.spawn_bag
	check(bag.size() == 12 and bag.count(room.EnemyRole.THREADLING) == 6 and
		bag.count(room.EnemyRole.LOOMKIN) == 3 and bag.count(room.EnemyRole.SNAGBACK) == 2 and
		bag.count(room.EnemyRole.TENSIONER) == 1,
		"A spawn bag uses the four enemy roles in a 6:3:2:1 ratio.")


func verify_enemy(role: int) -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	var restore_health: int = health.max_health
	health.configure(10000)
	var spawn_position := Vector2(550, 724 if role == room.EnemyRole.THREADLING else 790)
	var enemy: CharacterBody2D = room._spawn_enemy(role, spawn_position, roaming)
	if role == room.EnemyRole.LOOMKIN:
		var audio := root.get_node("AudioManager")
		var sound: Resource = audio.call("_get_sound", &"enemy_sword_attack")
		var pitches := {}
		var quieter := true
		for _play in 8:
			var voice: AudioStreamPlayer = enemy.call("play_attack_sound", &"enemy_sword_attack")
			quieter = quieter and voice != null and is_equal_approx(voice.volume_db, float(sound.get("volume_db")) - 5.0)
			if voice:
				pitches[voice.pitch_scale] = true
				voice.stop()
		check(quieter and pitches.size() > 1, "Blue Shore attack playback is quieter and varies its pitch across strikes.")
	var initial_health: int = health.current_health
	await frames(240)
	check(health.current_health < initial_health, "Enemy role %d can damage the player." % role)
	check(hit(enemy.get_node("Hurtbox"), 1000, player), "Enemy role %d receives player damage." % role)
	await frames(2)
	check(room.defeated_count == 1 and room._live_enemies(roaming).is_empty(), "Enemy role %d leaves the live roster when defeated." % role)
	if is_instance_valid(enemy):
		await create_timer(enemy.stats.death_cleanup_delay + 0.25).timeout
	check(not is_instance_valid(enemy), "Enemy role %d cleans up after its death animation." % role)
	health.configure(restore_health)
	hit(player.get_node("Hurtbox"), 1000, null)
	await frames(30)
	check(room.stage == room.Stage.ENTRY and health.current_health == health.max_health,
		"Defeat returns to a fresh attempt for role %d." % role)


func verify_pier_jump() -> void:
	room.stage = room.Stage.SHORE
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
	var enemy: Node = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(843, 811), roaming)
	var enemy_health := enemy.get_node("HealthComponent")
	action(&"aim_right", true)
	action(&"Attack", true)
	await frames(15)
	action(&"Attack", false)
	action(&"aim_right", false)
	await frames(30)
	check(enemy_health.current_health < enemy_health.max_health, "The equipped player's normal attack damages a demo Loomkin.")


func verify_attack_tempo() -> void:
	var ground_speed: float = player.get("ground_combo_playback_speed")
	var air_speed: float = player.get("air_attack_playback_speed")
	var ground_base := await measure_attack(false, 2.0)
	var ground_quick := await measure_attack(false, ground_speed)
	var air_base := await measure_attack(true, 1.0)
	var air_quick := await measure_attack(true, air_speed)
	print("ATTACK TIMING (60 Hz, frames to hit/recovery): ground %s -> %s, air %s -> %s" %
		[ground_base, ground_quick, air_base, air_quick])
	check(ground_quick.x > 0 and ground_quick.x < ground_base.x and ground_quick.y < ground_base.y,
		"The quicker ground attack lands and recovers earlier than the original tempo.")
	check(air_quick.x > 0 and air_quick.x < air_base.x and air_quick.y < air_base.y,
		"The quicker air attack lands and recovers earlier than the original tempo.")


func measure_attack(airborne: bool, speed: float, quick_ranks := 0, swift_ranks := 0) -> Vector2i:
	room.restart()
	for _rank in quick_ranks:
		player.call("add_run_weave", Weaves.QUICK_STITCH)
	for _rank in swift_ranks:
		player.call("add_run_weave", Weaves.SWIFT_FORM)
	await move_to(Vector2(700, 730))
	await frames(25)
	if airborne:
		player.set("air_attack_playback_speed", speed)
		action(&"Jump", true)
		await frames(5)
		action(&"Jump", false)
	else:
		player.set("ground_combo_playback_speed", speed)
	var hitbox: Area2D = player.get("attack_hitbox")
	var result := Vector2i(-1, -1)
	var began := false
	action(&"aim_right", true)
	action(&"Attack", true)
	for tick in range(1, 125):
		await physics_frame
		var attacking: bool = player.get("is_attacking")
		began = began or attacking
		if result.x < 0 and hitbox.get("active"):
			result.x = tick
		if began and not attacking:
			result.y = tick
			break
	action(&"Attack", false)
	action(&"aim_right", false)
	return result


func verify_weave_offers() -> void:
	room.placed_enemies = false
	room.spawns_paused = false
	room.restart()
	var fixture_rng := RandomNumberGenerator.new()
	fixture_rng.seed = 59
	var unique_offers := true
	var seen := {}
	for _roll in 1200:
		var offer := Weaves.roll_offer(fixture_rng)
		for id in offer:
			seen[id] = true
	check(seen.size() == Weaves.WEAVES.size() - Weaves.BLEED_FOLLOWUPS.size() - Weaves.POISON_FOLLOWUPS.size()
		and seen.has_all([Weaves.DRAW_BLOOD, Weaves.VENOM_THREAD]) and not seen.has(Weaves.BLOOD_DEBT) and not seen.has(Weaves.VIOLET_WAKE),
		"The starting offer pool can roll both status sources and withholds their dependent Weaves.")
	var bleed_offer := Weaves.roll_offer(fixture_rng, {Weaves.DRAW_BLOOD: 1}, [Weaves.BLOOD_DEBT, Weaves.VIOLET_WAKE])
	var poison_offer := Weaves.roll_offer(fixture_rng, {Weaves.VENOM_THREAD: 1}, [Weaves.BLOOD_DEBT, Weaves.VIOLET_WAKE])
	check(Weaves.BLOOD_DEBT in bleed_offer and Weaves.VIOLET_WAKE not in bleed_offer
		and Weaves.VIOLET_WAKE in poison_offer and Weaves.BLOOD_DEBT not in poison_offer,
		"Each follow-up path opens only when its own status source is owned.")
	seen.clear()
	for _roll in 1200:
		var offer := Weaves.roll_offer(fixture_rng, {Weaves.DRAW_BLOOD: 1, Weaves.VENOM_THREAD: 1})
		unique_offers = unique_offers and offer.size() == 3 and offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2]
		for id in offer:
			seen[id] = true
	check(unique_offers and seen.size() == Weaves.WEAVES.size(), "The cascades offer three distinct Weaves and reach the full pool.")

	key(KEY_Y)
	await frames(2)
	var offered: Array[StringName] = room.weave_offer.offered.duplicate()
	check(paused and room.weave_offer.visible and offered.size() == 3, "Y opens a three-choice Weave offer and pauses the level.")
	var frozen_time: float = room.pressure_time
	var frozen_spawns: int = room.total_spawned
	await frames(60)
	check(is_equal_approx(room.pressure_time, frozen_time) and room.total_spawned == frozen_spawns,
		"The spawn clock and arrivals stay frozen during a Weave offer.")
	if offered.is_empty():
		room.restart()
		return
	click_button(room.weave_offer.choices.get_child(0) as Button)
	key(KEY_SPACE)
	key(KEY_SPACE, false)
	await frames(2)
	check(paused and room.weave_offer.visible and player.get("weave_ranks").is_empty(),
		"Attack clicks and the jump key leave all three Weaves open.")
	key(KEY_1)
	await frames(2)
	var ranks: Dictionary = player.get("weave_ranks")
	check(not paused and not room.weave_offer.visible and ranks.size() == 1 and ranks.get(offered[0]) == 1,
		"One number key grants exactly one Weave rank and resumes the run.")

	room.spawns_paused = true
	room.restart()
	var normal_max: int = health.max_health
	health.current_health = roundi(float(normal_max) * 0.5)
	await pick_test_weave(Weaves.VITAL_THREAD)
	await pick_test_weave(Weaves.VITAL_THREAD, true)
	var stacked_max := roundi(normal_max * 1.2)
	check(ranks.get(Weaves.VITAL_THREAD) == 2 and health.max_health == stacked_max and
		health.current_health == roundi(stacked_max * 0.5), "Two Vital Thread ranks add 20% max health and preserve the current health percentage.")
	check(room.weave_list_toggle.text == "Show Weaves (1)" and not room.owned_weaves.visible,
		"The collapsed HUD shows one distinct Weave after two ranks of Vital Thread.")

	for role in [room.EnemyRole.THREADLING, room.EnemyRole.LOOMKIN, room.EnemyRole.TENSIONER]:
		var enemy: Node2D = room._spawn_enemy(role, Vector2(810 + role * 180, 780), roaming)
		hit(enemy.get_node("Hurtbox"), 1000, player)
	await frames(2)
	check(paused and room.weave_offer.visible and room.defeated_count == 3 and room.run_experience == 10,
		"One defeat of each original enemy type earns a Weave offer with 10 EXP.")
	var xp: Control = room.combat_hud.experience_arc
	check(xp.visible and is_equal_approx(xp.get("progress"), 1.0), "The crescent fills during the earned Weave offer.")
	click_button(room.weave_offer.choices.get_child(1) as Button)
	await frames(2)
	check(paused and room.weave_offer.visible and room.run_experience == 10 and room.earned_weaves == 0,
		"A stray click on an earned card leaves the choice and EXP intact.")
	key(KEY_2)
	await frames(2)
	check(room.run_experience == 2 and room.experience_to_next_weave() == 10 and is_equal_approx(xp.get("progress"), 0.2)
		and room.weave_status.text.contains("EXP 2/10"),
		"Claiming the first Weave spends 8 EXP, carries the excess, and sets the next goal to 10.")
	room.pressure_time = 1800.0
	for index in 2:
		var enemy := spawn_test_elite(room.EnemyRole.TENSIONER, 4, Vector2(820 + index * 260, 780))
		hit(enemy.get_node("Hurtbox"), 10000, player)
	await frames(2)
	check(paused and room.weave_offer.visible and room.run_experience == 26,
		"Two late red Tensioners add 24 EXP and open the first of two earned offers.")
	key(KEY_1)
	await frames(2)
	check(paused and room.weave_offer.visible and room.run_experience == 16 and room.experience_to_next_weave() == 12,
		"Spending 10 EXP leaves enough overflow for the third Weave at its higher cost.")
	key(KEY_2)
	await frames(2)
	check(not paused and room.run_experience == 4 and room.experience_to_next_weave() == 14 and
		is_equal_approx(xp.get("progress"), 4.0 / 14.0), "After paying 12 EXP, the HUD shows 4 of the 14 needed.")
	for index in 2:
		var enemy := spawn_test_elite(room.EnemyRole.THREADLING, 0, Vector2(820 + index * 180, 780))
		hit(enemy.get_node("Hurtbox"), 10000, player)
	await frames(2)
	key(KEY_1)
	await frames(2)
	check(not paused and room.run_experience == 0 and room.experience_to_next_weave() == 16,
		"The fourth Weave consumes exactly 14 EXP and raises the next goal to 16.")
	var late_heavy := spawn_test_elite(room.EnemyRole.TENSIONER, 4, Vector2(1080, 780))
	hit(late_heavy.get_node("Hurtbox"), 10000, player)
	await frames(2)
	check(not paused and room.run_experience == 12 and room.weave_status.text.contains("EXP 12/16"),
		"One late red Tensioner fills only part of the next Weave from empty.")
	room.restart()
	check(not paused and ranks.is_empty() and health.max_health == normal_max and room.run_experience == 0 and
		room.earned_weaves == 0 and room.experience_to_next_weave() == 8,
		"Retry clears ranks and EXP and restores the first 8 EXP cost.")
	check(is_zero_approx(xp.get("progress")), "Retry resets EXP.")


func verify_weave_card_layout() -> void:
	var initial: Array[StringName] = [Weaves.DRAW_BLOOD, Weaves.VENOM_THREAD, Weaves.POTENT_STITCH]
	room.weave_offer.present(initial, player.get("weave_ranks"))
	await frames(3)
	var cards: Array[Node] = room.weave_offer.choices.get_children()
	check(cards[0].accessibility_name.contains("10% chance to apply Bleed") and not cards[0].accessibility_name.contains("max HP")
		and cards[1].accessibility_name.contains("20% chance to apply Poison") and not cards[1].accessibility_name.contains("at base")
		and cards[2].accessibility_name.contains("+1 Poison damage per stack per tick"),
		"The offer gives concise application odds and names the status Potent Stitch boosts.")
	await capture("blue-shore-status-weave-cards")
	room.weave_offer.dismiss()

	var all_ids: Array[StringName] = []
	all_ids.assign(Weaves.WEAVES.keys())
	var overflow: Array[StringName] = []
	for start in range(0, all_ids.size(), 3):
		var offer := all_ids.slice(start, start + 3)
		for stacked in [false, true]:
			var ranks: Dictionary[StringName, int] = {}
			if stacked:
				for id in offer:
					var max_rank: int = Weaves.WEAVES[id].get("max_rank", 0)
					ranks[id] = max_rank - 1 if max_rank > 0 else 99
			room.weave_offer.present(offer, ranks)
			await frames(3)
			for index in offer.size():
				var card := room.weave_offer.choices.get_child(index) as Button
				var content := card.get_child(0).get_child(0) as VBoxContainer
				var last := content.get_child(content.get_child_count() - 1) as Control
				if last.get_global_rect().end.y > card.get_global_rect().end.y - 19.0:
					overflow.append(offer[index])
			room.weave_offer.dismiss()
	check(overflow.is_empty(), "First picks and stacked Weave descriptions all fit their cards (%s)." % [overflow])


func verify_late_run_dev_preset() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	var previous_speed: int = room.spawn_speed_index
	room.restart()
	room.placed_enemies = true
	room.spawn_speed_index = 4
	player.call("add_run_weave", Weaves.OPEN_SKY)
	var opener := room.get_node("HUD/RunPanel/Margin/Rows/DevWeavesButton") as Button
	click_button(opener)
	await frames(2)
	var preset := room.get_node("HUD/DevWeaves").find_child("StartLateRunTest", true, false) as Button
	click_button(preset)
	await frames(2)
	var ranks: Dictionary = player.get("weave_ranks")
	check(not paused and not room.placed_enemies and not room.spawns_paused
		and room.SPAWN_SPEEDS[room.spawn_speed_index] == 1.0 and room.spindle_timer.clock.text == "50:00",
		"The Dev Weaves button starts a fresh 50-minute run at the normal spawn speed.")
	check(ranks.get(Weaves.VIOLET_WAKE) == 1 and ranks.get(Weaves.DRAW_BLOOD) == 5 and ranks.get(Weaves.TIGHT_WEAVE) == 5
		and not ranks.has(Weaves.OPEN_SKY) and room.earned_weaves == 62 and room.experience_to_next_weave() == 132,
		"The preset replaces the current build with 62 ranks and the matching EXP cost.")
	await frames(55)
	check(room.total_spawned > 0 and room.live_cap() == 14, "The live spawner runs at late-game pressure after applying the preset.")
	key(KEY_R)
	await frames(3)
	key(KEY_R, false)
	check(ranks.is_empty() and room.spindle_timer.clock.text == "00:00" and room.experience_to_next_weave() == 8,
		"Retry clears the preset and restores the normal opening EXP cost.")
	room.spawns_paused = previous_spawn_pause
	room.spawn_speed_index = previous_speed


func verify_run_inventory() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = false
	room.restart()
	for id: StringName in Weaves.WEAVES:
		player.call("add_run_weave", id)
		player.call("add_run_weave", id)
	health.current_health = health.max_health / 2
	action(&"open_inventory", true)
	await frames(3)
	action(&"open_inventory", false)
	var menu := get_first_node_in_group("game_menu")
	var page := menu.get_node_or_null("MenuRoot/Pages/RunInventory") as Control if menu else null
	check(paused and page != null and page.visible, "The existing Inventory action opens the Blue Shore run sheet and pauses.")
	if not page:
		if menu:
			menu.call("_close")
		room.spawns_paused = previous_spawn_pause
		return
	var frozen_time: float = room.pressure_time
	var portrait := page.get_node("%Portrait")
	var idle_before: float = portrait.animation_player.current_animation_position if portrait.animation_player else -1.0
	await frames(15)
	check(is_equal_approx(room.pressure_time, frozen_time), "The pressure clock stays frozen while the run sheet is open.")
	check(portrait.texture != null and idle_before >= 0.0
		and not is_equal_approx(portrait.animation_player.current_animation_position, idle_before),
		"The equipped character idles independently while the run is paused.")
	var gear := page.get_node("%Gear")
	var weapon := gear.get_node("Weapon") as Button
	weapon.mouse_entered.emit()
	check(gear.get_child_count() == 5 and page.get_node("%GearDetail").text.contains("close-range"),
		"The equipped view lists five slots and hovering an item shows its details.")
	var max_health: int = health.max_health
	var health_row := page.get_node("%StatRows").get_child(0)
	check(health_row.get_child(1).text == "%d / %d" % [health.current_health, max_health]
		and health_row.get_child(2).text == "+20%", "The stat sheet shows live HP and the stacked Vital Thread bonus.")
	var speed_row := page.get_node("%StatRows").get_child(4)
	check(speed_row.get_child(2).text == "+16%", "The attack-speed row reports the current Quick Stitch bonus.")
	var movement: Dictionary = player.call("get_run_inventory_snapshot")
	check(read_stat_row(page.get_node("%StatRows"), "Run speed") == "%d px/s" % roundi(movement.move_speed)
		and read_stat_row(page.get_node("%StatRows"), "Swim speed") == "%d px/s" % roundi(movement.swim_speed),
		"The stat sheet shows both Weave-adjusted movement speeds.")
	var stat_rows := page.get_node("%StatRows")
	check(read_stat_row(stat_rows, "Base attack reach") == "116%",
		"Inventory reports the stacked Long Edge reach.")
	check(read_stat_row(stat_rows, "Regrowth") == "1.5% max HP/s" and read_stat_row(stat_rows, "Second Breath") == "Ready"
		and read_stat_row(stat_rows, "The Last Thread") == "Ready", "Inventory shows the stacked Regrowth rate and both emergency Weaves.")
	check(read_stat_row(stat_rows, "Poison chance") == "40%" and read_stat_row(stat_rows, "Poison damage") == "3 per stack per tick"
		and read_stat_row(stat_rows, "Poison spread chance") == "30%", "Inventory shows the stacked Poison chance, damage, and spread chance.")
	var chance_row := page.get_node("%StatRows").get_child(6)
	var crit_damage_row := page.get_node("%StatRows").get_child(8)
	check(chance_row.get_child(1).text == "40%" and chance_row.get_child(2).text == "+35%"
		and crit_damage_row.get_child(1).text == "1.70×" and crit_damage_row.get_child(2).text == "+0.20×",
		"The sheet shows both live totals and rank bonuses for crit chance and damage.")
	var tiles := page.get_node("%WeaveTiles")
	var vital := tiles.get_node_or_null(String(Weaves.VITAL_THREAD)) as Button
	var momentum := tiles.get_node_or_null(String(Weaves.WOVEN_MOMENTUM)) as Button
	check(tiles.get_child_count() == Weaves.WEAVES.size() and vital and momentum, "The sheet groups duplicate picks into one tile for each owned Weave.")
	if vital and momentum:
		vital.mouse_entered.emit()
		check(page.get_node("%WeaveDetailTitle").text.contains("Common  ×2")
			and page.get_node("%WeaveDetail").text == "+20% maximum health", "Hovering a Weave shows its rarity, count, and cumulative bonus.")
		momentum.grab_focus()
		check(page.get_node("%WeaveDetailTitle").text.contains("Epic  ×2")
			and page.get_node("%WeaveDetail").text.contains("+90%") and page.get_node("%WeaveDetail").text.contains("3s cooldown"),
			"Controller focus shows the stacked conditional effect and its activation rules.")
		check(vital.get_theme_stylebox("normal").border_color != momentum.get_theme_stylebox("normal").border_color,
			"Different rarities use different tile accents.")
	var tempo_tile := tiles.get_node(String(Weaves.GATHERING_TEMPO)) as Button
	tempo_tile.mouse_entered.emit()
	check(page.get_node("%WeaveDetail").text.contains("+25%") and page.get_node("%WeaveDetail").text.contains("4.5s"),
		"Gathering Tempo's tooltip reports both stacked modifiers.")
	await capture("blue-roguelite-run-inventory")
	weapon.grab_focus()
	for step in 2:
		var right := InputEventJoypadButton.new()
		right.button_index = JOY_BUTTON_DPAD_RIGHT
		right.pressed = true
		Input.parse_input_event(right)
		await frames(2)
		var release := right.duplicate() as InputEventJoypadButton
		release.pressed = false
		Input.parse_input_event(release)
	var focus := root.gui_get_focus_owner()
	check(focus != null and focus.get_parent() == tiles, "The D-pad can move from equipped items across to the Weave tiles.")
	key(KEY_M)
	await frames(2)
	key(KEY_M, false)
	check(not page.visible and paused, "Switching to Map keeps the menu paused and hides the run sheet.")
	key(KEY_I)
	await frames(2)
	key(KEY_I, false)
	check(page.visible and tiles.get_child_count() == Weaves.WEAVES.size(), "Returning to Inventory shows the current run's Weaves.")
	key(KEY_ESCAPE)
	await frames(3)
	key(KEY_ESCAPE, false)
	check(not paused and not is_instance_valid(menu), "Closing Inventory resumes the run.")
	room.restart()
	# Use the Map opener first to exercise the tab transition from a fresh menu instance.
	action(&"open_map", true)
	await frames(3)
	action(&"open_map", false)
	key(KEY_I)
	await frames(2)
	key(KEY_I, false)
	menu = get_first_node_in_group("game_menu")
	page = menu.get_node_or_null("MenuRoot/Pages/RunInventory") as Control if menu else null
	check(page != null and page.visible and page.get_node("%EmptyWeaves").visible
		and page.get_node("%WeaveTiles").get_child_count() == 0 and health.max_health < max_health,
		"After a retry the tab shows the empty Weave state and baseline maximum health.")
	key(KEY_ESCAPE)
	await frames(3)
	key(KEY_ESCAPE, false)
	# Later combat checks need their original, controlled spawn setting.
	room.spawns_paused = previous_spawn_pause
	room.restart()


func verify_experience_rewards() -> void:
	room.restart()
	room.pressure_time = 599.0
	var early := spawn_test_elite(room.EnemyRole.THREADLING, 0, Vector2(1000, 780))
	room.pressure_time = 600.0
	hit(early.get_node("Hurtbox"), 10000, player)
	check(room.run_experience == 2, "An enemy's EXP payout uses its spawn time.")
	room._retire_actor(early)
	for step in range(1, 4):
		room.pressure_time = 600.0 * step
		var enemy := spawn_test_elite(room.EnemyRole.THREADLING, 0, Vector2(1000, 780))
		var previous: int = room.run_experience
		hit(enemy.get_node("Hurtbox"), 10000, player)
		check(room.run_experience - previous == 2 + step, "The clock adds %d EXP after %d minutes." % [step, step * 10])
		room._retire_actor(enemy)
	room.pressure_time = 3600.0
	var expected_base := [2, 3, 4, 5]
	for role in room.ENEMY_SCENES.size():
		for tier in 5:
			var enemy := spawn_test_elite(role, tier, Vector2(1000, 780))
			var previous: int = room.run_experience
			var defeated := hit(enemy.get_node("Hurtbox"), 10000, player)
			check(defeated and room.run_experience - previous == expected_base[role] + tier + 3,
				"Enemy role %d at tier %d keeps its base EXP, tier bonus, and capped clock bonus." % [role, tier])
			room._retire_actor(enemy)
	room.restart()


func pick_test_weave(id: StringName, capture_offer := false) -> void:
	var offer: Array[StringName] = [id]
	if capture_offer:
		offer.append_array([Weaves.WEIGHTLESS_EDGE, Weaves.WOVEN_MOMENTUM])
	else:
		for other: StringName in Weaves.WEAVES:
			if other != id and offer.size() < 3:
				offer.append(other)
	room.weave_offer.present(offer, player.get("weave_ranks"))
	await frames(2)
	if capture_offer:
		var first_card := room.weave_offer.choices.get_child(0) as Button
		check(first_card.accessibility_name.contains("Rank 1 → 2") and first_card.accessibility_name.contains("+10% → +20%"),
			"A repeat offer previews both the current and upgraded rank and health value.")
		await capture("blue-roguelite-weave-offer")
	key(KEY_1)
	await frames(2)


func verify_crit_weaves() -> void:
	room.restart()
	var baseline: Dictionary = player.call("get_run_inventory_snapshot")
	check(is_equal_approx(baseline.crit_chance, 0.05) and is_equal_approx(baseline.crit_damage, 1.5),
		"A fresh attempt has 5% crit chance and 1.50× crit damage.")
	var settings := root.get_node("GameplaySettings")
	var damage_numbers_before: bool = settings.damage_numbers
	settings.damage_numbers = true
	var target := Node2D.new()
	target.add_to_group("enemies")
	room.add_child(target)
	var target_health: Node = load("res://Src/Components/health_component.gd").new()
	target.add_child(target_health)
	target_health.configure(1000)
	var damage := DamageData.new()
	damage.source = player
	damage.amount = 100
	seed_normal_hit()
	check(target_health.apply_damage(damage) and target_health.current_health == 900,
		"An ordinary accepted hit deals its unmodified amount.")
	var ordinary_number := room.get_child(-1) as Label
	check(ordinary_number and ordinary_number.text == "100" and ordinary_number.get_theme_color("font_color").is_equal_approx(Color("f7f5ef")),
		"An ordinary Blue Shore hit displays a white number.")
	player.call("add_run_weave", Weaves.CERTAIN_CUT)
	for _miss in 2:
		target_health.configure(1000)
		seed_normal_hit()
		target_health.apply_damage(damage)
	check(is_equal_approx(float(player.call("_crit_chance")), 0.392), "Two non-crits each close 20% of the remaining crit chance gap.")
	for _rank in 24:
		player.call("add_run_weave", Weaves.KEEN_STITCH)
	for _rank in 2:
		player.call("add_run_weave", Weaves.SEVERING_EDGE)
		player.call("add_run_weave", Weaves.GATHERING_TEMPO)
	check(is_equal_approx(player.call("_crit_chance"), 1.0), "Crit chance caps at 100% even with extra ranks.")
	check(not target_health.apply_damage(damage) and is_zero_approx(player.get("gathering_tempo_left")),
		"An invulnerable enemy cannot trigger Gathering Tempo.")
	target_health.configure(1000)
	check(target_health.apply_damage(damage) and target_health.current_health == 830
		and damage.amount == 100 and not damage.is_critical and is_zero_approx(float(player.get("_certain_cut_bonus"))),
		"A guaranteed crit applies the 1.70× multiplier and resets Certain Cut without mutating the attack payload.")
	var crit_number := room.get_child(-1) as Label
	check(crit_number and crit_number.text == "170" and crit_number.get_theme_color("font_color").is_equal_approx(Color("ffd152")),
		"A Blue Shore critical hit displays the actual amount in gold.")
	check(is_equal_approx(player.get("gathering_tempo_left"), 4.5)
		and is_equal_approx(player.call("_attack_speed_weave_bonus"), 0.25), "Gathering Tempo II grants 25% speed for 4.5 seconds.")
	player.set("gathering_tempo_left", 0.5)
	target_health.configure(1000)
	target_health.apply_damage(damage)
	check(is_equal_approx(player.get("gathering_tempo_left"), 4.5), "A second crit refreshes the timer at the same buff strength.")
	target.remove_from_group("enemies")
	target_health.configure(1000)
	player.set("gathering_tempo_left", 0.0)
	check(target_health.apply_damage(damage) and target_health.current_health == 900
		and is_zero_approx(player.get("gathering_tempo_left")), "Hits on non-enemy targets use regular damage and cannot start Tempo.")
	settings.damage_numbers = damage_numbers_before
	target.queue_free()
	room.restart()


func verify_advanced_crit_weaves() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	var settings := root.get_node("GameplaySettings")
	var damage_numbers_before: bool = settings.damage_numbers
	settings.damage_numbers = true
	await open_crit_test_offer()
	check(paused and room.weave_offer.offered == Weaves.CRIT_TEST_WEAVES,
		"Shift+Y opens Perfect Severance, Unraveling, and Keen Stitch in order.")
	await capture("blue-roguelite-crit-offer")
	await take_crit_test_weave(Weaves.PERFECT_SEVERANCE)
	for _rank in 14:
		player.call("add_run_weave", Weaves.KEEN_STITCH)
	var center := player.global_position + Vector2(185, -110)
	var target := make_crit_target(center)
	var nearby := make_crit_target(center + Vector2(250, 0))
	var distant := make_crit_target(center + Vector2(257, 65))
	var target_health := target.get_node("HealthComponent")
	var nearby_health := nearby.get_node("HealthComponent")
	var distant_health := distant.get_node("HealthComponent")
	var hit_data := DamageData.new()
	hit_data.source = player
	hit_data.amount = 100
	hit_data.hit_position = center
	var probe := RandomNumberGenerator.new()
	probe.seed = 1
	check(target_health.apply_damage(hit_data) and target_health.current_health == 850,
		"With Perfect Severance at 100% chance, an ordinary crit uses the ordinary multiplier.")
	check_latest_damage_number("150", Color("ffd152"), "An ordinary crit stays gold with Perfect Severance equipped.")
	for _rank in 24:
		player.call("add_run_weave", Weaves.KEEN_STITCH)
	check(is_equal_approx(float(player.call("_crit_chance")), 2.0), "Overcrit chance caps at 200% total chance.")
	target_health.configure(1000)
	check(target_health.apply_damage(hit_data) and target_health.current_health == 750,
		"Perfect Severance adds one original hit's damage to a normal crit at guaranteed overcrit chance.")
	check_latest_damage_number("250", Color("ff963e"), "Perfect Severance displays the overcrit in orange.")
	for rank in range(1, 4):
		await open_crit_test_offer()
		var index: int = room.weave_offer.offered.find(Weaves.UNRAVELING)
		check(index >= 0 and Weaves.PERFECT_SEVERANCE not in room.weave_offer.offered,
			"Shift+Y still offers Unraveling at rank %d and omits maxed Perfect Severance." % rank)
		if index >= 0:
			var card := room.weave_offer.choices.get_child(index) as Button
			check(card.accessibility_name.contains("%d px" % Weaves.unraveling_radius(rank))
				and card.accessibility_name.contains("%d%% of pre-crit damage" % roundi(100.0 * Weaves.unraveling_damage_multiplier(rank))),
				"Unraveling previews both blast parameters for rank %d." % rank)
		await take_crit_test_weave(Weaves.UNRAVELING)
	var ranks: Dictionary = player.get("weave_ranks")
	check(ranks.get(Weaves.PERFECT_SEVERANCE) == 1 and ranks.get(Weaves.UNRAVELING) == 3
		and room.earned_weaves == 0 and room.run_experience == 0, "The shortcut stacks both Weaves without spending EXP.")
	await open_crit_test_offer()
	check(room.weave_offer.offered.size() == 3 and Weaves.KEEN_STITCH in room.weave_offer.offered
		and Weaves.PERFECT_SEVERANCE not in room.weave_offer.offered and Weaves.UNRAVELING not in room.weave_offer.offered,
		"When the proc Weaves max out, the shortcut fills the remaining slots from ordinary rolls.")
	await take_crit_test_weave(Weaves.KEEN_STITCH)
	var rolls_skip_maxed := true
	for _roll in 80:
		var offer := Weaves.roll_offer(probe, ranks)
		rolls_skip_maxed = rolls_skip_maxed and offer.size() == 3 and Weaves.PERFECT_SEVERANCE not in offer and Weaves.UNRAVELING not in offer
	check(rolls_skip_maxed, "Ordinary offers also skip both maxed Weaves.")
	target_health.configure(1000)
	check(target_health.apply_damage(hit_data) and target_health.current_health == 625,
		"An overcrit adds one 125-point blast share to the original target.")
	check_latest_damage_number("375", Color("ff963e"), "The original target shows one orange number with its blast share included.")
	await frames(2)
	check(nearby_health.current_health == 875 and distant_health.current_health == 1000,
		"A neighbor inside 256 px receives 125 damage once, with no extra crit or chain burst.")
	check_latest_damage_number("125", Color("f7f5ef"), "Unraveling's secondary hits have white damage numbers.")
	await capture("blue-roguelite-perfect-severance")
	target_health.configure(350)
	nearby_health.configure(1000)
	check(target_health.apply_damage(hit_data) and target_health.is_dead,
		"The original target can die from a combined crit and burst.")
	await frames(2)
	check(nearby_health.current_health == 875, "A lethal crit still sends its blast to nearby enemies.")
	target_health.configure(1000)
	nearby_health.configure(1000)
	target_health.apply_damage(hit_data)
	room.restart()
	await frames(2)
	check(nearby_health.current_health == 1000, "Retry discards a queued burst from the previous run.")
	settings.damage_numbers = damage_numbers_before
	for actor in [target, nearby, distant]:
		actor.queue_free()
	room.spawns_paused = previous_spawn_pause


func open_crit_test_offer() -> void:
	key(KEY_Y, true, true)
	await frames(2)
	key(KEY_Y, false, true)


func take_crit_test_weave(id: StringName) -> void:
	var index: int = room.weave_offer.offered.find(id)
	if index < 0:
		room.weave_offer.dismiss()
		return
	key(KEY_1 + index)
	await frames(2)
	key(KEY_1 + index, false)


func make_crit_target(point: Vector2) -> Node2D:
	var target := Node2D.new()
	target.position = point
	target.add_to_group("enemies")
	var target_health: Node = load("res://Src/Components/health_component.gd").new()
	target_health.name = "HealthComponent"
	target.add_child(target_health)
	var hurtbox: Area2D = load("res://Src/Components/hurtbox_component.gd").new()
	hurtbox.name = "Hurtbox"
	hurtbox.health_component_path = ^"../HealthComponent"
	hurtbox.hurtbox_owner_path = ^".."
	target.add_child(hurtbox)
	room.add_child(target)
	target_health.configure(1000)
	return target


func check_latest_damage_number(value: String, color: Color, message: String) -> void:
	var number := latest_damage_number()
	check(number and number.text == value and number.get_theme_color("font_color").is_equal_approx(color), message)


func latest_damage_number() -> DamageNumber:
	for index in range(room.get_child_count() - 1, -1, -1):
		var number := room.get_child(index) as DamageNumber
		if number:
			return number
	return null


func verify_health_resistance_weaves() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var opener := room.get_node("HUD/RunPanel/Margin/Rows/DevWeavesButton") as Button
	var picker := room.get_node("HUD/DevWeaves") as Control
	click_button(opener)
	await frames(2)
	check(paused and picker.visible, "The Dev Weaves HUD button opens the picker and pauses Blue Shore.")
	if not picker.visible:
		room.spawns_paused = previous_spawn_pause
		return
	var ranks: Dictionary = player.get("weave_ranks")
	for id in [Weaves.TIGHT_WEAVE, Weaves.MENDING_STITCH, Weaves.GUARDED_STEP, Weaves.VITAL_THREAD]:
		var choice := picker.find_child(String(id), true, false) as Button
		var scroll := choice.get_parent().get_parent() as ScrollContainer
		scroll.ensure_control_visible(choice)
		await frames(1)
		for _rank in 2:
			click_button(choice)
			await frames(2)
		check(choice.text.contains("×2") and ranks.get(id) == 2, "The picker applies and displays repeated %s picks." % Weaves.WEAVES[id].name)
	check(paused and picker.visible and room.run_experience == 0 and room.earned_weaves == 0,
		"Repeated picks keep the dev list open and preserve earned EXP.")
	var perfect := picker.find_child(String(Weaves.PERFECT_SEVERANCE), true, false) as Button
	var scroll := perfect.get_parent().get_parent() as ScrollContainer
	scroll.ensure_control_visible(perfect)
	await frames(1)
	for _rank in 2:
		click_button(perfect)
		await frames(2)
	check(perfect.disabled and perfect.text.contains("Max"), "The dev list shows the intrinsic rank limit for Perfect Severance.")
	await capture("blue-roguelite-dev-weaves")
	var resume := picker.find_child("ResumeButton", true, false) as Button
	click_button(resume)
	await frames(2)
	check(not paused and not picker.visible, "Resume run closes the dev list and restores play.")
	check(player.call("get_effective_resistance") == 20 and player.get("player_stats").resistance == 0,
		"Tight Weave grants 20 run Resistance while the base stat stays at zero.")
	var incoming := DamageData.new()
	incoming.amount = 100
	var base_hit: DamageData = player.call("modify_incoming_health_damage", incoming)
	check(base_hit.amount == roundi(100.0 * (1.0 - float(player.call("get_effective_resistance_mitigation"))))
		and base_hit.amount < incoming.amount, "Incoming damage uses the same Resistance mitigation as the stat sheet.")
	action(&"Dash", true)
	await frames(3)
	action(&"Dash", false)
	var guarded: Dictionary = player.call("get_run_inventory_snapshot")
	check(guarded.resistance == 50 and guarded.guarded_step_bonus == 30 and guarded.guarded_step_left > 2.8,
		"A real dash applies Guarded Step II for +30 Resistance for 3 seconds.")
	var guarded_hit: DamageData = player.call("modify_incoming_health_damage", incoming)
	check(guarded_hit.amount < base_hit.amount, "Guarded Step improves mitigation while active.")
	var roll: Node = player.get("current_chest")
	await frames(ceili(roll.get_dash_cooldown_remaining() * Engine.physics_ticks_per_second) + 1)
	var previous_time: float = player.get("guarded_step_left")
	action(&"Dash", true)
	await frames(3)
	action(&"Dash", false)
	check(float(player.get("guarded_step_left")) > previous_time and player.call("get_effective_resistance") == 50,
		"A second dash refreshes Guarded Step without stacking another copy.")
	action(&"open_inventory", true)
	await frames(3)
	action(&"open_inventory", false)
	var menu := get_first_node_in_group("game_menu")
	var sheet := menu.get_node_or_null("MenuRoot/Pages/RunInventory") if menu else null
	if sheet:
		var rows := sheet.get_node("%StatRows")
		check(read_stat_row(rows, "Resistance").begins_with("50  ·") and read_stat_row(rows, "Guarded Step").begins_with("+30 Res.")
			and read_stat_row(rows, "Mending Stitch") == "3 HP  ·  0/4 attacks", "Inventory shows effective Resistance, active Guarded Step, and stacked healing.")
		await capture("blue-roguelite-health-resistance-stats")
		key(KEY_ESCAPE)
		await frames(3)
		key(KEY_ESCAPE, false)
	else:
		check(false, "The health and Resistance build opens the run stat sheet.")
	player.set("guarded_step_left", 0.025)
	await frames(4)
	check(player.call("get_effective_resistance") == 20, "Guarded Step expires back to Tight Weave's permanent run bonus.")
	for _rank in 10:
		player.call("add_run_weave", Weaves.TIGHT_WEAVE)
	check(player.call("get_effective_resistance") == 120 and is_equal_approx(player.call("get_effective_resistance_mitigation"), 0.70 * 120.0 / 219.0),
		"Large stacks keep adding Resistance with the revised diminishing-returns curve.")
	await verify_mending_attacks()
	room.spawns_paused = previous_spawn_pause
	room.restart()
	check(player.call("get_effective_resistance") == 0 and is_zero_approx(player.get("guarded_step_left"))
		and is_zero_approx(player.get("mending_cooldown_left")) and int(player.get("mending_attacks")) == 0,
		"Retry resets run Resistance, the dash buff, and Mending Stitch progress.")


func verify_mending_attacks() -> void:
	await move_to(Vector2(700, 730))
	var first := make_crit_target(Vector2(1010, 780))
	var second := make_crit_target(Vector2(1200, 780))
	var first_hurtbox := first.get_node("Hurtbox")
	var second_hurtbox := second.get_node("Hurtbox")
	health.current_health = 50
	var hitbox: Area2D = player.get("attack_hitbox")
	for attack in range(1, 6):
		player.call("start_attack")
		for _tick in 45:
			await physics_frame
			if hitbox.active:
				break
		check(hitbox.active, "Attack %d reaches its active hit window." % attack)
		if attack == 1:
			var secondary := DamageData.new()
			secondary.amount = 1
			secondary.source = player
			secondary.is_melee = true
			secondary.is_secondary = true
			first_hurtbox.receive_hit(secondary)
			check(int(player.get("mending_attacks")) == 0, "Secondary damage does not advance Mending Stitch.")
		first.get_node("HealthComponent").configure(1000)
		second.get_node("HealthComponent").configure(1000)
		hitbox.call("_on_area_entered", first_hurtbox)
		hitbox.call("_on_area_entered", second_hurtbox)
		var expected_count := attack if attack < 4 else 0
		check(int(player.get("mending_attacks")) == expected_count,
			"One swing against two enemies advances the counter once when the cooldown is ready.")
		check(health.current_health == (50 if attack < 4 else 53), "Only the fourth distinct qualifying attack heals 3 HP.")
		for _tick in 45:
			await physics_frame
			if not player.get("is_attacking"):
				break
	check(float(player.get("mending_cooldown_left")) > 0.0, "The fourth attack starts a three-second heal cooldown.")
	first.queue_free()
	second.queue_free()


func read_stat_row(rows: Node, title: String) -> String:
	for row in rows.get_children():
		if row is HBoxContainer and row.get_child(0).text == title:
			return row.get_child(1).text
	return ""


func click_button(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = button.get_global_rect().get_center()
	click.global_position = click.position
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	release.button_mask = 0
	root.push_input(release, true)


func verify_attack_reach_weaves() -> void:
	var previous_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	player.set("last_direction", 1)
	var base_radius: float = player.get("ground_combo_forward_hitbox_radius")
	var target := make_weapon_target(player.global_position + Vector2(base_radius * 1.13, 0.0), 5.0)
	var target_health: Node = target.get_node("HealthComponent")
	var hitbox: Area2D = player.get("attack_hitbox")
	var polygon: CollisionPolygon2D = player.get("attack_collision_polygon")
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	var base_damage: int = hitbox.damage.amount
	await frames(32)
	check(target_health.current_health == 1000, "A baseline swing misses the target just past its reach.")
	player.call("_finish_cancelled_attack")
	await frames(2)
	await pick_test_weave(Weaves.LONG_EDGE)
	await pick_test_weave(Weaves.LONG_EDGE)


	var stats: Dictionary = player.call("get_run_inventory_snapshot")
	check(is_equal_approx(stats.base_attack_reach, 1.16), "Long Edge stacks and its reach is reported in the stat sheet.")
	seed_normal_hit()
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	check(is_equal_approx(polygon.polygon[1].length(), base_radius * 1.16), "Grounded reach increases the actual melee hit shape.")
	var sweep: Dictionary = player.call("get_sword_sweep_state")
	check(is_equal_approx(sweep.added_reach, base_radius * 0.16) and is_equal_approx(sweep.radius, base_radius * 1.16),
		"The grounded swing sends the added reach in world pixels to the VFX.")
	var visual: Node = player.get("live_3d_visual")
	var blade: PackedVector2Array = visual.call("_get_blade_world_points")
	var extended: PackedVector2Array = visual.call("_get_blade_world_points", sweep.added_reach)
	check(blade.size() == 2 and extended.size() == 2 and blade[0] == extended[0]
		and is_equal_approx(extended[0].distance_to(extended[1]), blade[0].distance_to(blade[1]) + base_radius * 0.16),
		"The visible trail adds the full reach increase from the same hilt.")
	for _tick in 30:
		if target_health.current_health < 1000:
			break
		await frames(1)
	check(target_health.current_health == 1000 - base_damage, "The extended standard swing hits for its original damage.")
	await frames(3)
	await capture("blue-shore-base-attack-reach")
	target.queue_free()
	player.call("_finish_cancelled_attack")
	await frames(3)
	player.global_position.y -= 130.0
	player.reset_physics_interpolation()
	await frames(2)
	player.call("_begin_air_double_attack", Vector2.RIGHT)
	var air_radius: float = player.get("air_attack_hitbox_radius")
	sweep = player.call("get_sword_sweep_state")
	check(is_equal_approx(polygon.polygon[1].length(), air_radius * 1.16) and is_equal_approx(sweep.added_reach, air_radius * 0.16),
		"Long Edge extends the aerial hit shape and VFX by the same distance.")
	player.call("_finish_cancelled_attack")
	await frames(3)

	player.set("attack_cooldown_timer", 0.0)
	await press_rising_slash()
	sweep = player.call("get_sword_sweep_state")
	check(player.get("_rising_slash_active") and not sweep.has("added_reach") and is_equal_approx(sweep.radius, 135.0),
		"The base reach batch leaves Rising Slash on its own range.")
	room.restart()
	room.spawns_paused = previous_pause


func verify_tipper_and_blade_wave() -> void:
	room.restart()
	var previous_pause: bool = room.spawns_paused
	room.spawns_paused = true
	await move_to(Vector2(700, 730))
	player.set("last_direction", 1)
	player.call("add_run_weave", Weaves.TIPPER)
	player.call("add_run_weave", Weaves.DRAWN_EDGE)
	player.call("add_run_weave", Weaves.BLADE_WAVE)
	var reach: float = player.get("ground_combo_forward_hitbox_radius")
	var tip := make_weapon_target(player.global_position + Vector2(reach * 0.92, 0), 5.0)
	var tip_health: Node = tip.get_node("HealthComponent")
	var hitbox: Area2D = player.get("attack_hitbox")
	for swing in 4:
		seed_normal_hit()
		tip_health.configure(1000)
		player.call("_begin_ground_combo_attack", &"forward", &"stationary")
		var damage: int = roundi(hitbox.damage.amount * (1.20 + mini(swing, 3) * 0.08))
		await frames(32)
		check(tip_health.current_health == 1000 - damage and player.get("_tip_chain") == mini(swing + 1, 3),
			"Tipped swing %d uses the previous stack count and adds one stack, capped at three." % (swing + 1))
	tip.global_position.x = player.global_position.x + 30.0
	tip_health.configure(1000)
	seed_normal_hit()
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	await frames(32)
	check(tip_health.current_health == 975 and player.get("_tip_chain") == 0, "A close hit deals base damage and breaks the chain.")
	tip.queue_free()
	await frames(2)

	var body := make_weapon_target(player.global_position + Vector2(reach - 12.0, -35.0), 24.0)
	var wave_tip := make_weapon_target(player.global_position + Vector2(reach + 170.0, -45.0), 6.0)
	var beyond := make_weapon_target(player.global_position + Vector2(reach + 181.0, -45.0), 6.0)
	# Enter the real third attack from a valid combo state.
	player.set("ground_combo_family", &"forward")
	player.set("ground_combo_step", 1)
	player.set("ground_combo_reset_timer", 1.0)
	seed_normal_hit()
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	for _tick in 32:
		if hitbox.active:
			break
		await frames(1)
	seed_normal_hit()
	await frames(25)
	check(body.get_node("HealthComponent").current_health == 964, "The finisher damages the blade target exactly once.")
	check(wave_tip.get_node("HealthComponent").current_health == 986 and beyond.get_node("HealthComponent").current_health == 1000,
		"The wave skips the blade target and deals Tipper damage to the first fresh enemy at its far end.")
	check(player.get("_tip_chain") == 1, "The blade and wave together build one Drawn Edge stack.")
	for target in [body, wave_tip, beyond]:
		target.queue_free()
	await frames(2)
	var wave_only := make_weapon_target(player.global_position + Vector2(reach + 170.0, -45.0), 6.0)
	player.set("ground_combo_family", &"forward")
	player.set("ground_combo_step", 1)
	player.set("ground_combo_reset_timer", 1.0)
	seed_normal_hit()
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	await frames(34)
	check(wave_only.get_node("HealthComponent").current_health == 985 and player.get("_tip_chain") == 2,
		"A wave-only tip uses the existing bonus and builds the chain despite the blade missing.")
	wave_only.queue_free()
	await frames(2)
	player.call("_begin_ground_combo_attack", &"forward", &"stationary")
	await frames(32)
	check(player.get("_tip_chain") == 0, "A swing that misses breaks the chain.")
	room.restart()
	room.spawns_paused = previous_pause


func verify_stacked_combo() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	for _rank in 80:
		player.call("add_run_weave", Weaves.QUICK_STITCH)
	var snapshot: Dictionary = player.call("get_run_inventory_snapshot")
	check(snapshot.attack_speed_capped and is_equal_approx(snapshot.attack_speed, player.call("_attack_speed_cap")),
		"Extreme Quick Stitch stacks report the same cap used by attack playback.")
	var active_strikes := {}
	var strike_damage := {}
	var started := false
	var ticks_in_strike := 0
	var last_strike := -1
	player.call("start_attack")
	for _tick in 100:
		await physics_frame
		var attacking: bool = player.get("current_attack_uses_ground_combo")
		started = started or attacking
		if started and not attacking:
			break
		var strike: int = player.get("ground_combo_step")
		if strike != last_strike:
			last_strike = strike
			ticks_in_strike = 0
		ticks_in_strike += 1
		if int(player.get("ground_combo_active_strike")) >= 0:
			active_strikes[strike] = true
			strike_damage[strike] = player.get("attack_hitbox").damage.amount
		if strike < 2 and ticks_in_strike == 10:
			player.call("start_attack")
	check(active_strikes.has_all([0, 1, 2]), "Two follow-up presses at high stack counts reach all three live hit windows.")
	check(strike_damage.get(0, 0) == strike_damage.get(1, -1)
		and int(strike_damage.get(2, 0)) > int(strike_damage.get(0, 0)),
		"The first two ground swings deal equal damage and the third swing hits hardest.")
	room.restart()


func verify_attack_speed_weaves() -> void:
	var previous_pause: bool = room.spawns_paused
	room.spawns_paused = true
	var quick := await measure_weave_combo(Vector4i(1, 0, 0, 0))
	var swift := await measure_weave_combo(Vector4i(1, 1, 0, 0))
	var accelerated := await measure_weave_combo(Vector4i(1, 1, 1, 0))
	var linked := await measure_weave_combo(Vector4i(1, 1, 1, 1))
	var stacked := await measure_weave_combo(Vector4i(80, 20, 20, 4))
	var missed := await measure_weave_combo(Vector4i(1, 1, 1, 1), [1])
	print("WEAVE COMBO TICKS (duration/windup/contact at 60 Hz): Quick %s, Swift %s, Accelerando %s, Unbroken %s, stacked %s, misses %s" % [
		quick, swift, accelerated, linked, stacked, missed,
	])
	if quick.size() >= 3 and swift.size() >= 3 and accelerated.size() >= 3 and missed.size() >= 3:
		check(swift[0].x < quick[0].x and swift[0].y < quick[0].y and absi(swift[0].z - quick[0].z) <= 1,
			"Swift Form shortens windup and recovery and keeps the opener's contact duration.")
		check(accelerated[0] == swift[0] and accelerated[1].x < swift[1].x and accelerated[2].x < swift[2].x,
			"Accelerando leaves the opener alone and speeds up both following swings when they qualify.")
		check(missed.size() == 3 and missed[1] == swift[1] and missed[2] == swift[2],
			"A missed opener breaks Accelerando and a missed finisher cannot start Unbroken Chain.")
	else:
		check(false, "The timing trials make it through the authored three-strike combo.")
	check(linked.size() == 7 and accelerated.size() == 3 and linked[2].x < accelerated[2].x and linked[5] == linked[2],
		"Unbroken Chain skips finisher recovery twice and restarts from the opener each time.")
	var all_hits_survive := stacked.size() == 7
	for swing in stacked:
		all_hits_survive = all_hits_survive and swing.z >= 3
	check(all_hits_survive, "Extreme combined ranks keep all seven hit windows live for at least three physics ticks.")
	var air_speed: float = player.get("air_attack_playback_speed")
	var air_quick := await measure_attack(true, air_speed, 80)
	var air_swift := await measure_attack(true, air_speed, 80, 5)
	check(air_swift.x > 0 and air_swift.x <= air_quick.x and air_swift.y < air_quick.y,
		"Stacked Swift Form keeps the airborne attack's contact and shortens its recovery (%s → %s)." % [air_quick, air_swift])
	room.restart()
	room.spawns_paused = previous_pause


func measure_weave_combo(ranks: Vector4i, landed_swings: Array[int] = [0, 1, 2, 3, 4, 5, 6]) -> Array[Vector3i]:
	room.restart()
	var ids := [Weaves.QUICK_STITCH, Weaves.SWIFT_FORM, Weaves.ACCELERANDO, Weaves.UNBROKEN_CHAIN]
	for index in ids.size():
		for _rank in ranks[index]:
			player.call("add_run_weave", ids[index])
	await move_to(Vector2(700, 730))
	var target := make_crit_target(Vector2(1750, 700))
	var target_health := target.get_node("HealthComponent")
	var hitbox: Area2D = player.get("attack_hitbox")
	var visual: Node = player.get("live_3d_visual")
	var hit := DamageData.new()
	hit.amount = 1
	hit.source = player
	hit.is_melee = true
	var timings: Array[Vector3i] = []
	var swing := Vector3i(0, -1, 0)
	player.call("start_attack")
	var sequence: int = player.get("_attack_sequence")
	var valid_poses := true
	for _tick in 230:
		await physics_frame
		var current_sequence: int = player.get("_attack_sequence")
		var attacking: bool = player.get("current_attack_uses_ground_combo")
		if not attacking or current_sequence != sequence:
			timings.append(swing)
			if not attacking or timings.size() == 7:
				break
			swing = Vector3i(0, -1, 0)
			sequence = current_sequence
		swing.x += 1
		if swing.x == 10 and timings.size() < 6:
			player.call("start_attack")
		if hitbox.active:
			var step: int = player.get("ground_combo_step")
			var frame: int = visual.call("get_current_action_frame_30fps")
			var window: Vector2i = player.call("_get_ground_combo_strike_frames")[0]
			valid_poses = valid_poses and step == timings.size() % 3
			if player.get("_attack_pose_rate") > 0.0:
				valid_poses = valid_poses and frame >= window.x and frame <= window.y
			if swing.y < 0:
				swing.y = swing.x
				if timings.size() in landed_swings:
					target_health.configure(1000)
					target_health.apply_damage(hit)
			swing.z += 1
	check(valid_poses, "Every active strike uses the matching authored pose and preserves swing order.")
	target.queue_free()
	return timings


func verify_move_speed_weaves() -> void:
	var previous_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	player.call("set_momentum", 45.0)
	var original: Dictionary = player.call("get_run_inventory_snapshot")
	await pick_test_weave(Weaves.SILKEN_STEP)
	await pick_test_weave(Weaves.SILKEN_STEP)
	var stacked: Dictionary = player.call("get_run_inventory_snapshot")
	check(is_equal_approx(stacked.move_speed, original.move_speed * 1.10)
		and is_equal_approx(stacked.swim_speed, original.swim_speed * 1.10),
		"Two Silken Step ranks add 10% to both regular movement caps.")
	action(&"move_right", true)
	await frames(3)
	check(is_equal_approx(player.velocity.x, stacked.move_speed), "Silken Step increases real running speed.")
	action(&"Jump", true)
	await frames(5)
	action(&"Jump", false)
	action(&"move_right", false)
	var air_control: float = player.get("air_control_mult") * player.call("get_momentum_air_control_multiplier")
	var airborne: Dictionary = player.call("get_run_inventory_snapshot")
	check(not player.is_on_floor() and is_equal_approx(player.velocity.x, airborne.move_speed * air_control),
		"Silken Step also increases normal horizontal air movement (%s px/s)." % player.velocity.x)
	await move_to(Vector2(2790, 1200))
	action(&"move_right", true)
	await frames(20)
	action(&"move_right", false)
	check(player.call("is_in_prototype_water") and is_equal_approx(player.velocity.x, stacked.swim_speed),
		"The higher swim speed is reached through the real lake controls.")

	await move_to(Vector2(650, 730))
	player.call("add_run_weave", Weaves.BOB_AND_WEAVE)
	player.call("add_run_weave", Weaves.SLIPSTREAM)
	player.call("add_run_weave", Weaves.THREAD_THE_NEEDLE)
	var target := make_crit_target(Vector2(1950, 730))
	var hurtbox := target.get_node("Hurtbox") as Area2D
	check(hit(hurtbox, 1, player) and is_equal_approx(move_speed_test_bonus(), 0.25),
		"A landed hit adds Bob and Weave's 15% to Silken Step's 10%.")
	await frames(20)
	var bob_remaining: float = player.get("_bob_and_weave_left")
	var secondary := DamageData.new()
	secondary.source = player
	secondary.amount = 1
	secondary.is_secondary = true
	check(hurtbox.receive_hit(secondary) and is_equal_approx(float(player.get("_bob_and_weave_left")), bob_remaining),
		"Secondary damage leaves Bob and Weave's existing timer alone.")
	await frames(12)
	check(hit(hurtbox, 1, player) and is_equal_approx(float(player.get("_bob_and_weave_left")), Weaves.BOB_AND_WEAVE_DURATION),
		"A new direct hit refreshes Bob and Weave.")
	action(&"move_right", true)
	await frames(78)
	check(is_zero_approx(float(player.get("_slipstream_left"))), "Slipstream waits for 1.5 seconds of movement.")
	await frames(23)
	check(is_equal_approx(move_speed_test_bonus(), 0.45), "Slipstream adds 20% after the warmup alongside both earlier bonuses.")
	target.global_position = player.global_position + Vector2(190, 0)
	await frames(8)
	action(&"move_right", false)
	check(is_equal_approx(move_speed_test_bonus(), 1.05), "Passing an enemy adds Thread the Needle for a combined 105% move speed bonus.")
	await frames(15)
	check(float(player.get("_slipstream_left")) > 0.0, "Slipstream survives a short stop.")
	await frames(20)
	check(is_zero_approx(float(player.get("_slipstream_left"))) and is_zero_approx(float(player.get("_bob_and_weave_left"))),
		"Bob and Weave and Slipstream expire independently.")
	target.queue_free()
	await verify_thread_the_needle()
	room.restart()
	check(is_zero_approx(move_speed_test_bonus()) and player.get("_needle_enemy_cooldowns").is_empty(),
		"Retry clears movement buffs and per-enemy cooldowns.")
	room.spawns_paused = previous_pause


func move_speed_test_bonus() -> float:
	var stats: Dictionary = player.call("get_run_inventory_snapshot")
	return stats.move_speed_bonus


func verify_thread_the_needle() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	var start := player.global_position
	await pick_test_weave(Weaves.THREAD_THE_NEEDLE)
	var first := make_crit_target(start + Vector2(185, 0))
	var second := make_crit_target(start + Vector2(420, 0))
	action(&"move_right", true)
	await frames(8)
	var cooldowns: Dictionary = player.get("_needle_enemy_cooldowns")
	check(is_equal_approx(move_speed_test_bonus(), 0.60) and cooldowns.has(first.get_instance_id()) and cooldowns.size() == 1,
		"Entering one living enemy's range starts Thread the Needle without an attack.")
	await frames(25)
	action(&"move_right", false)
	check(cooldowns.has(second.get_instance_id()) and float(player.get("_thread_the_needle_left")) > 1.2,
		"Passing a second enemy refreshes the burst while the first is on cooldown.")
	second.queue_free()
	await move_to(start)
	var left: float = player.get("_thread_the_needle_left")
	action(&"move_right", true)
	await frames(12)
	action(&"move_right", false)
	check(float(player.get("_thread_the_needle_left")) < left, "Reentering the first enemy's range during cooldown does not refresh the burst.")
	await frames(355)
	check(cooldowns.is_empty() and is_zero_approx(move_speed_test_bonus()), "A lone target recharges independently after six seconds.")
	await move_to(start)
	action(&"move_right", true)
	await frames(8)
	action(&"move_right", false)
	check(cooldowns.has(first.get_instance_id()) and is_equal_approx(move_speed_test_bonus(), 0.60),
		"Leaving and reentering a lone enemy's range after cooldown starts another burst.")
	first.queue_free()


func verify_life_weaves() -> void:
	var previous_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var attacker := make_crit_target(Vector2(1400, 730))
	var hurtbox := player.get_node("Hurtbox") as Area2D
	await pick_test_weave(Weaves.REGROWTH)
	check(hit(hurtbox, 35, attacker) and health.current_health == 65, "An accepted hit starts the Regrowth wait.")
	await frames(230)
	check(health.current_health == 65, "Regrowth waits four seconds before accruing HP.")
	await frames(80)
	check(health.current_health == 66, "Regrowth rank I restores one whole HP after one second of healing at 100 max HP.")
	hit(hurtbox, 1, attacker)
	await pick_test_weave(Weaves.REGROWTH)
	await pick_test_weave(Weaves.VITAL_THREAD)
	var injured: int = health.current_health
	await frames(230)
	check(health.current_health == injured, "Taking damage restarts the wait and clears any fractional heal in progress.")
	await frames(88)
	check(health.max_health == 110 and health.current_health == injured + 2,
		"Rank II Regrowth scales with Vital Thread's raised maximum health.")
	await verify_life_emergencies(attacker, hurtbox)
	attacker.queue_free()
	room.spawns_paused = previous_pause


func verify_life_emergencies(attacker: Node2D, hurtbox: Area2D) -> void:
	room.restart()
	await pick_test_weave(Weaves.SECOND_BREATH)
	await pick_test_weave(Weaves.THE_LAST_THREAD)
	check(hit(hurtbox, 75, attacker) and health.current_health == 25, "Second Breath waits until a living hit drops HP below 25%.")
	await frames(15)
	check(hit(hurtbox, 1, attacker) and health.current_health == 44 and player.get("_second_breath_cooldown_left") == 60.0,
		"Second Breath heals 20% of max HP on the threshold crossing and starts its cooldown.")
	health.configure(100)
	check(hit(hurtbox, 80, attacker) and health.current_health == 20, "Second Breath cannot trigger on a second threshold crossing during cooldown.")
	player.call("_update_life_weaves", 60.0)
	player.call("add_run_weave", Weaves.SECOND_BREATH)
	health.configure(100)
	check(hit(hurtbox, 80, attacker) and health.current_health == 45, "A recharged rank II Second Breath restores 25% max HP.")
	player.call("_update_life_weaves", 60.0)
	health.configure(100)
	var reported_hp: Array[int] = []
	var record_health := func(current: int, _maximum: int) -> void: reported_hp.append(current)
	health.health_changed.connect(record_health)
	check(hit(hurtbox, 300, attacker) and health.current_health == 30 and not health.is_dead and not room.retry_queued,
		"The Last Thread replaces a fatal enemy hit with 30% HP and keeps the attempt running.")
	health.health_changed.disconnect(record_health)
	check(reported_hp == [30] and player.get("_last_thread_cooldown_left") == 120.0
		and is_zero_approx(float(player.get("_second_breath_cooldown_left"))),
		"Rescue publishes the restored health once and leaves Second Breath ready.")
	await frames(15)
	check(hit(hurtbox, 300, attacker) and health.is_dead and room.retry_queued,
		"A second fatal enemy hit during The Last Thread's cooldown ends the attempt normally.")
	await frames(3)
	check(health.current_health == health.max_health and player.get("weave_ranks").is_empty()
		and is_zero_approx(float(player.get("_last_thread_cooldown_left"))), "Retry clears Life Weaves and their cooldowns.")
	player.call("add_run_weave", Weaves.THE_LAST_THREAD)
	check(hit(hurtbox, 300, null) and health.is_dead and room.retry_queued,
		"A fatal hit without an enemy source follows the normal retry path.")
	await frames(3)


func verify_jump_weaves() -> void:
	var original_pause: bool = room.spawns_paused
	room.spawns_paused = true
	var baseline := await measure_held_jump(0, 50)
	var high_stitch := await measure_held_jump(1, 50)
	var short_hop := await measure_held_jump(1, 5)
	check(baseline > 0.0 and absf(high_stitch / baseline - 1.10) < 0.025 and short_hop < high_stitch,
		"High Stitch raises the measured apex by 10%% and preserves short hopping (%.1f → %.1f px, short %.1f px)." % [baseline, high_stitch, short_hop])

	room.restart()
	await pick_test_weave(Weaves.LATE_LIFT)
	await move_to(Vector2(2245, 730))
	action(&"move_right", true)
	for _tick in 25:
		await frames(1)
		if not player.is_on_floor():
			break
	action(&"move_right", false)
	await frames(8)
	var still_in_grace: bool = not player.is_on_floor() and float(player.get("coyote_timer")) > 0.0
	var before_jump_ap: int = player.get("current_action_points")
	await tap_test_jump()
	check(still_in_grace and player.velocity.y < 0.0 and player.get("current_action_points") == before_jump_ap,
		"Late Lift extends a ground jump past the base 0.10-second ledge grace without spending AP.")

	await verify_spare_step_and_open_sky()
	room.restart()
	check(player.get("air_jumps_remaining") == 1 and player.call("get_air_jump_capacity") == 1,
		"Retry restores the base air jump capacity.")
	room.spawns_paused = original_pause


func measure_held_jump(high_stitch_ranks: int, hold_ticks: int) -> float:
	room.restart()
	for _rank in high_stitch_ranks:
		player.call("add_run_weave", Weaves.HIGH_STITCH)
	await move_to(Vector2(700, 730))
	var starting_y := player.global_position.y
	var apex := starting_y
	action(&"Jump", true)
	for tick in 65:
		await physics_frame
		apex = minf(apex, player.global_position.y)
		if tick == hold_ticks:
			action(&"Jump", false)
		if tick > hold_ticks and player.is_on_floor():
			break
	action(&"Jump", false)
	return starting_y - apex


func tap_test_jump() -> void:
	action(&"Jump", true)
	await frames(2)
	action(&"Jump", false)
	await frames(1)


func verify_spare_step_and_open_sky() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	await pick_test_weave(Weaves.SPARE_STEP)
	await pick_test_weave(Weaves.SPARE_STEP)
	await pick_test_weave(Weaves.OPEN_SKY)
	check(player.get("air_jumps_remaining") == 3 and room.weave_status.text.contains("Air jumps 3/3"),
		"Two Spare Step ranks give three air jumps and show the count in the run HUD.")
	await tap_test_jump()
	var initial_ap: int = player.get("current_action_points")
	for _jump in 3:
		await tap_test_jump()
	check(not player.is_on_floor() and player.get("air_jumps_remaining") == 0
		and player.get("current_action_points") == initial_ap - 3, "Three real air jumps spend three charges and three AP.")
	await tap_test_jump()
	check(player.get("current_action_points") == initial_ap - 3 and player.get("air_jumps_remaining") == 0,
		"Trying a fourth jump with an empty count spends no AP.")

	var first := make_crit_target(Vector2(1780, 730))
	var second := make_crit_target(Vector2(1880, 730))
	var hurtbox := first.get_node("Hurtbox") as Area2D
	check(hit(hurtbox, 10, player) and player.get("air_jumps_remaining") == 1,
		"Open Sky restores exactly one air jump from the first accepted damage instance.")
	check(not hit(hurtbox, 10, player) and player.get("air_jumps_remaining") == 1,
		"An invulnerable enemy hit restores no air jumps.")
	check(hit(second.get_node("Hurtbox"), 10, player) and player.get("air_jumps_remaining") == 2,
		"A separate damage instance on the next enemy restores one more air jump.")
	await tap_test_jump()
	check(player.velocity.y < 0.0 and player.get("air_jumps_remaining") == 1 and player.get("current_action_points") == initial_ap - 4,
		"An Open Sky jump works in the same airtime and spends the normal AP.")
	await frames(10)
	var secondary := DamageData.new()
	secondary.amount = 1
	secondary.source = player
	secondary.is_secondary = true
	check(hurtbox.receive_hit(secondary) and player.get("air_jumps_remaining") == 2,
		"A secondary damage instance also restores one jump while airborne.")
	second.get_node("HealthComponent").configure(1000)
	check(hit(second.get_node("Hurtbox"), 1, player) and player.get("air_jumps_remaining") == 3,
		"Another accepted hit can fill the third Spare Step slot.")
	second.get_node("HealthComponent").configure(1000)
	check(hit(second.get_node("Hurtbox"), 1, player) and player.get("air_jumps_remaining") == 3,
		"Eligible damage at full capacity does not create an extra air jump.")
	player.call("spend_action_points", player.get("current_action_points"))
	await tap_test_jump()
	check(player.get("air_jumps_remaining") == 3, "Insufficient AP leaves restored jumps available.")
	await move_to(Vector2(700, 730))
	check(player.is_on_floor() and player.get("air_jumps_remaining") == 3, "Landing refills all Spare Step charges.")
	player.call("consume_air_jump")
	check(hit(hurtbox, 1, player) and player.get("air_jumps_remaining") == 2,
		"Damage dealt on the ground restores no jumps through Open Sky.")
	first.queue_free()
	second.queue_free()


func verify_collapsible_weave_list() -> void:
	room.restart()
	var panel := room.get_node("HUD/RunPanel") as Control
	var toggle := panel.find_child("WeaveListToggle", true, false) as Button
	var list := panel.find_child("OwnedWeaves", true, false) as Label
	var ids := Weaves.WEAVES.keys()
	for index in 20:
		player.call("add_run_weave", ids[index])
	player.call("add_run_weave", Weaves.VITAL_THREAD)
	room.call("_refresh_hud")
	await frames(4)
	var collapsed_height := panel.size.y
	check(not list.visible and toggle.text == "Show Weaves (20)", "Owned Weaves start collapsed while the HUD shows the count.")
	click_button(toggle)
	await frames(4)
	check(list.visible and list.text.contains("Vital Thread ×2") and panel.size.y > collapsed_height + 100.0
		and not paused, "Toggling the list reveals owned ranks without pausing the run.")
	click_button(toggle)
	await frames(4)
	check(not list.visible and is_equal_approx(panel.size.y, collapsed_height), "Collapsing the list restores the compact HUD height.")
	await capture("blue-shore-collapsed-weaves")
	room.restart()


func verify_dash_weaves() -> void:
	var original_pause: bool = room.spawns_paused
	room.spawns_paused = true
	var base := await measure_test_roll(false)
	var boosted := await measure_test_roll(true)
	check(base.y >= 0.94 and base.y <= 1.0 and boosted.y >= 0.74 and boosted.y <= 0.8,
		"The paid roll uses a one-second base cooldown and Quick Reset brings it to 0.8 seconds.")
	check(base.x > 0.0 and absf(boosted.x / base.x - 1.10) < 0.01 and is_equal_approx(base.w, boosted.w),
		"Long Step increases real roll distance by 10% over the same duration.")
	check(base.x > 295.0 and base.x < 335.0 and base.w > 0.39,
		"The slower ground roll still covers a little over 300 pixels.")
	check(is_zero_approx(base.z) and is_equal_approx(boosted.z, 0.10),
		"Evasive Stitch adds a tenth of a second of invulnerability beyond normal roll phasing.")
	await verify_ground_roll_input()
	await verify_roll_contact()
	await verify_breakthrough()
	await verify_ground_actor_visuals()
	room.spawns_paused = original_pause


func measure_test_roll(boosted: bool) -> Vector4:
	room.restart()
	await move_to(Vector2(700, 730))
	if boosted:
		for id in [Weaves.LONG_STEP, Weaves.QUICK_RESET, Weaves.EVASIVE_STITCH]:
			player.call("add_run_weave", id)
	player.call("set_momentum", 45.0)
	player.set("last_direction", 1)
	var origin := player.global_position.x
	await tap_test_roll()
	var roll: Node = player.get("current_chest")
	var cooldown: float = roll.get_dash_cooldown_remaining()
	var tail: float = player.get("_dash_iframe_timer") - player.get("_dash_contact_phase_timer")
	var duration: float = roll.dash_timer
	for _tick in 35:
		if not player.call("is_dash_active"):
			break
		await frames(1)
	return Vector4(player.global_position.x - origin, cooldown, tail, duration)


func tap_test_roll() -> void:
	action(&"Dash", true)
	await frames(2)
	action(&"Dash", false)
	await frames(1)


func verify_ground_roll_input() -> void:
	room.restart()
	await move_to(Vector2(530, 730))
	var initial_ap: int = player.get("current_action_points")
	var chest: Node = player.get("current_chest")
	action(&"Jump", true)
	action(&"Dash", true)
	await frames(3)
	action(&"Jump", false)
	action(&"Dash", false)
	await frames(2)
	check(not player.is_on_floor() and not player.call("is_dash_active")
		and player.get("current_action_points") == initial_ap,
		"Jump plus dash on takeoff jumps without starting or paying for a roll.")
	await tap_test_roll()
	check(not player.is_on_floor() and not player.call("is_dash_active")
		and player.get("current_action_points") == initial_ap and is_zero_approx(chest.get_dash_cooldown_remaining()),
		"A midair roll press leaves AP and cooldown untouched.")

	room.restart()
	await move_to(Vector2(2790, 1040))
	initial_ap = player.get("current_action_points")
	action(&"move_right", true)
	await tap_test_roll()
	action(&"move_right", false)
	check(player.call("is_in_prototype_water") and player.call("is_dash_active")
		and player.get("current_action_points") == initial_ap - 1, "Swimming still has its separate paid burst.")
	room.restart()


func verify_ground_actor_visuals() -> void:
	room.restart()
	await move_to(Vector2(530, 730))
	var visual := player.get_node("Live3DVisual")
	var display: Sprite2D = visual.get("_display")
	var neutral_offset: Vector2 = visual.get("_land_display_offset")
	check(player.is_on_floor() and is_equal_approx((display.offset.y - neutral_offset.y) * display.scale.y, 7.0),
		"The grounded player model renders seven world pixels into the terrain.")
	action(&"Jump", true)
	await frames(4)
	action(&"Jump", false)
	check(not player.is_on_floor() and display.offset.is_equal_approx(neutral_offset),
		"The grounded visual inset clears on takeoff.")
	var was_placed: bool = room.placed_enemies
	room.placed_enemies = true
	for role in room.ENEMY_SCENES.size():
		var template := (room.ENEMY_SCENES[role] as PackedScene).instantiate()
		var enemy: Node2D = room._spawn_enemy(role, Vector2(820 + role * 180, 780), roaming)
		var inset := 0.0 if role == room.EnemyRole.THREADLING else 7.0
		check(is_equal_approx(enemy.get_node("Visuals").position.y - template.get_node("Visuals").position.y, inset)
			and enemy.get_node("Hurtbox/CollisionShape2D").position == template.get_node("Hurtbox/CollisionShape2D").position,
			"Enemy %d has its expected visual inset while its hurtbox stays aligned to the original body." % role)
		template.free()
	room.placed_enemies = was_placed
	room.restart()


func verify_roll_contact() -> void:
	room.restart()
	await move_to(Vector2(530, 730))
	player.call("set_momentum", 45.0)
	var origin := player.global_position
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, origin + Vector2(185.0, 0.0), roaming)
	enemy.set_physics_process(false)
	player.set("last_direction", 1)
	await tap_test_roll()
	await frames(35)
	check(player.global_position.x > enemy.global_position.x + 80.0 and health.current_health == health.max_health,
		"A ground roll passes all the way through a Loomkin and clears it without damage.")
	check(is_equal_approx(float(player.get("live_3d_visual").roll_duration), 0.46),
		"The live roll animation uses the longer ground travel duration.")

	room.restart()
	await move_to(Vector2(530, 730))
	player.call("set_momentum", 45.0)
	origin = player.global_position
	enemy = room._spawn_enemy(room.EnemyRole.LOOMKIN, origin + Vector2(315.0, 0.0), roaming)
	enemy.set_physics_process(false)
	var accepted_hits := [0]
	var record_hit := func(_damage: DamageData) -> void: accepted_hits[0] += 1
	health.damaged.connect(record_hit)
	player.set("last_direction", 1)
	await tap_test_roll()
	await frames(26)
	check(health.current_health == health.max_health and player.call("_roll_contact_at", player.global_position) == enemy,
		"An overlapping enemy stays harmless through the roll's grace window.")
	await frames(36)
	health.damaged.disconnect(record_hit)
	check(accepted_hits[0] == 1 and health.current_health < health.max_health
		and not player.call("_roll_contact_at", player.global_position),
		"Ending the roll inside a Loomkin resolves one contact hit and ejects the player.")
	room.restart()


func verify_breakthrough() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	await pick_test_weave(Weaves.BREAKTHROUGH)
	var attacker := make_crit_target(Vector2(1950, 730))
	var hurtbox := player.get_node("Hurtbox") as Area2D
	var roll: Node = player.get("current_chest")
	var original_hp: int = health.current_health
	var original_ap: int = player.get("current_action_points")
	await tap_test_roll()
	check(player.get("current_action_points") == original_ap - 1, "The first roll is paid in the usual way.")
	hit(hurtbox, 10, null)
	check(is_zero_approx(float(player.call("get_breakthrough_followup_time"))), "An ignored hit without an enemy source earns no follow-up.")
	hit(hurtbox, 10, attacker)
	await frames(2)
	check(health.current_health == original_hp and room.weave_status.text.contains("Breakthrough ready")
		and not player.call("can_use_free_roll"), "Dodging an enemy attack arms Breakthrough until the paid roll finishes.")
	await frames(32)
	var paid_cooldown: float = roll.get_dash_cooldown_remaining()
	check(paid_cooldown > 0.0 and player.call("can_use_free_roll"), "Breakthrough opens while the original cooldown is active.")
	player.call("spend_action_points", player.get("current_action_points"))
	action(&"move_left", true)
	await tap_test_roll()
	action(&"move_left", false)
	check(player.call("is_dash_active") and roll.dash_direction == -1 and player.get("current_action_points") == 0
		and roll.get_dash_cooldown_remaining() < paid_cooldown, "The follow-up can reverse direction and spend zero AP without restarting the paid cooldown.")
	hit(hurtbox, 10, attacker)
	check(health.current_health == original_hp and is_zero_approx(float(player.call("get_breakthrough_followup_time"))),
		"A free roll keeps normal protection and cannot earn another follow-up.")
	room.restart()
	check(not player.call("is_dash_active") and is_zero_approx(roll.get_dash_cooldown_remaining()),
		"Retry clears the active roll and its cooldown.")
	await move_to(Vector2(700, 730))
	player.call("add_run_weave", Weaves.BREAKTHROUGH)
	await tap_test_roll()
	hit(hurtbox, 10, attacker)
	await frames(95)
	player.call("spend_action_points", player.get("current_action_points"))
	await tap_test_roll()
	check(not player.call("is_dash_active") and is_zero_approx(float(player.call("get_breakthrough_followup_time"))),
		"A follow-up left unused for more than one second after the roll expires.")
	attacker.queue_free()
	room.restart()


func verify_skill_damage_weaves() -> void:
	var original_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	for id in [Weaves.CHARGED_THREAD, Weaves.WIDE_WEAVE, Weaves.OVERRUN]:
		await pick_test_weave(id)
	var first := make_crit_target(Vector2(1000, 690))
	var second := make_crit_target(Vector2(1150, 690))
	var third := make_crit_target(Vector2(1300, 690))
	var outside := make_crit_target(Vector2(1150, 820))
	start_skill_test_cast()
	check(skill_test_hit(first, 100) == 110 and skill_test_hit(second, 100) == 135,
		"Charged Thread boosts both hits and Wide Weave boosts the second enemy in the same cast.")
	var stats: Dictionary = player.call("get_run_inventory_snapshot")
	check(is_equal_approx(stats.skill_damage, 1.10), "The stat sheet uses the charged Skill Damage multiplier.")
	start_skill_test_cast()
	first.get_node("HealthComponent").configure(1000)
	first.get_node("HealthComponent").current_health = 30
	skill_test_hit(first, 100)
	var second_hp: int = second.get_node("HealthComponent").current_health
	await frames(13)
	check(second.get_node("HealthComponent").current_health == second_hp - 55,
		"Overrun transfers the capped excess to the nearest living target.")
	second.get_node("HealthComponent").configure(1000)
	second.get_node("HealthComponent").current_health = 20
	skill_test_hit(second, 100)
	await frames(13)
	check(third.get_node("HealthComponent").current_health == 1000, "Overrun triggers only once in a cast.")

	room.restart()
	await move_to(Vector2(700, 730))
	await pick_test_weave(Weaves.CROSS_STITCH)
	first.global_position = Vector2(1000, 490)
	second.global_position = Vector2(1150, 550)
	third.global_position = Vector2(1300, 610)
	for enemy in [first, second, third, outside]:
		enemy.get_node("HealthComponent").configure(1000)
	start_skill_test_cast()
	skill_test_hit(first, 100, Vector2(first.global_position.x, 817.0))
	skill_test_hit(second, 100)
	var mark := player.get_node_or_null("CrossStitchMark") as Node2D
	check(mark and mark.global_position == first.global_position, "Cross Stitch marks the first airborne target at its hurtbox height.")
	start_skill_test_cast()
	skill_test_hit(third, 100, Vector2(third.global_position.x, 800.0))
	var thread := player.get_node_or_null("CrossStitchThread") as Line2D
	check(thread and thread.to_global(thread.points[0]) == first.global_position
		and thread.to_global(thread.points[1]) == third.global_position,
		"The Cross Stitch thread connects both actual impact heights.")
	await frames(21)
	check(first.get_node("HealthComponent").current_health == 840 and second.get_node("HealthComponent").current_health == 840
		and third.get_node("HealthComponent").current_health == 840 and outside.get_node("HealthComponent").current_health == 1000,
		"Cross Stitch hits both endpoints and the enemy between them for 60% while leaving enemies off the line alone.")
	await capture("blue-roguelite-cross-stitch")
	for enemy in [first, second, third, outside]:
		enemy.queue_free()
	room.restart()
	check(not is_instance_valid(player.get("_cross_stitch_mark")), "Retry clears the Cross Stitch mark.")
	room.spawns_paused = original_pause


func start_skill_test_cast() -> void:
	player.set("is_attacking", false)
	player.set("attack_cooldown_timer", 0.0)
	player.call("start_attack", true)


func skill_test_hit(target: Node2D, amount: int, feedback_point := Vector2.INF) -> int:
	seed_normal_hit()
	var damage := DamageData.new()
	damage.source = player
	damage.is_melee = true
	damage.amount = amount
	damage.hit_position = target.global_position if feedback_point == Vector2.INF else feedback_point
	var target_health := target.get_node("HealthComponent")
	var before: int = target_health.current_health
	target_health.apply_damage(damage)
	return before - target_health.current_health


func verify_rising_slash() -> void:
	var spawns_were_paused: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(720, 730))
	var launch_height := player.global_position.y
	var base_speed: float = player.get("current_boots").base_jump_force
	var base_gravity: float = player.get("gravity")
	var expected_height := 1.5 * base_speed * base_speed / (2.0 * base_gravity)
	var ap: int = player.get("current_action_points")
	var air_jumps: int = player.get("air_jumps_remaining")
	player.set("last_direction", 1)
	var flyer := make_weapon_target(player.global_position + Vector2(61, -220))
	var behind := make_weapon_target(player.global_position + Vector2(-130, -138))
	seed_normal_hit()
	await press_rising_slash()
	check(player.get("_rising_slash_active") and player.get("current_action_points") == ap - 2 and player.velocity.y < 0.0,
		"Up + Special launches from the ground and spends two AP.")
	check(player.get("air_jumps_remaining") == air_jumps, "Rising Slash preserves the ordinary air jump.")
	var visual: Node = player.get("live_3d_visual")
	await frames(1)
	var low_blade: PackedVector2Array = visual.call("_get_blade_world_points")
	await frames(9)
	var high_blade: PackedVector2Array = visual.call("_get_blade_world_points")
	check(low_blade.size() == 2 and high_blade.size() == 2 and low_blade[1].y > low_blade[0].y
		and high_blade[1].y < high_blade[0].y, "The equipped sword sweeps from below its grip to above it.")
	await capture("blue-shore-rising-slash")
	var actual_height := await measure_rising_slash_apex(launch_height)
	check(absf(actual_height - expected_height) < 0.05 * expected_height,
		"Ground launch reaches 1.5 base jump heights (%.1f of %.1f px)." % [actual_height, expected_height])
	var strike_damage: int = player.get("attack_hitbox").damage.amount
	check(flyer.get_node("HealthComponent").current_health == 1000 - strike_damage and behind.get_node("HealthComponent").current_health == 1000,
		"The sword hits the elevated target once and leaves the target behind it untouched.")
	var ground_height := actual_height
	var sequence: int = player.get("_attack_sequence")
	ap = player.get("current_action_points")
	await press_rising_slash()
	check(player.get("_attack_sequence") == sequence and player.get("current_action_points") == ap,
		"A ground-started Rising Slash spends the use for that same airtime.")
	action(&"Jump", true)
	await frames(3)
	action(&"Jump", false)
	check(player.get("air_jumps_remaining") == air_jumps - 1 and player.velocity.y < 0.0,
		"The normal air jump remains usable after Rising Slash recovery.")
	for _tick in 110:
		if player.is_on_floor():
			break
		await frames(1)
	check(player.is_on_floor() and not player.get("_rising_slash_used"), "Landing restores the special use.")
	flyer.queue_free()
	behind.queue_free()

	room.restart()
	await move_to(Vector2(720, 730))
	player.global_position.y -= 125.0
	player.reset_physics_interpolation()
	player.velocity.y = 380.0
	await frames(2)
	launch_height = player.global_position.y
	check(not player.is_on_floor() and player.velocity.y > 0.0, "The midair fixture starts on a real descent.")
	await press_rising_slash()
	check(player.get("_rising_slash_active") and player.velocity.y < -base_speed, "Midair Rising Slash replaces falling velocity with its upward takeoff.")
	actual_height = await measure_rising_slash_apex(launch_height)
	check(absf(actual_height - expected_height) < 0.07 * expected_height,
		"The falling cast reaches the same height from its cast point (%.1f of %.1f px)." % [actual_height, expected_height])
	print("RISING SLASH HEIGHT: %.1f ground, %.1f midair, %.1f target px" % [ground_height, actual_height, expected_height])
	room.restart()
	room.spawns_paused = spawns_were_paused


func make_weapon_target(point: Vector2, radius := 23.0) -> Node2D:
	var target := make_crit_target(point)
	var hurtbox := target.get_node("Hurtbox") as Area2D
	hurtbox.collision_layer = 2
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	collision.shape = circle
	hurtbox.add_child(collision)
	return target


func press_rising_slash() -> void:
	action(&"move_up", true)
	action(&"SpecialAttack", true)
	await frames(2)
	action(&"SpecialAttack", false)
	action(&"move_up", false)


func measure_rising_slash_apex(start_y: float) -> float:
	var apex := player.global_position.y
	for _tick in 48:
		if player.velocity.y >= 0.0:
			break
		await frames(1)
		apex = minf(apex, player.global_position.y)
	return start_y - apex


func verify_shield_plant() -> void:
	var spawns_were_paused: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var initial_ap: int = player.get("current_action_points")
	await press_shield_plant()
	check(player.get("_shield_plant_phase") == 1 and player.get("current_action_points") == initial_ap - 2,
		"Down + Special enters Shield Plant and spends the base two AP.")
	await frames(11)
	await capture("blue-shore-shield-plant-brace")
	await frames(122)
	check(player.get("_shield_plant_phase") == 0 and not player.find_child("ShieldPlantBlast*", false, false),
		"An empty shield expires quietly.")

	room.restart()
	await move_to(Vector2(700, 730))
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, player.global_position + Vector2(90, 0), roaming)
	var boss: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, player.global_position + Vector2(158, 0), roaming)
	boss.add_to_group(&"bosses")
	for target in [enemy, boss]:
		target.set_physics_process(false)
		target.state_machine.set_physics_process(false)
		target.health_component.configure(1000)
		target.health_component.invincible_after_hit = 0.0
	var hurtbox := player.get_node("Hurtbox") as Area2D
	var starting_iframes: float = health.invincible_after_hit
	health.invincible_after_hit = 0.0
	var starting_hp: int = health.current_health
	await press_shield_plant()
	var cap: int = player.get("_shield_plant_capacity")
	var hit := DamageData.new()
	hit.amount = cap + 40
	hit.is_melee = true
	hit.hit_pause = 0.0
	hit.source = enemy
	hit.knockback = Vector2(-120.0, -40.0)
	hurtbox.receive_hit(hit)
	check(health.current_health == starting_hp and player.get("_shield_plant_charge") == cap
		and player.get("_shield_plant_phase") == 3, "A large frontal hit is fully blocked and starts an immediate full release.")
	hit.amount = 5
	hurtbox.receive_hit(hit)
	check(health.current_health < starting_hp and not player.get("is_hurt") and player.get("_shield_plant_phase") == 3,
		"A hit during the retaliation costs HP while its one-hit armor preserves the blast.")
	for _tick in 18:
		if enemy.health_component.current_health < 1000:
			break
		await frames(1)
	var full_blast := player.find_child("ShieldPlantBlast*", false, false) as Polygon2D
	var full_reach := full_blast.polygon[2].x if full_blast else 0.0
	check(full_blast != null and enemy.health_component.current_health == 1000 - cap and enemy.velocity.x > 0,
		"The full blast deals capped damage and pushes a live Loomkin away.")
	check(boss.health_component.current_health == 1000 - cap and boss.velocity.is_zero_approx(),
		"Targets flagged as bosses take blast damage without moving.")
	await capture("blue-shore-shield-plant-blast")
	await frames(5)
	hurtbox.receive_hit(hit)
	check(player.get("is_hurt"), "Retaliation recovery is interruptible.")

	room.restart()
	await move_to(Vector2(700, 730))
	var distant: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, player.global_position + Vector2(282, 0), roaming)
	distant.set_physics_process(false)
	distant.state_machine.set_physics_process(false)
	distant.health_component.configure(1000)
	var close_target := make_crit_target(player.global_position + Vector2(80, -50))
	var close_hurtbox := close_target.get_node("Hurtbox") as Area2D
	close_hurtbox.collision_layer = 2
	var close_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	close_shape.shape = circle
	close_hurtbox.add_child(close_shape)
	hit.source = distant
	starting_hp = health.current_health
	await press_shield_plant()
	hurtbox.receive_hit(hit)
	check(health.current_health == starting_hp and player.get("_shield_plant_charge") > 0
		and player.get("_shield_plant_phase") == 2 and not player.get("is_attacking"),
		"A small hit is fully blocked and the player can move while the shield holds a partial charge.")
	await frames(65)
	check(not player.find_child("ShieldPlantBlast*", false, false), "A partial charge waits for the original timer.")
	for _tick in 85:
		if player.find_child("ShieldPlantBlast*", false, false):
			break
		await frames(1)
	var partial_blast := player.find_child("ShieldPlantBlast*", false, false) as Polygon2D
	check(partial_blast != null and partial_blast.polygon[2].x < full_reach
		and distant.health_component.current_health == 1000 and close_hurtbox.health_component.current_health < 1000,
		"The timed partial blast damages a close target and falls short of the distant target.")
	close_target.queue_free()

	room.restart()
	await move_to(Vector2(700, 730))
	var rear := Node2D.new()
	room.add_child(rear)
	rear.global_position = player.global_position - Vector2(100, 0)
	hit.source = rear
	starting_hp = health.current_health
	await press_shield_plant()
	hurtbox.receive_hit(hit)
	check(health.current_health < starting_hp and player.get("_shield_plant_charge") == 0,
		"A rear hit bypasses Shield Plant.")

	room.restart()
	await move_to(Vector2(700, 730))
	var left_target: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, player.global_position - Vector2(100, 0), roaming)
	left_target.set_physics_process(false)
	left_target.state_machine.set_physics_process(false)
	left_target.health_component.configure(1000)
	rear.global_position = player.global_position + Vector2(100, 0)
	starting_hp = health.current_health
	await press_shield_plant(-1)
	hit.amount = cap + 40
	hit.is_melee = false
	hit.knockback = Vector2(120.0, 0.0)
	hurtbox.receive_hit(hit)
	for _tick in 18:
		if left_target.health_component.current_health < 1000:
			break
		await frames(1)
	check(health.current_health == starting_hp and left_target.health_component.current_health == 1000 - cap
		and left_target.velocity.x < 0.0, "A shot arriving from the left can charge a mirrored blast even if its shooter is on the right.")
	rear.queue_free()
	health.invincible_after_hit = starting_iframes
	room.restart()
	room.spawns_paused = spawns_were_paused


func press_shield_plant(facing := 1) -> void:
	player.set("last_direction", facing)
	action(&"move_down", true)
	action(&"SpecialAttack", true)
	await frames(2)
	action(&"SpecialAttack", false)
	action(&"move_down", false)


func verify_skill_stagger_protection() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var damage := DamageData.new()
	damage.amount = 12
	damage.knockback = Vector2(-240.0, -60.0)
	damage.hit_pause = 0.0
	var start_hp: int = health.current_health
	start_skill_test_cast()
	var protected_position := player.velocity
	health.apply_damage(damage)
	check(health.current_health == start_hp - 12 and player.get("current_attack_is_special")
		and not player.get("is_hurt") and player.velocity == protected_position,
		"The first hit takes HP while leaving the committed skill and velocity intact.")
	health.set("_invincible_timer", 0.0)
	health.apply_damage(damage)
	check(health.current_health == start_hp - 24 and not player.get("is_attacking") and player.get("is_hurt"),
		"A second hit can interrupt the same skill after its stagger protection is spent.")
	room.restart()
	await move_to(Vector2(700, 730))
	start_skill_test_cast()
	player.set("attack_active_finished", true)
	health.apply_damage(damage)
	check(not player.get("is_attacking") and player.get("is_hurt"), "Skill recovery remains interruptible.")
	room.restart()
	room.spawns_paused = previous_spawn_pause


func verify_ap_weaves() -> void:
	room.restart()
	var base_recharge: float = player.call("get_momentum_action_point_recharge_multiplier")
	player.call("add_run_weave", Weaves.STEADY_CURRENT)
	player.call("add_run_weave", Weaves.DEEP_RESERVE)
	player.call("add_run_weave", Weaves.DEEP_RESERVE)
	check(is_equal_approx(float(player.call("get_momentum_action_point_recharge_multiplier")), base_recharge * 1.10)
		and player.get("max_action_points") == 8 and player.get("current_action_points") == 8,
		"Steady Current boosts recharge and two reserve ranks grant two charged points.")
	player.call("spend_action_points", 1)
	await frames(2)
	check(player.call("get_reserve_action_points") == Vector2i(1, 2)
		and room.get_node("HUD/CombatHUD/HUDRoot/APReserveBadge").text == "+1/2", "Reserve AP is spent first and displayed beside the pips.")
	player.call("add_run_weave", Weaves.EFFICIENT_STITCH)
	for _press in 4:
		player.call("spend_action_points", 1)
	check(player.get("current_action_points") == 4 and player.get("_ap_refund_quarters") == 0,
		"Four rank I paid actions refund one full point.")
	for _rank in 3:
		player.call("add_run_weave", Weaves.EFFICIENT_STITCH)
	player.call("spend_action_points", 1)
	check(player.get("current_action_points") == 4, "Rank IV refunds a whole point on each paid action.")
	room.restart()
	player.call("spend_action_points", 6)
	player.call("add_run_weave", Weaves.OPEN_SPOOL)
	check(player.call("spend_action_points", 2) and player.get("current_action_points") == 0
		and player.get("open_spool_left") == 3.0, "An unaffordable skill starts Open Spool and succeeds without consuming AP.")
	check(player.call("spend_action_points", 1) and player.get("current_action_points") == 0, "Open Spool funds subsequent actions during its window.")
	player.set("open_spool_left", 0.0)
	check(not player.call("spend_action_points", 1), "Open Spool cannot activate while its cooldown is running.")
	room.restart()
	check(player.get("max_action_points") == 6 and player.get("current_action_points") == 6,
		"Retry restores the original AP pool.")


func verify_resistance_foundation() -> void:
	room.restart()
	var original_cap: int = health.max_health
	var attacker := make_crit_target(Vector2(1800, 700))
	var hurtbox := player.get_node("Hurtbox") as Area2D
	for _rank in 10:
		player.call("add_run_weave", Weaves.TIGHT_WEAVE)
	var mitigation: float = player.call("get_effective_resistance_mitigation")
	check(player.call("get_effective_resistance") == 100 and absf(mitigation - 0.35) < 0.005,
		"Resistance can pass 99 points and still reduces damage with diminishing returns.")
	player.call("add_run_weave", Weaves.IRON_WEAVE)
	health.configure(1000)
	check(hit(hurtbox, 100, attacker) and health.current_health == 958,
		"Iron Weave applies Resistance twice to the triggering hit.")
	player.call("add_run_weave", Weaves.STEADY_GUARD)
	player.call("add_run_weave", Weaves.STAYING_POWER)
	health.configure(1000)
	check(hit(hurtbox, 100, attacker) and health.current_health == 1000 and player.get("steady_guard_left") == 12.0
		and is_zero_approx(float(player.get("_staying_power_left"))), "Steady Guard absorbs the whole hit and starts recharge without taking health damage.")
	check(not hit(hurtbox, 100, attacker) and health.current_health == 1000, "The absorbed impact preserves ordinary hit immunity.")
	health.configure(1000)
	check(hit(hurtbox, 100, attacker) and health.current_health == 958 and player.call("get_effective_resistance") == 125,
		"The next accepted hit still uses Brace and activates Staying Power for later hits.")
	health.configure(original_cap)
	attacker.queue_free()
	room.restart()


func verify_flow_weaves() -> void:
	room.restart()
	var incoming := DamageData.new()
	incoming.amount = 25
	for sample in [Vector2(10.0, 1.85), Vector2(50.0, 16.25), Vector2(100.0, 50.0)]:
		player.call("set_momentum", sample.x)
		player.call("_lose_momentum_from_damage", incoming)
		check(is_equal_approx(sample.x - float(player.get("momentum")), sample.y),
			"A 25 HP hit costs %.2f Momentum at %.0f Momentum." % [sample.y, sample.x])
	player.call("set_momentum", 50.0)
	player.call("add_run_weave", Weaves.STEADFAST)
	player.call("_lose_momentum_from_damage", incoming)
	check(is_equal_approx(50.0 - player.get("momentum"), 16.25 * 0.75), "Steadfast removes one quarter of the normal Momentum loss.")
	var gain: float = player.call("_get_momentum_gain_curve_multiplier")
	player.call("add_run_weave", Weaves.RISING_THREAD)
	check(is_equal_approx(float(player.call("_get_momentum_gain_curve_multiplier")), gain * 1.10), "Rising Thread scales the existing Momentum gain curve.")

	room.restart()
	var marker := room.spawn_lanes[0].get_child(1) as Marker2D
	var enemy: Node2D = room._spawn_enemy(0, marker.global_position, roaming)
	var player_hurtbox := player.get_node("Hurtbox") as Area2D
	player.call("set_momentum", 100.0)
	check(hit(player_hurtbox, 25, enemy), "A real enemy hit reaches the player during Flow.")
	var after_hit: float = player.get("momentum")
	player.get("_momentum_staleness").clear()
	player.get("_momentum_recent_categories").clear()
	foundation_test_hit(enemy, 1000)
	var normal_gain: float = float(player.get("momentum")) - after_hit
	check(normal_gain > 0.0, "The control attack gains Momentum on contact.")

	player.call("add_run_weave", Weaves.SECOND_WIND)
	player.call("set_momentum", 100.0)
	health.configure(health.max_health)
	hit(player_hurtbox, 25, enemy)
	var recovery := float(player.call("get_second_wind_recovery"))
	check(is_equal_approx(recovery, (100.0 - after_hit) * 0.50), "Second Wind banks half the actual hit loss.")
	check(is_equal_approx(float(player.get("second_wind_left")), Weaves.SECOND_WIND_WINDOW), "Second Wind opens its two-second counterattack window.")
	player.get("_momentum_staleness").clear()
	player.get("_momentum_recent_categories").clear()
	foundation_test_hit(enemy, 1000)
	check(is_equal_approx(float(player.get("momentum")), after_hit + normal_gain + recovery),
		"A landed counterattack awards normal Momentum and adds the Second Wind recovery.")
	check(is_zero_approx(float(player.call("get_second_wind_recovery")))
		and is_equal_approx(float(player.get("_second_wind_cooldown_left")), Weaves.SECOND_WIND_COOLDOWN),
		"Recovering spends the window and starts the three-second cooldown.")
	player.call("_lose_momentum_from_damage", incoming)
	check(is_zero_approx(float(player.get("second_wind_left"))), "Hits during the cooldown cannot bank another recovery.")

	room.restart()
	for rank in 5:
		player.call("add_run_weave", Weaves.SECOND_WIND)
	player.call("set_momentum", 100.0)
	player.call("_lose_momentum_from_damage", incoming)
	check(is_equal_approx(float(player.call("get_second_wind_recovery")), 40.0), "Second Wind caps at four ranks and 80% recovery.")
	player.call("_physics_process", Weaves.SECOND_WIND_WINDOW)
	check(is_zero_approx(float(player.call("get_second_wind_recovery"))), "Second Wind expires after two seconds.")

	room.restart()
	player.call("add_run_weave", Weaves.OVERFLOW)
	player.call("set_momentum", 100.0)
	check(is_equal_approx(float(player.get("momentum")), 125.0) and player.call("is_overflow_active"),
		"Overflow starts Flow at 125 Momentum.")
	var move_bonus: float = float(player.get("momentum_move_speed_flow")) - 1.0
	var attack_bonus: float = float(player.get("momentum_attack_damage_flow")) - 1.0
	check(is_equal_approx(float(player.call("get_momentum_move_speed_multiplier")), 1.0 + move_bonus * 1.50)
		and is_equal_approx(float(player.call("get_momentum_attack_damage_multiplier")), 1.0 + attack_bonus * 1.50),
		"Overflow strengthens existing Flow bonuses by 50%.")
	player.call("_change_momentum", 10.0)
	check(is_equal_approx(float(player.get("momentum")), 125.0), "Overflow caps the meter at 125.")
	player.call("_process_momentum", 2.0)
	check(float(player.get("momentum")) < 125.0 and player.call("is_overflow_active"), "Passive drain spends the excess first.")
	incoming.amount = 1000
	var before_heavy_hit: float = player.get("momentum")
	player.call("_lose_momentum_from_damage", incoming)
	check(is_equal_approx(float(player.get("momentum")), before_heavy_hit * 0.40),
		"Even a very heavy hit takes at most 60% of the current meter.")
	check(not player.call("is_overflow_active") and player.get("_flow_state_active")
		and is_equal_approx(float(player.call("get_momentum_move_speed_multiplier")), 1.0 + move_bonus),
		"Flow persists with its ordinary bonuses after losing excess Momentum.")
	player.call("set_momentum", 0.0)
	player.call("set_momentum", 100.0)
	check(is_equal_approx(float(player.get("momentum")), 125.0), "A new Flow grants Overflow again.")
	room.restart()


func verify_bleed_weaves() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	var opener := room.get_node("HUD/RunPanel/Margin/Rows/DevWeavesButton") as Button
	var picker := room.get_node("HUD/DevWeaves") as Control
	click_button(opener)
	await frames(2)
	check(paused and picker.visible, "Dev Weaves opens for independent Bleed testing.")
	var ranks: Dictionary = player.get("weave_ranks")
	for id in [Weaves.DRAW_BLOOD, Weaves.LINGERING_CUT, Weaves.OPEN_WOUND, Weaves.BLOOD_DEBT]:
		var choice := picker.find_child(String(id), true, false) as Button
		var scroll := choice.get_parent().get_parent() as ScrollContainer
		scroll.ensure_control_visible(choice)
		await frames(2)
		click_button(choice)
		click_button(choice)
		var expected_rank := 1 if id == Weaves.BLOOD_DEBT else 2
		check(ranks.get(id) == expected_rank and choice.text.contains("×%d" % expected_rank),
			"Dev Weaves applies and displays %s at its expected rank." % Weaves.WEAVES[id].name)
	click_button(picker.find_child("ResumeButton", true, false) as Button)
	room.restart()

	for _rank in 11:
		player.call("add_run_weave", Weaves.DRAW_BLOOD)
	check(ranks.get(Weaves.DRAW_BLOOD) == 10 and is_equal_approx(Weaves.bonus(Weaves.DRAW_BLOOD, 10), 1.0),
		"Tenth-rank Draw Blood reaches 100% and caps the application chance.")
	var target := make_crit_target(Vector2(960, 690))
	var target_health: Node = target.get_node("HealthComponent")
	target_health.configure(400)
	target_health.invincible_after_hit = 0.0
	skill_test_hit(target, 1)
	skill_test_hit(target, 1)
	var before_ticks: int = target_health.current_health
	target_health.set("_invincible_timer", 5.0)
	for _rank in 25:
		player.call("add_run_weave", Weaves.KEEN_STITCH)
	player.call("_update_bleed", 1.0)
	check(target_health.current_health == before_ticks - 1 and is_equal_approx(float(target_health.get("_invincible_timer")), 5.0),
		"One swing earns one stack per target, and Bleed passes through hit invulnerability without refreshing it.")
	check_latest_damage_number("1", Color("f17d96"), "Bleed uses rose numbers even with guaranteed critical chance.")
	var tick_number := latest_damage_number()
	check(tick_number != null and tick_number.get_theme_font_size("font_size") == 24, "Bleed ticks render smaller than direct hits.")
	player.call("_update_bleed", 3.0)
	check(target_health.current_health == before_ticks - 4, "Draw Blood spends exactly 1% max HP over four ticks at base.")
	target.queue_free()
	room.restart()

	for _rank in 10:
		player.call("add_run_weave", Weaves.DRAW_BLOOD)
	target = make_crit_target(Vector2(960, 690))
	target_health = target.get_node("HealthComponent")
	target_health.configure(70)
	target_health.invincible_after_hit = 0.0
	skill_test_hit(target, 1)
	player.call("_update_bleed", 4.0)
	check(target_health.current_health == 68, "A base Bleed stack on a healthy Threadling deals at least 1 damage after four seconds.")
	check_latest_damage_number("1", Color("f17d96"), "The first Threadling-sized Bleed proc has a visible rose number.")
	player.call("add_run_weave", Weaves.LINGERING_CUT)
	player.set("_attack_sequence", 1)
	skill_test_hit(target, 1)
	var active_bleed: Dictionary = player.get("_bleed_targets")
	check(active_bleed[target.get_instance_id()].pending_ticks == 5, "Lingering Cut adds one tick to each new Bleed stack.")
	player.call("_update_bleed", 5.0)
	check(target_health.current_health == 66, "The longer stack also deals at least 1 damage on a low-health target.")
	player.set("_attack_sequence", 2)
	skill_test_hit(target, 1)
	player.call("_update_bleed", 5.0)
	check(target_health.current_health == 64 and active_bleed[target.get_instance_id()].damage_units == 200,
		"Lingering Cut preserves fractional damage beyond the one-damage minimum.")
	target.queue_free()
	room.restart()

	for _rank in 10:
		player.call("add_run_weave", Weaves.DRAW_BLOOD)
	player.call("add_run_weave", Weaves.OPEN_WOUND)
	target = make_crit_target(Vector2(960, 690))
	target_health = target.get_node("HealthComponent")
	target_health.invincible_after_hit = 0.0
	for swing in 26:
		player.set("_attack_sequence", swing)
		skill_test_hit(target, 1)
	before_ticks = target_health.current_health
	player.call("_update_bleed", 0.15)
	check(target_health.current_health == before_ticks, "Twenty-six active Bleed stacks wait for the first 6× tick.")
	player.call("_update_bleed", 0.02)
	check(target_health.current_health == before_ticks - 65, "Open Wound ticks all 26 stacks at 6× speed.")
	player.call("_update_bleed", 0.50)
	check(target_health.current_health == before_ticks - 260, "Open Wound preserves total damage with more than 25 stacks.")
	target.queue_free()
	room.restart()

	for _rank in 10:
		player.call("add_run_weave", Weaves.DRAW_BLOOD)
	player.call("add_run_weave", Weaves.BLOOD_DEBT)
	var marker := room.spawn_lanes[0].get_child(1) as Marker2D
	var enemy: Node2D = room._spawn_enemy(0, marker.global_position, roaming)
	enemy.health_component.configure(400)
	enemy.health_component.current_health = 6
	var neighbor := make_crit_target(enemy.global_position + Vector2.RIGHT * 60.0)
	var neighbor_health: Node = neighbor.get_node("HealthComponent")
	skill_test_hit(enemy, 2)
	check(enemy.health_component.current_health == 4 and room.defeated_count == 0,
		"The qualifying weapon hit leaves the Threadling alive at Blood Debt's exact threshold.")
	player.call("_update_bleed", 0.0)
	check(enemy.health_component.is_dead and room.defeated_count == 1 and room.run_experience == 2,
		"Blood Debt executes before the first tick and grants normal kill credit and EXP.")
	check(neighbor_health.current_health == neighbor_health.max_health, "Blood Debt leaves nearby targets intact.")
	check_latest_damage_number("4", Color("f17d96"), "The Blood Debt execute uses the Bleed color.")
	await capture("blue-roguelite-blood-debt")
	neighbor.queue_free()
	room.restart()
	check(player.get("_bleed_targets").is_empty(), "Restart clears pending Bleed and fractional damage.")
	room.spawns_paused = previous_spawn_pause


func verify_poison_weaves() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	var opener := room.get_node("HUD/RunPanel/Margin/Rows/DevWeavesButton") as Button
	var picker := room.get_node("HUD/DevWeaves") as Control
	click_button(opener)
	await frames(2)
	var ranks: Dictionary = player.get("weave_ranks")
	for id in [Weaves.VIOLET_WAKE, Weaves.CREEPING_VENOM, Weaves.POTENT_STITCH, Weaves.VENOM_THREAD]:
		var choice := picker.find_child(String(id), true, false) as Button
		var scroll := choice.get_parent().get_parent() as ScrollContainer
		scroll.ensure_control_visible(choice)
		await frames(2)
		click_button(choice)
		click_button(choice)
		var expected_rank := 1 if id == Weaves.VIOLET_WAKE else 2
		check(ranks.get(id) == expected_rank and choice.text.contains("×%d" % expected_rank),
			"Dev Weaves applies and displays %s at its expected rank." % Weaves.WEAVES[id].name)
	click_button(picker.find_child("ResumeButton", true, false) as Button)
	check(Weaves.poison_tick_damage(ranks) == 3 and is_equal_approx(Weaves.bonus(Weaves.VENOM_THREAD, ranks[Weaves.VENOM_THREAD]), 0.4),
		"Venom Thread and Potent Stitch stack their chance and flat damage independently.")
	room.restart()
	for _rank in 8:
		player.call("add_run_weave", Weaves.VENOM_THREAD)
		player.call("add_run_weave", Weaves.CREEPING_VENOM)
	check(ranks[Weaves.VENOM_THREAD] == 5 and is_equal_approx(Weaves.bonus(Weaves.VENOM_THREAD, 5), 1.0)
		and ranks[Weaves.CREEPING_VENOM] == 6 and is_equal_approx(Weaves.bonus(Weaves.CREEPING_VENOM, 6), 0.5),
		"Poison application caps at 100% and its independent spread caps at 50%.")
	var poison = player.get("_poison")
	var target := make_crit_target(Vector2(960, 690))
	var target_health := target.get_node("HealthComponent")
	target_health.invincible_after_hit = 0.0
	var secondary := DamageData.new()
	secondary.source = player
	secondary.amount = 10
	secondary.is_secondary = true
	target_health.apply_damage(secondary)
	check(poison.get("_targets").is_empty(), "Secondary damage cannot seed Poison.")
	skill_test_hit(target, 60)
	poison.advance(0.5, 0.0)
	skill_test_hit(target, 1)
	var before_ticks: int = target_health.current_health
	poison.advance(0.49, 0.0)
	check(target_health.current_health == before_ticks, "Each Poison stack waits one second for its first tick.")
	target_health.set("_invincible_timer", 5.0)
	for _rank in 25:
		player.call("add_run_weave", Weaves.KEEN_STITCH)
	poison.advance(0.01, 0.0)
	check(target_health.current_health == before_ticks - 1 and is_equal_approx(target_health.get("_invincible_timer"), 5.0),
		"Poison's first stack deals flat damage through hit invulnerability and leaves its timer intact.")
	check_latest_damage_number("1", Color("ce9dff"), "Poison damage numbers are violet, even at guaranteed crit chance.")
	poison.advance(3.0, 0.0)
	check(target_health.current_health == before_ticks - 7, "The first stack expires while the second still has one tick left.")
	poison.advance(0.5, 0.0)
	check(target_health.current_health == before_ticks - 8 and poison.get("_targets").is_empty(),
		"Each stack deals four flat ticks regardless of the hit that applied it.")
	target.queue_free()
	room.restart()

	for _rank in 5:
		player.call("add_run_weave", Weaves.VENOM_THREAD)
	var spread_origin := make_crit_target(Vector2(1500, 690))
	var spread_neighbor := make_crit_target(Vector2(1650, 690))
	var spread_chain := make_crit_target(Vector2(1790, 690))
	var spread_far := make_crit_target(Vector2(1990, 690))
	spread_origin.get_node("HealthComponent").invincible_after_hit = 0.0
	skill_test_hit(spread_origin, 1)
	poison.advance(0.4, 1.0)
	skill_test_hit(spread_origin, 1)
	poison.advance(0.6, 1.0)
	var targets: Dictionary = poison.get("_targets")
	var inherited = targets.get(spread_neighbor.get_instance_id())
	check(inherited != null and inherited.stacks.size() == 1 and inherited.stacks[0].ticks_left == 4
		and is_equal_approx(inherited.stacks[0].next_tick, 1.4),
		"Creeping Venom copies the longest remaining stack with its next pulse and expiry intact.")
	poison.advance(0.4, 1.0)
	check(inherited != null and inherited.stacks.size() == 1, "Staggered stacks on one enemy share the spread roll interval.")
	poison.advance(0.6, 1.0)
	check(targets.has(spread_chain.get_instance_id()) and not targets.has(spread_far.get_instance_id()),
		"A copied stack can spread again within range.")
	for fixture in [spread_origin, spread_neighbor, spread_chain, spread_far]:
		fixture.queue_free()
	room.restart()

	for _rank in 5:
		player.call("add_run_weave", Weaves.VENOM_THREAD)
	player.call("add_run_weave", Weaves.POTENT_STITCH)
	player.call("add_run_weave", Weaves.VIOLET_WAKE)
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.THREADLING, Vector2(985, 690), roaming)
	var center: Vector2 = enemy.get_node("Hurtbox").global_position
	var neighbor := make_crit_target(center + Vector2(90, 0))
	var other_in_cloud := make_crit_target(center + Vector2(-70, 0))
	var outside_first_cloud := make_crit_target(center + Vector2(210, 0))
	var neighbor_health := neighbor.get_node("HealthComponent")
	var inside_health := other_in_cloud.get_node("HealthComponent")
	var outside_health := outside_first_cloud.get_node("HealthComponent")
	enemy.health_component.current_health = 2
	skill_test_hit(enemy, 1)
	poison.advance(0.2, 0.0)
	neighbor_health.current_health = 4
	skill_test_hit(neighbor, 1)
	poison.advance(0.8, 0.0)
	var clouds: Array = poison.get("_clouds")
	check(enemy.health_component.is_dead and room.defeated_count == 1 and room.run_experience == 2,
		"A lethal Poison tick earns normal Threadling kill credit and EXP.")
	check(clouds.size() == 1 and clouds[0].stacks[0].ticks_left == 3 and clouds[0].visual.is_visible_in_tree()
		and clouds[0].visual.global_position.is_equal_approx(center),
		"Violet Wake is centered on the kill and preserves the three remaining ticks.")
	await capture("blue-shore-violet-wake")
	poison.advance(1.0, 0.0)
	check(neighbor_health.is_dead and clouds.size() == 2 and inside_health.current_health == 999 and outside_health.current_health == 1000,
		"The wake pulses at half strength within its area and creates a new wake from a poisoned victim.")
	poison.advance(0.2, 0.0)
	check(outside_health.current_health == 999, "A chained wake reaches outside the first cloud's radius.")
	room.restart()
	check(targets.is_empty() and clouds.is_empty() and player.find_children("VioletWake*", "Sprite2D", false, false).all(
		func(visual: Sprite2D) -> bool: return not visual.visible), "Retry clears pending Poison and miasma immediately.")
	for fixture in [neighbor, other_in_cloud, outside_first_cloud]:
		fixture.queue_free()

	for _rank in 5:
		player.call("add_run_weave", Weaves.VENOM_THREAD)
	player.call("add_run_weave", Weaves.VIOLET_WAKE)
	target = make_crit_target(Vector2(1020, 690))
	target_health = target.get_node("HealthComponent")
	target_health.current_health = 5
	neighbor = make_crit_target(Vector2(1080, 690))
	neighbor_health = neighbor.get_node("HealthComponent")
	neighbor_health.current_health = 1
	skill_test_hit(target, 1)
	poison.advance(4.0, 0.0)
	check(clouds.size() == 1 and clouds[0].stacks[0].ticks_left == 1, "Poison's final tick still leaves one Violet Wake pulse.")
	poison.advance(1.0, 0.0)
	check(neighbor_health.is_dead and clouds.is_empty(), "The final half pulse deals 1 damage and an unpoisoned victim creates no wake.")
	for fixture in [target, neighbor]:
		fixture.queue_free()
	room.restart()

	for _rank in 5:
		player.call("add_run_weave", Weaves.VENOM_THREAD)
	for _rank in 2:
		player.call("add_run_weave", Weaves.POTENT_STITCH)
	player.call("add_run_weave", Weaves.VIOLET_WAKE)
	target = make_crit_target(Vector2(960, 690))
	target_health = target.get_node("HealthComponent")
	skill_test_hit(target, 1)
	before_ticks = target_health.current_health
	paused = true
	await frames(70)
	check(target_health.current_health == before_ticks, "Pausing the run freezes pending Poison ticks.")
	paused = false
	await frames(68)
	check(target_health.current_health == before_ticks - 3, "The live player applies stacked Potent Stitch damage on the Poison timer.")
	hit(target.get_node("Hurtbox"), 2000, null)
	await frames(3)
	check(target_health.is_dead and clouds.size() == 1 and clouds[0].stacks[0].ticks_left == 3,
		"A direct kill from another source transfers the three ticks remaining on the poisoned enemy.")
	var fresh := make_crit_target(Vector2(1300, 690))
	var fresh_health: Node = fresh.get_node("HealthComponent")
	fresh_health.current_health = 1
	skill_test_hit(fresh, 1)
	check(fresh_health.is_dead and clouds.size() == 2 and clouds[1].stacks[0].ticks_left == 4,
		"A killing hit that applies Poison carries all four ticks into Violet Wake.")
	for _rank in 10:
		player.call("add_run_weave", Weaves.DRAW_BLOOD)
	player.call("add_run_weave", Weaves.BLOOD_DEBT)
	var execute := make_crit_target(Vector2(1500, 690))
	var execute_health: Node = execute.get_node("HealthComponent")
	execute_health.configure(400)
	execute_health.current_health = 6
	skill_test_hit(execute, 2)
	player.call("_update_bleed", 0.0)
	check(execute_health.is_dead and clouds.size() == 3 and clouds[2].stacks[0].ticks_left == 4,
		"Blood Debt executes the poisoned target and Violet Wake carries all its remaining ticks.")
	var expired := make_crit_target(Vector2(1800, 690))
	skill_test_hit(expired, 1)
	poison.advance(4.0, 0.0)
	hit(expired.get_node("Hurtbox"), 2000, null)
	check(clouds.is_empty(), "An enemy with expired Poison still dies without leaving a wake.")
	for fixture in [fresh, execute, expired]:
		fixture.queue_free()
	target.queue_free()
	room.restart()
	room.spawns_paused = previous_spawn_pause


func seed_normal_hit() -> void:
	var rng: RandomNumberGenerator = player.get("_crit_rng")
	var probe := RandomNumberGenerator.new()
	probe.seed = 1
	while probe.randf() < float(player.call("_crit_chance")):
		probe.seed += 1
	rng.seed = probe.seed


func verify_base_attack_weaves() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var stats_before: Dictionary = player.call("get_run_inventory_snapshot")
	await pick_test_weave(Weaves.REINFORCED_THREAD)
	await pick_test_weave(Weaves.FOLLOW_THROUGH)
	await pick_test_weave(Weaves.FIRST_AND_FINAL_CUT)
	var stats_after: Dictionary = player.call("get_run_inventory_snapshot")
	check(is_equal_approx(stats_after.base_attack_damage, stats_before.base_attack_damage * 1.05)
		and is_equal_approx(stats_after.skill_damage, stats_before.skill_damage),
		"Reinforced Thread increases base attack damage in the run stats and leaves Skill Damage at its previous value.")

	var enemy := make_crit_target(Vector2(1800, 700))
	var other := make_crit_target(Vector2(1900, 700))
	player.call("_begin_ground_combo_attack", &"forward")
	check(foundation_test_hit(enemy, 800) == 142 and foundation_test_hit(other, 200) == 142,
		"First and Final Cut uses pre-hit health and includes both the 80% and 20% thresholds.")
	player.call("_begin_ground_combo_attack", &"forward")
	check(foundation_test_hit(enemy, 500) == 105, "A second landed swing in mid-health uses the Reinforced Thread bonus alone.")
	player.call("_begin_ground_combo_attack", &"forward")
	check(foundation_test_hit(enemy, 500) == 147 and foundation_test_hit(other, 500) == 147,
		"Follow Through boosts both targets on the third swing and counts a multi-hit swing only once.")
	player.call("_begin_ground_combo_attack", &"forward")
	check(foundation_test_hit(enemy, 799) == 105 and foundation_test_hit(other, 201) == 105,
		"Follow Through rolls over and First and Final Cut excludes targets just outside both thresholds.")
	player.set("current_attack_is_special", true)
	enemy.global_position = player.call("_get_neutral_special_ground_contact_position")
	check(foundation_test_hit(enemy, 800) == 100, "Base attack Weaves leave the damage of a skill hit unchanged.")
	enemy.queue_free()
	other.queue_free()
	await verify_echo_strike()
	room.restart()
	room.spawns_paused = previous_spawn_pause


func foundation_test_hit(enemy: Node2D, starting_hp: int) -> int:
	seed_normal_hit()
	var hurtbox := enemy.get_node("Hurtbox") as Area2D
	hurtbox.health_component.configure(1000)
	hurtbox.health_component.current_health = starting_hp
	var hitbox: Area2D = player.get("attack_hitbox")
	var damage := DamageData.new()
	damage.amount = 100
	damage.is_melee = true
	damage.hit_pause = 0.0
	hitbox.damage = damage
	hitbox.enable()
	hitbox._on_area_entered(hurtbox)
	hitbox.disable()
	return starting_hp - hurtbox.health_component.current_health


func verify_echo_strike() -> void:
	room.restart()
	await move_to(Vector2(700, 730))
	await pick_test_weave(Weaves.ECHO_STRIKE)
	await pick_test_weave(Weaves.REINFORCED_THREAD)
	await pick_test_weave(Weaves.REINFORCED_THREAD)
	await pick_test_weave(Weaves.FIRST_AND_FINAL_CUT)
	var enemy := make_crit_target(Vector2(1800, 700))
	var other := make_crit_target(Vector2(1900, 700))
	var newcomer := make_crit_target(Vector2(2000, 700))
	for target in [enemy, other, newcomer]:
		var hurtbox := target.get_node("Hurtbox") as Area2D
		hurtbox.collision_layer = 2
		var collider := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 10.0
		collider.shape = circle
		hurtbox.add_child(collider)

	player.set("last_direction", 1)
	player.call("_begin_ground_combo_attack", &"forward")
	var hitbox: Area2D = player.get("attack_hitbox")
	for _tick in 28:
		if hitbox.active:
			break
		await frames(1)
	check(hitbox.active, "The Echo Strike test reaches the real combo hit window.")
	if not hitbox.active:
		for target in [enemy, other, newcomer]:
			target.queue_free()
		return
	var collision := player.get("attack_collision_polygon") as CollisionPolygon2D
	var points := collision.polygon
	var inside := (points[0] + points[1] + points[2]) / 3.0
	enemy.global_position = collision.to_global(inside)
	other.global_position = collision.to_global(inside * 1.15)
	var expected_echo := roundi(hitbox.damage.amount * 1.10 * 0.40)
	var expected_swing := roundi(roundi(hitbox.damage.amount * 1.10) * 1.35)
	for target in [enemy, other]:
		seed_normal_hit()
		hitbox._on_area_entered(target.get_node("Hurtbox"))
	var enemy_health := enemy.get_node("HealthComponent")
	var other_health := other.get_node("HealthComponent")
	var newcomer_health := newcomer.get_node("HealthComponent")
	check(enemy_health.current_health == 1000 - expected_swing and other_health.current_health == 1000 - expected_swing,
		"The original swing lands on both targets with the full-health bonus.")
	var echo_point := enemy.global_position
	var echo := player.find_child("EchoStrikeReplay*", false, false) as Sprite2D
	check(echo != null and echo.texture is ViewportTexture and is_equal_approx(echo.modulate.a, 0.5),
		"Echo Strike uses a half-opacity replay of the equipped model.")
	var echo_origin := echo.global_position if echo else Vector2.ZERO
	var echo_rig := echo.find_children("*", "AnimationPlayer", true, false) if echo else []
	var replay := echo_rig[0] as AnimationPlayer if not echo_rig.is_empty() else null
	var first_pose := replay.current_animation_position if replay else -1.0
	player.global_position -= Vector2(380, 0)
	await frames(5)
	other.global_position = Vector2(1900, 700)
	newcomer.global_position = echo_point
	check(enemy_health.current_health == 1000 - expected_swing and newcomer_health.current_health == 1000,
		"Echo Strike waits before applying damage.")
	await frames(13)
	check(enemy_health.current_health == 1000 - expected_swing - expected_echo
		and other_health.current_health == 1000 - expected_swing
		and newcomer_health.current_health == 1000 - expected_echo,
		"One echo repeats the original area for 40% of reinforced base damage and hits the enemies there at that moment.")
	check(is_instance_valid(echo) and echo.visible and echo.global_position.is_equal_approx(echo_origin)
		and replay and replay.current_animation_position > first_pose,
		"The replay animates in place where the original swing landed after the player moves away.")
	if DisplayServer.get_name() != "headless" and is_instance_valid(echo):
		await RenderingServer.frame_post_draw
		var image := echo.texture.get_image()
		check(image != null and image.get_used_rect().has_area(), "The replay renders the equipped character.")
	await capture("blue-roguelite-echo-strike")
	for target in [enemy, other, newcomer]:
		target.queue_free()


func verify_weave_combat() -> void:
	var ground_speed: float = player.get("ground_combo_playback_speed")
	var base_timing := await measure_attack(false, ground_speed)
	var stacked_timing := await measure_attack(false, ground_speed, 3)
	check(base_timing.x > 0 and stacked_timing.x > 0 and stacked_timing.x < base_timing.x and stacked_timing.y < base_timing.y,
		"Three Quick Stitch ranks advance the actual hit window and recovery (%s → %s)." % [base_timing, stacked_timing])

	room.restart()
	await move_to(Vector2(700, 730))
	await pick_test_weave(Weaves.REINFORCED_THREAD)
	await pick_test_weave(Weaves.REINFORCED_THREAD)
	await pick_test_weave(Weaves.WEIGHTLESS_EDGE)
	await pick_test_weave(Weaves.WEIGHTLESS_EDGE)
	await pick_test_weave(Weaves.WOVEN_MOMENTUM)
	await pick_test_weave(Weaves.WOVEN_MOMENTUM)
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(1370, 790), roaming)
	enemy.get_node("StateMachine").set_physics_process(false)
	check(weave_test_hit(enemy) == 110, "Two Reinforced Thread ranks add 10% actual damage on the ground.")

	action(&"Jump", true)
	await frames(5)
	action(&"Jump", false)
	check(not player.is_on_floor() and weave_test_hit(enemy) == 135,
		"Two Weightless Edge ranks add 25% damage in the air alongside Reinforced Thread.")
	await move_to(Vector2(700, 730))
	action(&"Dash", true)
	await frames(3)
	action(&"Dash", false)
	check(float(player.get("weave_empowerment_left")) > 0.0, "A real dash arms Woven Momentum.")
	var enemy_hurtbox := enemy.get_node("Hurtbox") as Area2D
	enemy_hurtbox.health_component.current_health = 0
	enemy_hurtbox.health_component.is_dead = true
	var hitbox: Area2D = player.get("attack_hitbox")
	hitbox.enable()
	hitbox._on_area_entered(enemy_hurtbox)
	hitbox.disable()
	check(float(player.get("weave_empowerment_left")) > 0.0, "A rejected hit keeps Woven Momentum armed.")
	check(weave_test_hit(enemy) == 200 and is_zero_approx(player.get("weave_empowerment_left")) and
		float(player.get("weave_cooldown_left")) > 0.0, "Woven Momentum rank II adds 90% to the next landed hit and starts its cooldown.")
	player.call("report_momentum_action", &"Grapple")
	check(is_zero_approx(player.get("weave_empowerment_left")) and weave_test_hit(enemy) == 110,
		"Woven Momentum cannot rearm during cooldown or power a second hit.")
	await create_timer(3.1).timeout
	player.call("report_momentum_action", &"Pogo")
	check(float(player.get("weave_empowerment_left")) > 0.0, "A pogo rearms Woven Momentum after the cooldown.")
	await create_timer(4.1).timeout
	check(is_zero_approx(player.get("weave_empowerment_left")), "Unused Woven Momentum expires after four seconds.")
	room.restart()


func weave_test_hit(enemy: Node2D) -> int:
	seed_normal_hit()
	var hurtbox := enemy.get_node("Hurtbox") as Area2D
	hurtbox.health_component.configure(1000)
	var hitbox: Area2D = player.get("attack_hitbox")
	var damage := DamageData.new()
	damage.amount = 100
	damage.hit_pause = 0.0
	hitbox.damage = damage
	hitbox.enable()
	hitbox._on_area_entered(hurtbox)
	hitbox.disable()
	return 1000 - hurtbox.health_component.current_health


func verify_combat_hud() -> void:
	room.restart()
	await move_to(Vector2(790, 730))
	var settings := root.get_node("GameplaySettings")
	var previous_mode: int = settings.enemy_health_bar_mode
	settings.enemy_health_bar_mode = settings.EnemyHealthBars.ON_HIT
	settings.gameplay_settings_changed.emit()
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(1150, 800), roaming)
	enemy.get_node("StateMachine").set_physics_process(false)
	var bar := enemy.get_node("EnemyHealthBar") as Node2D
	check(not bar.visible and bar.position.y < -150.0, "On Hit starts hidden and anchors above Loomkin's head.")
	check(hit(enemy.get_node("Hurtbox"), 20, player), "A hit reaches the enemy health component.")
	check(bar.visible and bar.get("_health_ratio") < 1.0, "On Hit shows the enemy's actual remaining health.")
	await create_timer(bar.get("visible_duration") + bar.get("fade_duration") + 0.25).timeout
	check(not bar.visible, "On Hit fades after the damage window.")

	settings.enemy_health_bar_mode = settings.EnemyHealthBars.ALWAYS
	settings.gameplay_settings_changed.emit()
	var threadling: Node2D = room._spawn_enemy(room.EnemyRole.THREADLING, Vector2(980, 735), roaming)
	threadling.get_node("StateMachine").set_physics_process(false)
	var threadling_bar := threadling.get_node("EnemyHealthBar") as Node2D
	check(bar.visible and threadling_bar.visible and threadling_bar.position.y < -90.0,
		"Always shows existing and untouched enemies above their heads.")
	settings.enemy_health_bar_mode = settings.EnemyHealthBars.OFF
	settings.gameplay_settings_changed.emit()
	check(not bar.visible and not threadling_bar.visible, "Off hides visible health bars immediately.")
	settings.enemy_health_bar_mode = settings.EnemyHealthBars.ALWAYS
	settings.gameplay_settings_changed.emit()
	check(hit(threadling.get_node("Hurtbox"), 1000, player) and not threadling_bar.visible,
		"A dead enemy's bar hides in Always mode.")
	var xp: Control = room.combat_hud.experience_arc
	check(is_equal_approx(xp.get("progress"), 0.25), "A normal Threadling adds 2 of 8 EXP to the crescent.")
	key(KEY_Y)
	await frames(2)
	key(KEY_1)
	await frames(2)
	check(is_equal_approx(xp.get("progress"), 0.25) and room.earned_weaves == 0 and room.experience_to_next_weave() == 8,
		"An on-demand Weave leaves earned EXP and the first reward cost in place.")
	room._retire_actor(enemy)
	enemy = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(1100, 800), roaming)
	enemy.get_node("StateMachine").set_physics_process(false)

	var health_bar: Control = room.combat_hud.health_bar
	var valid_polygons := true
	for width in [1.1, 2.0, 4.0, 8.0, 16.0, 40.0, 390.0]:
		var rect := Rect2(Vector2(220.91, 105.0), Vector2(width, 16.0))
		var radius := minf(8.0, width * 0.49 if width < 16.0 else 16.0 * 0.49)
		var points: PackedVector2Array = health_bar.call("_make_rounded_rect_points", rect, radius)
		valid_polygons = valid_polygons and not Geometry2D.triangulate_polygon(points).is_empty()
	check(valid_polygons, "Rounded bar polygons triangulate at narrow, capsule and full widths.")
	var run_max_health: int = health.max_health
	health.configure(250)
	health.current_health = 224
	health.health_changed.emit(224, 250)
	await create_timer(0.30).timeout
	check(health_bar.get("health_per_layer") == 100 and is_equal_approx(health_bar.get("_display_health"), 224.0),
		"The player bar displays real health in 100 HP layers.")
	await capture("blue-roguelite-stacked-health-exp")
	var damage := DamageData.new()
	damage.amount = 126
	damage.hit_pause = 0.0
	check(health.apply_damage(damage) and health.current_health == 98 and not health.is_dead,
		"Damage can cross multiple visual layers and leave the player alive on the base layer.")
	await create_timer(0.10).timeout
	var draining: float = health_bar.get("_display_health")
	check(draining > 98.0 and draining < 224.0, "Displayed health drains through the layers.")
	await create_timer(0.20).timeout
	check(is_equal_approx(health_bar.get("_display_health"), 98.0), "The damage animation reaches the actual HP total.")
	health.current_health = 1
	health.health_changed.emit(1, 250)
	await create_timer(0.30).timeout
	check(not health.is_dead and is_equal_approx(health_bar.get("_display_health"), 1.0), "One HP remains visible and alive.")
	await capture("blue-roguelite-one-health")
	damage.amount = 1
	check(health.apply_damage(damage) and health.is_dead, "The player dies when the final base HP depletes.")
	await frames(4)
	health.configure(run_max_health)

	var options := (load("res://Src/UI/Options/options_panel.tscn") as PackedScene).instantiate() as Control
	room.get_node("HUD").add_child(options)
	options.call("_select_tab", 2, true)
	await frames(3)
	var stepper := options.get_node("Pages/Gameplay/Rows/EnemyHealthBars")
	check(stepper.visible and stepper.get("value_text") == "ALWAYS" and stepper.get("_options") == ["OFF", "ON HIT", "ALWAYS"],
		"Gameplay Options exposes all three health-bar modes and reflects the selected mode.")
	await capture("blue-roguelite-health-options")
	options.queue_free()
	settings.enemy_health_bar_mode = previous_mode
	settings.gameplay_settings_changed.emit()
	room.restart()


func verify_elite_scaling() -> void:
	verify_elite_rolls()
	room.placed_enemies = false
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(790, 730))
	var role: int = room.EnemyRole.LOOMKIN
	var stock: Resource = load("res://Src/Enemies/Loomkin/loomkin_stats.tres")
	var original_health: int = stock.get("max_health")
	var original_damage: int = stock.get("attack_damage")
	room.pressure_time = 1200.0
	var at_twenty := spawn_test_elite(role, 0, Vector2(930, 815))
	check(at_twenty.stats.max_health == 204, "The extra HP ramp leaves Loomkin HP unchanged through 20 minutes.")
	room._retire_actor(at_twenty)
	room.pressure_time = 3000.0
	var at_fifty := spawn_test_elite(room.EnemyRole.TENSIONER, 4, Vector2(1150, 802))
	var base_tensioner: Resource = load("res://Src/Enemies/Tensioner/tensioner_stats.tres")
	check(at_fifty.health_component.max_health == 1331
		and at_fifty.stats.attack_damage == roundi(float(base_tensioner.get("attack_damage")) * 2.2 * 1.68),
		"A red Tensioner spawns with 1,331 HP and its original damage scaling at 50 minutes.")
	room._retire_actor(at_fifty)
	room.pressure_time = 1800.0
	var normal: Node2D = spawn_test_elite(role, 0, Vector2(930, 815))
	check(normal.get_node("Visuals/Sprite2D").material == null and normal.stats.max_health > original_health and
		normal.stats.attack_damage > original_damage, "Unoutlined enemies still gain health and damage from the clock.")
	var previous: Node2D = normal
	for tier in range(1, 5):
		var elite: Node2D = spawn_test_elite(role, tier, Vector2(930 + 175 * tier, 805))
		var outline := elite.get_node("Visuals/Sprite2D").material as ShaderMaterial
		check(elite.get_meta(&"roguelite_elite_tier") == tier and outline != null and
			outline.get_shader_parameter(&"outline_color") == room.ELITE_COLORS[tier - 1],
			"Tier %d keeps its own outline on the live sprite." % tier)
		check(elite.stats.max_health > previous.stats.max_health and elite.stats.attack_damage > previous.stats.attack_damage,
			"Tier %d adds actual health and damage above the previous tier at the same time." % tier)
		previous = elite
	check(stock.get("max_health") == original_health and stock.get("attack_damage") == original_damage,
		"Elite spawns preserve the authored enemy stats.")
	await capture("blue-roguelite-elite-tiers")
	room._clear_actors(roaming)
	var tensioner: Node2D = spawn_test_elite(room.EnemyRole.TENSIONER, 4, Vector2(1150, 802))
	await frames(10)
	var missile: Node2D = tensioner.thread_missile_scene.instantiate()
	var original_projectile_damage: int = missile.damage_amount
	roaming.add_child(missile)
	missile.global_position = tensioner.global_position + Vector2(-120, -215)
	missile.launch(Vector2(-480, -350), tensioner)
	await frames(2)
	check(missile.flight_fps == 0.0 and missile.has_node("Sprite2D/Ivory"), "Tensioner's missile has a static ivory silhouette.")
	await capture("blue-roguelite-ivory-missile")
	check(missile.damage_amount > original_projectile_damage, "Elite Tensioner missiles carry the same difficulty scaling.")
	check(room._live_enemies(roaming).size() == 1, "Projectile nodes do not consume spawn slots.")
	room._retire_actor(tensioner)
	check(missile.source == null, "An airborne missile releases its source when the spawner retires its Tensioner.")


func verify_elite_rolls() -> void:
	var flyer: int = room.EnemyRole.THREADLING
	var sword: int = room.EnemyRole.LOOMKIN
	var heavy: int = room.EnemyRole.TENSIONER
	check(is_equal_approx(room.elite_roll_chance(room.EnemyRole.SNAGBACK, 1, 360.0), 0.30),
		"Snagback green-tier midpoint sits between Loomkin and Tensioner at six minutes.")
	check(is_equal_approx(room.elite_roll_chance(sword, 1, 300.0), 0.30) and
		is_equal_approx(room.elite_roll_chance(sword, 1, 420.0), 0.60) and
		is_zero_approx(room.elite_roll_chance(sword, 2, 420.0)),
		"Loomkin reach 30% green at five minutes and 60% at seven before blue unlocks.")
	check(room.elite_roll_chance(flyer, 2, 300.0) > 0.10 and is_zero_approx(room.elite_roll_chance(heavy, 1, 300.0)),
		"The flyer reaches blue while the heavy enemy still rolls as normal.")
	check(is_zero_approx(room.elite_roll_chance(heavy, 4, 1560.0)) and
		is_equal_approx(room.elite_roll_chance(heavy, 4, 1680.0), 0.10),
		"Red heavies unlock after 26 minutes and have 10% odds at 28.")

	var sample := RandomNumberGenerator.new()
	sample.seed = 27
	var late_counts := PackedInt32Array([0, 0, 0, 0, 0])
	var early_counts := PackedInt32Array([0, 0, 0, 0, 0])
	for _draw in 10000:
		var early: int = room.roll_elite_tier(sword, 300.0, sample)
		var late: int = room.roll_elite_tier(sword, 3600.0, sample)
		early_counts[early] += 1
		late_counts[late] += 1
	check(absi(early_counts[1] - 3000) < 160 and early_counts[0] + early_counts[1] == 10000,
		"At five minutes the actual Loomkin rolls are about 30% green and otherwise unoutlined.")
	var expected := PackedInt32Array([1232, 1848, 2520, 2400, 2000])
	var varied := true
	for tier in late_counts.size():
		varied = varied and absi(late_counts[tier] - expected[tier]) < 160
	check(varied, "Late cascade rolls retain normal, green, blue, yellow, and red enemies (%s)." % str(late_counts))


func spawn_test_elite(role: int, tier: int, point: Vector2) -> Node2D:
	var test_rng := RandomNumberGenerator.new()
	for seed_value in range(1, 256):
		test_rng.seed = seed_value
		if room.roll_elite_tier(role, room.pressure_time, test_rng) == tier:
			room.elite_rng.seed = seed_value
			return room._spawn_enemy(role, point, roaming)
	check(false, "A deterministic seed exists for elite tier %d." % tier)
	return room._spawn_enemy(role, point, roaming)


func verify_threadling_range() -> void:
	var previous_spawn_pause: bool = room.spawns_paused
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(700, 730))
	var stock_health: int = health.max_health
	health.configure(10000)
	var enemy: Node2D = room._spawn_enemy(room.EnemyRole.THREADLING, player.global_position + Vector2(405, -105), roaming)
	var sprite := enemy.get_node("Visuals/Sprite2D") as Sprite2D
	for _tick in range(48):
		if enemy.get("_playing_attack"):
			break
		await physics_frame
	var locked_position := enemy.global_position
	var aim: Vector2 = enemy.get("_shot_direction")
	check(enemy.get("_playing_attack") and sprite.frame <= 13
		and absf(locked_position.x - player.global_position.x) > 350.0 and aim.y > 0.0,
		"The Threadling commits to a diagonal shot from beyond melee range.")
	var projectile: Node2D
	for _tick in 50:
		projectile = roaming.find_child("ThreadlingBolt*", false, false) as Node2D
		if projectile:
			break
		await physics_frame
	check(is_instance_valid(projectile) and projectile.get("velocity").normalized().is_equal_approx(aim)
		and enemy.global_position.is_equal_approx(locked_position) and not enemy.get_node("AttackHitbox").active,
		"The flyer holds its windup position and launches a bolt along the locked aim.")
	await capture("blue-roguelite-threadling-bolt")
	await frames(20)
	check(int(enemy.get("_current_frame")) >= 23 and sprite.frame <= 13,
		"The bolt recovery plays only clean poses from before the baked beam.")
	for _tick in 65:
		if health.current_health < health.max_health:
			break
		await physics_frame
	check(health.current_health < health.max_health and absf(enemy.global_position.x - player.global_position.x) > 350.0,
		"The live projectile damages the player from across the landing.")
	health.configure(stock_health)
	room.restart()
	room.spawns_paused = previous_spawn_pause


func verify_enemy_spacing() -> void:
	room.placed_enemies = false
	room.spawns_paused = true
	room.restart()
	await move_to(Vector2(600, 730))
	var variants: Dictionary = {}
	var aligns_with_sprite := true
	for _spawn in range(24):
		var candidate: Node2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(850, 790), roaming)
		var visuals := candidate.get_node("Visuals") as Node2D
		var hurt := candidate.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
		var size := visuals.scale.y
		variants[size] = true
		aligns_with_sprite = aligns_with_sprite and is_equal_approx(hurt.shape.size.x, 145.0 * size)
		room._retire_actor(candidate)
	check(variants.size() == 3 and aligns_with_sprite, "Smaller, normal and larger spawns resize their hurtboxes with the artwork.")
	var loomkin: CharacterBody2D = room._spawn_enemy(room.EnemyRole.LOOMKIN, Vector2(800, 790), roaming)
	var tensioner: CharacterBody2D = room._spawn_enemy(room.EnemyRole.TENSIONER, Vector2(1080, 790), roaming)
	loomkin.get_node("StateMachine").set_physics_process(false)
	tensioner.get_node("StateMachine").set_physics_process(false)
	await frames(2)
	var collision := tensioner.move_and_collide(Vector2(-250, 0))
	var left_shape := loomkin.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	var right_shape := tensioner.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	var total_half_width: float = (left_shape.shape.size.x + right_shape.shape.size.x) * 0.5
	var overlap := total_half_width - absf(left_shape.global_position.x - right_shape.global_position.x)
	check(collision != null and collision.get_collider() == loomkin and overlap <= 6.0,
		"Enemy bodies stop each other before their hurtboxes deeply overlap.")
	var stab_fps: float = loomkin._get_attack_fps()
	check(stab_fps < 40.0 and is_equal_approx(loomkin.stats.attack_windup * stab_fps, 18.0),
		"Loomkin's slower stab still starts damage on the authored thrust frame.")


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
	check(painting.texture.resource_path.ends_with("chamber_terrain.png") and
		painting.texture.get_size() == Vector2(6390, 2300) and painting.position == Vector2(-240, -330) and not painting.centered,
		"The chamber painting lines up with the 1:1 blockout canvas.")
	var rear_grass := room.get_node("FoliageStamps/BackFoliage") as Node2D
	var front_grass := room.get_node("FoliageStamps/FrontFoliage") as Node2D
	check(rear_grass.z_index < player.z_index and player.z_index < front_grass.z_index and front_grass.z_index < painting.z_index,
		"Grass frames the player while painted terrain can occlude grass roots and feet.")
	var front_mask := front_grass.material as ShaderMaterial
	check(front_grass.get("terrain_ink") == painting and front_mask.get_shader_parameter(&"terrain_ink") == painting.texture,
		"Foreground grass uses the painted terrain alpha to cover its roots.")
	check(rear_grass.get_child_count() > 0 and front_grass.get_child_count() > 0,
		"The authored foliage is present on both sides of the player.")
	var paint_image := painting.texture.get_image()
	check(paint_image.get_pixel(3180, 150).a == 0.0 and paint_image.get_pixel(570, 1210).a > 0.9,
		"The chamber terrain is opaque and its open space shows the parallax behind it.")
	var far := room.get_node("RogueliteTestParallax/FarCavern") as Parallax2D
	var mid := room.get_node("RogueliteTestParallax/MidRockPillars") as Parallax2D
	var near := room.get_node("RogueliteTestParallax/NearCeiling") as Parallax2D
	check(far.is_visible_in_tree() and mid.is_visible_in_tree() and near.is_visible_in_tree() and
		far.scroll_scale.x < mid.scroll_scale.x and mid.scroll_scale.x < near.scroll_scale.x and
		far.get_node("Art").texture.resource_path.ends_with("chamber_far.png") and
		mid.get_node("Art").texture.resource_path.ends_with("chamber_mid.png") and
		near.get_node("Art").texture.resource_path.ends_with("chamber_near.png"),
		"The chamber artwork uses three visible parallax speeds.")
	var water: Node2D = room.get_node("Volumes/CisternWater")
	var air_pocket: Node2D = room.get_node("Volumes/CisternExitAir")
	check(room.is_editable_instance(water) and room.is_editable_instance(air_pocket) and air_pocket.get("air_pocket"),
		"The cistern and its dry pocket expose their polygons in the editor.")
	var fill := water.get_node("WaterPreviewFill") as Polygon2D
	var material := fill.material as ShaderMaterial
	check(water.get("lake_presentation") and water.get("painted_surface") and water.has_node("LakeReflectionCapture") and
		material.shader.resource_path.ends_with("polygon_lake.gdshader"), "The swimmable cistern uses the reflective Blue lake presentation.")
	var immersion := water.get_node("WaterImmersionTint") as Node2D
	var ripples := water.get_node("WaterMovementRipples") as Node2D
	check(player.z_index < immersion.z_index and immersion.z_index < ripples.z_index and ripples.z_index < painting.z_index,
		"The lake tints submerged actors while the terrain covers the water and ripples.")


func key(code: Key, pressed := true, shift_pressed := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = shift_pressed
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
	viewport.size = Vector2i(6390, 2300)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.canvas_transform = Transform2D(0.0, Vector2(240, 330))
	for layer_name in ["BlockoutBackdrop", "Geometry", "Volumes"]:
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
