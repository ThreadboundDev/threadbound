extends SceneTree

const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const TITLE := "res://Src/UI/MainMenu/main_menu.tscn"
const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_verify.call_deferred()


func _check_default_art(stage: String) -> void:
	var art = current_scene.get("woven")
	_check(art != null and art.active and art.kit.is_visible_in_tree() and not art.painted.visible
			and art.entrances.size() == 3 and art.near_banks.size() == 4,
			stage+" uses the woven chamber and all four gates.")
	_check(art != null and art.look.mode == art.look.DEEP_INK and art.look.ink == 1
			and art.look._paint == 1 and is_instance_valid(art.look._cut) and art.look._cut.visible,
			stage+" uses AB with Shuttle and the bold outline.")


func _verify() -> void:
	# This launches New Journey, which resets the profile passed to Godot.
	if not OS.get_environment("THREADBOUND_ISOLATED_DEMO_TEST") == "1":
		push_error("Use a dedicated APPDATA and LOCALAPPDATA profile for this verifier.")
		quit(2)
		return

	if change_scene_to_file(TITLE) != OK:
		quit(2)
		return
	await scene_changed
	current_scene.call("_start_new_journey")
	await scene_changed
	_check(current_scene.scene_file_path == DEMO, "New Journey opens painted Demo 2.0.")
	var run = current_scene.get_node_or_null("Run")
	if not run or not is_instance_valid(run.player) or not run.weave_offer:
		push_error("Painted run, player or HUD failed to initialize.")
		quit(2)
		return

	var welcome = current_scene.get_node_or_null("PlaytestWelcome")
	if is_instance_valid(welcome):
		welcome.begin_button.pressed.emit()
		await create_timer(0.4, true).timeout
	await _frames(3)
	_check_default_art("New Journey")
	_check(run.pressure_time == 0.0, "Opening Chamber holds the combat clock at zero.")
	_check(run.experience_to_next_weave() == 8, "The first Weave takes 8 EXP.")
	_check(run._dev_weave_buttons.size() == Weaves.WEAVES.size() and run._dev_weave_buttons.has(Weaves.BLADE_WAVE),
		"Dev Weaves contains the full catalog and Blade Wave.")
	_check(is_equal_approx(PlayerStats.get_resistance_mitigation_for(200), 2.0 / 3.0),
		"Armor above 99 uses uncapped, diminishing mitigation.")

	for path in [
		"WorldArt/CentralChamber/Enemies",
		"WorldArt/Rooms/RedWing",
		"WorldArt/Rooms/YellowWing/EnemyEncounter",
	]:
		var encounter := current_scene.get_node(path)
		_check(not get_nodes_in_group(&"enemies").any(func(enemy: Node) -> bool: return encounter.is_ancestor_of(enemy)),
			"Regular enemies are spawned at runtime in %s." % path)

	await _verify_chamber_experience(run)

	var dev_button := run.controls.get_parent().get_node("DevWeavesButton") as Button
	dev_button.pressed.emit()
	_check(paused and run._dev_weave_picker.visible, "Dev Weaves opens and pauses the run.")
	for _rank in 2:
		run._dev_weave_buttons[Weaves.KEEN_STITCH].pressed.emit()
	_check(run.player.weave_ranks.get(Weaves.KEEN_STITCH) == 2, "Dev Weaves adds repeated ranks.")
	var snapshot: Dictionary = run.player.get_run_inventory_snapshot()
	_check(snapshot.ranks.get(Weaves.KEEN_STITCH, 0) == 2 and snapshot.crit_chance_bonus > 0.0,
		"The inventory snapshot reflects stacked crit and its stat bonus.")
	var late_button := run._dev_weave_picker.find_child("StartLateRunTest", true, false) as Button
	late_button.pressed.emit()
	_check(not paused and run.pressure_time == 3000.0, "The late-run preset starts at 50:00.")
	_check(run.player.weave_ranks.has(Weaves.VIOLET_WAKE) and run.player.weave_ranks.has(Weaves.BLOOD_DEBT),
		"The late-run preset includes Poison and Bleed builds.")

	run.player.call("_open_game_menu", &"Inventory")
	await process_frame
	var inventory_menu := get_first_node_in_group(&"game_menu")
	var inventory_page := inventory_menu.get("_run_inventory_page") as Control if inventory_menu else null
	_check(paused and inventory_page and inventory_page.is_visible_in_tree(), "The Inventory menu shows the roguelite stat and Weave page.")
	var inventory_art_matches := false
	if inventory_page:
		var violet_tile := inventory_page.find_child(str(Weaves.VIOLET_WAKE), true, false)
		if violet_tile:
			for item: TextureRect in violet_tile.find_children("*", "TextureRect", true, false):
				inventory_art_matches = inventory_art_matches or item.texture == Weaves.WEAVES[Weaves.VIOLET_WAKE].icon
	_check(inventory_art_matches, "The owned Weaves inventory uses the catalog icon for Violet Wake.")
	if inventory_menu:
		inventory_menu.queue_free()
		await process_frame
	paused = false


	var wing_points := {
		run.Room.RED: Vector2(-4820, -540),
		run.Room.BLUE: Vector2(3100, -555),
		run.Room.YELLOW: Vector2(-3707, 4290),
		run.Room.BOSS: Vector2(5360, 3960),
	}
	for room in wing_points:
		var point: Vector2 = wing_points[room]
		_check(run._room_at(point) == room, "Painted room bounds classify %s." % run.WING_NAMES[room])
	for room in [run.Room.RED, run.Room.BLUE, run.Room.YELLOW]:
		run.player.global_position = wing_points[room]
		run.player.velocity = Vector2.ZERO
		run.next_wave = 0.0
		var previous_spawns: int = run.total_spawned
		var previous_time: float = run.pressure_time
		await _frames(5)
		_check(run.pressure_time > previous_time, "%s advances encounter pressure." % run.WING_NAMES[room])
		_check(run.total_spawned > previous_spawns and not run._live_enemies(run.roaming).is_empty(), "%s spawns a roaming enemy on painted terrain." % run.WING_NAMES[room])
		if room == run.Room.RED:
			await _verify_red_pickup(run)

	var blue_objective := current_scene.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	var offsets := [Vector2(0, -140), Vector2(-145, 0), Vector2(0, 130)]
	for index in offsets.size():
		var button := blue_objective.get_node("BlueButton%d" % (index + 1)) as Area2D
		run.player.global_position = button.global_position + offsets[index]
		run.player.velocity = Vector2.ZERO
		await _frames(4)
		_check(button.overlaps_body(run.player) and current_scene.fits_connected_route(run.player.global_position),
			"%s can be reached from inside the painted terrain." % button.name)
		button.call("interact", run.player)
		_check(button.get("is_active"), "%s accepts player interaction." % button.name)
		if index == 0:
			_check(blue_objective.get("_attempt_active") and blue_objective.get_node("EncounterEnemies").get_child_count() == 0,
				"Blue starts its timed trial without a separate fixed wave.")
	_check(blue_objective.get("_spawned") and not blue_objective.get("_attempt_active"),
		"The three authored buttons complete the Blue objective.")
	await _frames(12)
	_check(root.get_node("DemoProgress").has_thread(&"balance"), "The player collected Balance.")

	var boss_door := current_scene.get_node("WorldArt/Rooms/BossArena/Doors/TriThreadDoor")
	boss_door.call("interact", run.player)
	_check(boss_door.get("closed"), "The boss door stays closed without the three fragments.")
	var progress := root.get_node("DemoProgress")
	await _verify_portals(run, progress)
	boss_door.call("interact", run.player)
	boss_door.call("interact", run.player)
	_check(not boss_door.get("closed"), "The three fragments open the existing boss door.")
	run.player.global_position = wing_points[run.Room.BOSS]
	run.player.velocity = Vector2.ZERO
	await _frames(3)
	_check(run._room == run.Room.BOSS and run.roaming.get_child_count() == 0,
		"Roaming wing enemies clear on entering the authored boss encounter.")

	run.spawns_paused = true
	_verify_catalog_icons(run._dev_weave_buttons)
	await _verify_loom_cards(run.weave_offer, run.player.weave_ranks)
	run.run_experience = run.experience_to_next_weave()
	run._offer_earned_weave()
	_check(paused and run.weave_offer.offered.size() == 3, "Enough EXP opens three choices.")
	if run.weave_offer.offered.size() == 3:
		var selected: StringName = run.weave_offer.offered[0]
		var rank: int = run.player.weave_ranks.get(selected, 0)
		var mouse := InputEventMouseButton.new()
		mouse.pressed = true
		mouse.button_index = MOUSE_BUTTON_LEFT
		root.push_input(mouse, true)
		_check(paused and run.player.weave_ranks.get(selected, 0) == rank, "Attack clicks cannot select a Weave.")
		var key := InputEventKey.new()
		key.pressed = true
		key.physical_keycode = KEY_1
		key.keycode = KEY_1
		root.push_input(key, true)
		await process_frame
		_check(not paused and run.player.weave_ranks.get(selected, 0) == rank + 1 and run.run_experience == 0,
			"The 1 key selects the first card and spends the earned EXP.")
	run.weave_offer.dismiss()

	await _verify_continued_playtest()
	var continued_run := current_scene.get_node("Run")
	continued_run.call("_queue_retry")
	await scene_changed
	await _frames(3)
	var retry = current_scene.get_node("Run")
	_check_default_art("Retry")
	_check(current_scene.scene_file_path == DEMO, "Retry reloads the painted scene.")
	_check(retry.player.weave_ranks.is_empty() and retry.run_experience == 0 and retry.pressure_time == 0.0,
		"Retry clears temporary Weave ranks, EXP and time.")
	_check(retry._room == retry.Room.CHAMBER and absf(retry.player.global_position.x) < 100.0
		and retry.player.global_position.y < -3300.0,
		"Retry starts in the opening Chamber even with a Red Wing checkpoint.")
	var retry_spawn: Node = retry.roaming.get_child(0) if retry.roaming.get_child_count() else null
	_check(is_instance_valid(retry_spawn) and retry_spawn.is_in_group(&"threadlings"),
		"A restart with the tutorial completed still spawns one opening Threadling.")
	_verify_skill_combo_weaves(retry)
	if is_instance_valid(retry_spawn):
		_check(_land_opening_air_hit(retry.player, retry_spawn),
			"One starter air hit defeats the retry Threadling.")
		await process_frame
		_check(paused and retry.earned_weave_offer, "The retry opener also earns a Weave on the first kill.")
		_select_first_weave()
		await process_frame
		_check(not paused and not retry._holding_opening_floor,
			"Picking the opening Weave unlocks exploration on a retry.")
	await _verify_pursuit(retry)
	await _verify_poison_retirement(retry)
	print("PAINTED DEMO RUN: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)


func _verify_pursuit(run: Node) -> void:
	var player = run.player
	player.global_position = Vector2(-6000, -540)
	player.velocity = Vector2.ZERO
	run.next_wave = 30.0
	await _frames(5)
	run.next_wave = 30.0
	var origin := Vector2(-3050, -3610)
	for role in [run.EnemyRole.THREADLING, run.EnemyRole.LOOMKIN, run.EnemyRole.TENSIONER, run.EnemyRole.SNAGBACK]:
		var enemy = run._spawn_enemy(role, origin, run.roaming, 2, 1.09)
		var id: int = enemy.get_instance_id()
		var total: int = run.total_spawned
		var kills: int = run.defeated_count
		var xp: int = run.run_experience
		var health = enemy.health_component
		health.current_health -= 5
		var before: int = health.current_health
		player._poison.try_apply(enemy.hurtbox, 1.0)
		run._maintain_roaming(1.0)
		_check(is_instance_valid(enemy) and enemy.get_instance_id() == id
			and enemy.global_position.distance_to(origin) > 1000.0 and run._within_two_screens(enemy.global_position)
			and current_scene.fits_connected_route(enemy.global_position) and enemy.target == player,
			"Roamer %d moves to playable ground nearby and targets the player." % role)
		_check(is_instance_valid(enemy) and health.current_health == before and player._poison._targets.has(id)
			and enemy.get_meta("roguelite_elite_tier") == 2 and enemy.visuals.scale.abs().is_equal_approx(Vector2.ONE * 1.09)
			and total == run.total_spawned and kills == run.defeated_count and xp == run.run_experience,
			"Roamer %d keeps wounds, poison, size and tier with no spawn or kill credit." % role)
		if is_instance_valid(enemy):
			run._retire_actor(enemy)
		await _frames(2)
	for i in run.live_cap():
		run._spawn_enemy(run.EnemyRole.LOOMKIN, Vector2(-5500 + i * 300, -550), run.roaming)
	var roster: Array = run._live_enemies(run.roaming)
	_check(not run._try_spawn_enemy(run.EnemyRole.THREADLING) and run._live_enemies(run.roaming) == roster,
		"A full roster waits instead of replacing an existing enemy.")
	run._clear_actors(run.roaming)


func _verify_poison_retirement(run: Node) -> void:
	var player: Node2D = run.player
	player.set_physics_process(false)
	var enemy: Node = run._spawn_enemy(
		run.EnemyRole.THREADLING, player.global_position + Vector2(400.0, -200.0), run.roaming
	)
	_check(enemy.get_node("HealthComponent").max_health == 14,
		"An ordinary roaming Threadling starts at 14 HP.")
	_check(run._get_spawn_health(run.EnemyRole.THREADLING, 70.0, 2.0, 0) <= 16
		and run._get_spawn_health(run.EnemyRole.THREADLING, 70.0, 35.0, 4) == 357,
		"The early Threadling stays within one air hit and retains its late elite health.")
	var poison = run.player._poison
	poison.try_apply(enemy.get_node("Hurtbox"), 1.0)
	run._retire_actor(enemy)
	await _frames(2)
	var next_tick: float = poison._next_tick_time()
	_check(not is_instance_valid(enemy) and next_tick == INF and poison._targets.is_empty(),
		"Poison drops a despawned enemy after its hurtbox has been freed.")
	player.set_physics_process(true)


func _verify_chamber_experience(run: Node) -> void:
	var player := run.get("player") as Node2D
	_check(absf(player.global_position.x) < 100.0 and player.global_position.y < -3300.0,
		"New Journey places the player in the opening tutorial room.")
	var tutorial = current_scene.get_node("TutorialController")
	var combat_step: int = tutorial.TutorialStep.COMBAT
	tutorial.call("_set_step", combat_step)
	await process_frame
	var threadling := tutorial.get("_tutorial_enemy") as Node
	_check(is_instance_valid(threadling) and threadling.is_in_group(&"threadlings"),
		"The opening combat lesson spawns its Threadling at runtime.")
	if not is_instance_valid(threadling):
		return

	_check(_land_opening_air_hit(run.player, threadling),
		"One starter air hit defeats the tutorial Threadling.")
	await process_frame
	var arc := current_scene.get_node("HUD/CombatHUD/HUDRoot/ExperienceArc")
	var offer: Control = run.get("weave_offer")
	_check(run.get("run_experience") == 8 and arc.get("progress") == 1.0,
		"The first kill gives a full level of EXP and fills the gauge.")
	_check(paused and run.get("earned_weave_offer") and offer.get("offered").size() == 3
		and offer.get_node("Center/Panel/Margin/Rows/Title").get("text") == "Choose Your First Weave",
		"The first kill introduces Weaves with an earned three-card choice.")
	if not paused or not run.get("earned_weave_offer"):
		return

	_select_first_weave()
	await process_frame
	_check(not paused and run.get("run_experience") == 0 and run.call("experience_to_next_weave") == 10,
		"Picking the first Weave spends the level and advances the normal goal to 10 EXP.")


func _select_first_weave() -> void:
	var select := InputEventKey.new()
	select.pressed = true
	select.physical_keycode = KEY_1
	select.keycode = KEY_1
	root.push_input(select, true)


func _verify_red_pickup(run: Node) -> void:
	var wing := current_scene.get_node("WorldArt/Rooms/RedWing")
	var pickup := wing.get_node_or_null("ThreadOfPowerPickup") as Area2D
	_check(pickup != null and not pickup.monitoring and not pickup.visible, "Power is locked before the generals fall.")
	var live: Array = run._live_enemies(run.roaming)
	var before: int = run.run_experience
	if not live.is_empty():
		_defeat_encounter_enemy(live.front())
	_check(run.run_experience > before and run._general_count == 0, "Roamers give EXP without advancing the generals.")
	var progress := root.get_node("DemoProgress")
	var elapsed: float = run.pressure_time
	run.pressure_time = 0.0
	_check(run._general_tier(run.EnemyRole.THREADLING) == 1, "Base wave promotes to green.")
	run.pressure_time = 320.0
	_check(run._general_tier(run.EnemyRole.THREADLING) == 2, "Mostly green Threadlings promote to blue.")
	run.pressure_time = elapsed
	_check(not run._within_two_screens(run.player.global_position + Vector2(10000, 0)),
		"Far actors are outside the two-screen budget.")
	var count := 0
	for role in run.GENERAL_POSTS:
		var post: Vector2 = run.GENERAL_POSTS[role]
		run.player.global_position = post + Vector2(240, 0)
		run.player.velocity = Vector2.ZERO
		await _frames(4)
		var enemy = run._general_roster.get(role)
		_check(is_instance_valid(enemy) and enemy.visuals.scale.abs().is_equal_approx(Vector2.ONE * 1.5)
			and enemy.get_meta("roguelite_elite_tier") == run._general_tier(role),
			"General %d spawns at 1.5x with a promoted tier." % role)
		if not enemy:
			continue
		_defeat_encounter_enemy(enemy)
		count += 1
		await _frames(3)
		_check(run._general_count == count and pickup.monitoring == (count == 3),
			"Only the last of the three generals unlocks Power (%d)." % count)
	_check(not progress.has_thread(&"power"), "Defeating the generals still requires collecting Power.")
	run.player.global_position = pickup.global_position + Vector2(0, 32)
	run.player.velocity = Vector2.ZERO
	await _frames(5)
	_check(progress.has_thread(&"power"), "The unlocked fragment can be collected at the Blossom.")


func _verify_portals(run: Node, progress: Node) -> void:
	var wing := current_scene.get_node("WorldArt/Rooms/YellowWing")
	var portals := wing.get_node("Portals")
	for side in ["A", "B"]:
		var shortcut := portals.get_node("YellowPortal3" + side) as Area2D
		_check(not shortcut.visible and not shortcut.monitoring and not shortcut.monitorable,
			"Shortcut %s is hidden and inactive before Essence." % side)
		_check(portals.get_node("YellowPortal5" + side).visible, "The route via pair five starts open.")
	for suffix in ["1A", "1B", "2A", "2B", "4A", "4B", "5A", "5B", "3A", "3B"]:
		var portal = portals.get_node("YellowPortal" + suffix)
		if suffix == "3A":
			run.player.global_position = wing.get_node("Pickups/ThreadOfEssence").global_position
			run.player.velocity = Vector2.ZERO
			await _frames(15)
			_check(progress.has_thread(&"essence"), "Essence is collectible in the enclosed room.")
		var destination: Node = portal._find_destination_portal()
		_check(destination != null and current_scene.fits_connected_route(portal.get_exit_global_position()),
			"%s has a pair and a clear exit." % portal.name)
		if not destination:
			continue
		run.player.global_position = Vector2(-3707, 3900)
		run.player.velocity = Vector2.ZERO
		await _frames(3)
		# The cooldown uses real time. Reset it between independent test cases.
		portal._teleport_locks.erase(run.player.get_instance_id())
		run.player.global_position = portal.global_position + portal.exit_normal * 92.0
		run.player.velocity = Vector2.ZERO
		await _frames(4)
		if portal.overlaps_body(run.player):
			portal.interact(run.player)
		await _frames(14)
		_check(run.player.global_position.distance_to(destination.global_position) < 400.0
			and current_scene.fits_connected_route(run.player.global_position),
			"%s crosses without being ejected by terrain recovery." % portal.name)


func _verify_continued_playtest() -> void:
	var progress := root.get_node("DemoProgress")
	progress.call("mark_tutorial_completed")
	progress.call("save_checkpoint", &"xp_verifier_red", DEMO, Vector2(-4820, -534))
	var title_error := change_scene_to_file(TITLE)
	_check(title_error == OK, "The playtest can return to the title.")
	if title_error != OK:
		return
	await scene_changed
	current_scene.call("_continue_journey")
	await scene_changed
	await _frames(4)
	var run = current_scene.get_node("Run")
	_check_default_art("Continue")
	_check(run._general_count == 3 and run.generals.get_child_count() == 0, "Defeated generals stay gone on Continue.")
	_check(run._room == run.Room.RED,
		"Only an explicit Continue restores the test Red Wing checkpoint.")


func _land_opening_air_hit(player: Node, enemy: Node) -> bool:
	player._begin_air_double_attack(Vector2.RIGHT)
	var hit: DamageData = player._build_attack_damage()
	hit.source = player
	var hurtbox := enemy.get_node("Hurtbox")
	hurtbox.receive_hit(player.modify_outgoing_hit_damage(hit, hurtbox))
	player._finish_cancelled_attack()
	return enemy.get_node("HealthComponent").is_dead


func _defeat_encounter_enemy(enemy: Node) -> void:
	var health: Node = enemy.get_node("HealthComponent")
	var hit := DamageData.new()
	hit.source = current_scene.get_node("Player")
	hit.amount = health.get("max_health") * 2
	health.call("apply_damage", hit)


func _verify_skill_combo_weaves(run: Node) -> void:
	var player = run.get("player")
	var ids: Array[StringName] = [Weaves.SET_STITCH, Weaves.FOLLOW_THE_THREAD, Weaves.RUNNING_STITCH, Weaves.BACKSTITCH]
	var picker: Dictionary = run.get("_dev_weave_buttons")
	for id in ids:
		(picker[id] as Button).pressed.emit()
	_check(player.weave_ranks.size() == 4, "All four skill and base attack Weaves can be picked in Dev Weaves.")

	var first := _skill_combo_target()
	var second := _skill_combo_target()
	player._begin_rising_slash()
	var initial_skill := _apply_combo_test_hit(player, first)
	var second_skill := _apply_combo_test_hit(player, second)
	_check(initial_skill == 100 and second_skill == 100 and is_instance_valid(player._backstitch_target)
		and player._backstitch_target.hurtbox_owner == first.get_parent(),
		"Backstitch marks only the first enemy of the paid skill.")
	player._finish_cancelled_attack()

	player._begin_ground_combo_attack(&"forward")
	player.attack_hitbox.active = true
	var first_base := _apply_combo_test_hit(player, first)
	var second_base := _apply_combo_test_hit(player, second)
	_check(first_base == 110 and second_base == 110, "Set Stitch adds 10% to each enemy hit by the next base swing.")
	player.start_attack()
	player._finish_ground_combo_attack()

	player.attack_hitbox.active = true
	var next_swing := _apply_combo_test_hit(player, first)
	_check(player.ground_combo_step == 1 and next_swing == 100, "Set Stitch expires after one swing and the normal combo continues.")
	player._finish_ground_combo_attack()
	_check(player._running_stitch_step == 1, "Running Stitch saves the second landed ground swing.")

	player._begin_rising_slash()
	player._update_running_stitch(0.75)
	_check(is_equal_approx(player._running_stitch_left, 1.0), "Running Stitch's window waits during the skill animation.")
	var marked_skill := _apply_combo_test_hit(player, first)
	player._finish_cancelled_attack()
	player._update_running_stitch(0.60)
	player._begin_ground_combo_attack(&"forward")
	_check(player.ground_combo_step == 2, "A skill between swings preserves the third strike for Running Stitch.")
	player.attack_hitbox.active = true
	var unmarked_finisher := _apply_combo_test_hit(player, second)
	var marked_finisher := _apply_combo_test_hit(player, first)
	var repeated_finisher := _apply_combo_test_hit(player, first)
	_check(unmarked_finisher == 110 and marked_finisher == 110 + roundi(marked_skill * 0.5) and repeated_finisher == 110,
		"Backstitch pays out 50% once on the marked enemy and ignores other targets.")
	player._finish_ground_combo_attack()

	player._begin_rising_slash()
	var boosted_skill := _apply_combo_test_hit(player, first)
	var boosted_second_target := _apply_combo_test_hit(player, second)
	_check(boosted_skill == 120 and boosted_second_target == 120, "A landed finisher buffs the whole next skill by 20%.")
	player._finish_cancelled_attack()
	player._begin_rising_slash()
	var later_skill := _apply_combo_test_hit(player, first)
	_check(later_skill == 100, "Follow the Thread is consumed by one paid skill.")
	player._finish_cancelled_attack()

	player._begin_shield_plant()
	player._release_shield_plant()
	var shield_damage := _apply_combo_test_hit(player, second, true)
	_check(shield_damage == 100 and player._set_stitch_ready and is_instance_valid(player._backstitch_target)
		and player._backstitch_target.hurtbox_owner == second.get_parent(),
		"Shield Plant retaliation also primes Set Stitch and marks its first enemy.")
	player._clear_shield_plant()

	player._begin_ground_combo_attack(&"forward")
	player.attack_hitbox.active = true
	_apply_combo_test_hit(player, first)
	player._finish_ground_combo_attack()
	player._begin_rising_slash()
	player._finish_cancelled_attack()
	player._begin_rising_slash()
	_check(player._running_stitch_step < 0, "A second skill clears the saved Running Stitch combo.")
	player._finish_cancelled_attack()

	player._begin_ground_combo_attack(&"forward")
	player.attack_hitbox.active = true
	_apply_combo_test_hit(player, first)
	player._finish_ground_combo_attack()
	player._begin_rising_slash()
	player._finish_cancelled_attack()
	player._update_running_stitch(1.01)
	_check(player._running_stitch_step < 0, "Running Stitch expires one second after the skill.")
	player.reset_run_weaves()
	_check(player._backstitch_target == null and not player._set_stitch_ready and player._running_stitch_step < 0,
		"Resetting a run clears the paired Weave effects.")
	first.get_parent().queue_free()
	second.get_parent().queue_free()


func _skill_combo_target() -> Node:
	var target := Node2D.new()
	target.position = Vector2(1024, -8000)
	target.add_to_group(&"enemies")
	var health: Node = load("res://Src/Components/health_component.gd").new()
	health.name = &"HealthComponent"
	health.max_health = 20000
	health.invincible_after_hit = 0.0
	target.add_child(health)
	var hurtbox: Node = load("res://Src/Components/hurtbox_component.gd").new()
	hurtbox.name = &"Hurtbox"
	hurtbox.hurtbox_owner_path = ^".."
	hurtbox.health_component_path = ^"../HealthComponent"
	target.add_child(hurtbox)
	current_scene.add_child(target)
	return health


func _apply_combo_test_hit(player: Node, target: Node, shield_plant := false) -> int:
	var rng: RandomNumberGenerator = player.get("_crit_rng")
	# Keep the damage comparisons independent of the player's normal crit roll.
	rng.seed = 592
	var non_crit_state := rng.state
	while rng.randf() < 0.05:
		non_crit_state = rng.state
	rng.state = non_crit_state
	var hit := DamageData.new()
	hit.source = player
	hit.amount = 100
	hit.is_melee = not shield_plant
	if shield_plant:
		hit.is_secondary = true
		hit.set_meta(&"shield_plant_skill", true)
	hit.hit_position = (target.get_parent() as Node2D).global_position
	var before: int = target.current_health
	target.apply_damage(hit)
	return before - target.current_health


func _verify_catalog_icons(dev_buttons: Dictionary) -> void:
	var artwork: Dictionary = {}
	var all_valid := true
	var dev_art_matches := true
	for id: StringName in Weaves.WEAVES:
		var icon := Weaves.WEAVES[id].icon as Texture2D
		if not icon or icon.get_size().x <= 0 or icon.get_size().y <= 0:
			all_valid = false
			continue
		var dev_button := dev_buttons.get(id) as Button
		dev_art_matches = dev_art_matches and dev_button != null and dev_button.icon == icon
		var art_key := icon.resource_path
		if icon is AtlasTexture:
			var atlas_icon := icon as AtlasTexture
			var region := atlas_icon.region
			if not atlas_icon.atlas or not Rect2(Vector2.ZERO, atlas_icon.atlas.get_size()).encloses(region):
				all_valid = false
				continue
			art_key = "%s %s" % [atlas_icon.atlas.resource_path, region]
		artwork[art_key] = true
	_check(all_valid, "All Weave icons are valid textures, with atlas regions inside their sources.")
	_check(artwork.size() == Weaves.WEAVES.size(), "Every Weave in the catalog has distinct icon artwork.")
	_check(dev_art_matches, "Dev Weaves displays each catalog icon.")


func _verify_loom_cards(offer: Control, ranks: Dictionary[StringName, int]) -> void:
	var examples: Array[StringName] = [Weaves.SET_STITCH, Weaves.FOLLOW_THE_THREAD, Weaves.RUNNING_STITCH, Weaves.BACKSTITCH]
	offer.call("present", examples, ranks)
	await process_frame
	await process_frame
	var row := offer.get("choices") as HBoxContainer
	var shared_frame: Texture2D
	var rarity_colors: Array[Color] = []
	var previous_glow := 0.0
	var glow_steps_up := true
	var shares_art := true
	var copy_fits := true
	var icons: Array[Texture2D] = []
	for card: Button in row.get_children():
		var frame := card.get_node("CardFace/LoomFrame") as TextureRect
		var labels := card.get_node("CardFace/CardPadding/Content") as VBoxContainer
		var last_line := labels.get_child(-1) as Label
		var interior_bottom := card.get_global_rect().position.y + card.size.y * 0.898
		copy_fits = copy_fits and last_line.get_global_rect().end.y + 8.0 <= interior_bottom
		var icon := labels.get_child(1).get_child(0) as TextureRect
		if icon.texture not in icons:
			icons.append(icon.texture)
		var material := frame.material as ShaderMaterial
		if not shared_frame:
			shared_frame = frame.texture
		shares_art = shares_art and frame.texture == shared_frame
		var color: Color = material.get_shader_parameter(&"rarity_color")
		if color not in rarity_colors:
			rarity_colors.append(color)
		var glow: float = material.get_shader_parameter(&"glow_strength")
		glow_steps_up = glow_steps_up and glow > previous_glow
		previous_glow = glow
	_check(shares_art and row.get_child_count() == 4, "All rarity cards reuse one Loom Frame texture.")
	_check(rarity_colors.size() == 4 and glow_steps_up, "Each rarity has its own glow color and strength.")
	_check(copy_fits, "The sample effects and longer details fit inside the stitched border.")
	_check(icons.size() == 4, "The skill combo Weaves use four distinct icons on the shared card.")

	var card := row.get_child(1) as Button
	var face := card.get_node("CardFace") as Control
	var initial_position := card.position
	var motion := InputEventMouseMotion.new()
	motion.position = card.get_global_rect().get_center()
	root.push_input(motion, true)
	await create_timer(0.22, true).timeout
	_check(face.scale.x > 1.03 and card.position.is_equal_approx(initial_position) and card.scale.is_equal_approx(Vector2.ONE),
		"Mouse hover grows the face without moving its layout or input slot.")
	var click := InputEventMouseButton.new()
	click.position = motion.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	_check(paused and offer.get("offered").size() == 4, "Clicking a hovered card cannot select it.")
	motion.position = Vector2(1.0, 1.0)
	root.push_input(motion, true)
	await create_timer(0.22, true).timeout
	_check(face.scale.is_equal_approx(Vector2.ONE), "The card returns to its base size when the pointer leaves.")
	offer.call("dismiss")


func _frames(count: int) -> void:
	for index in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS: ", message)
	else:
		_failures += 1
		push_error(message)
