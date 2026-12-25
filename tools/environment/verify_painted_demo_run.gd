extends SceneTree

const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const TITLE := "res://Src/UI/MainMenu/main_menu.tscn"
const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_verify.call_deferred()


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
	_check(run.pressure_time == 0.0, "Opening Chamber holds the combat clock at zero.")
	_check(run.experience_to_next_weave() == 8, "The first Weave takes 8 EXP.")
	_check(run._dev_weave_buttons.size() == Weaves.WEAVES.size() and run._dev_weave_buttons.has(Weaves.BLADE_WAVE),
		"Dev Weaves contains the full catalog and Blade Wave.")
	_check(is_equal_approx(PlayerStats.get_resistance_mitigation_for(200), 2.0 / 3.0),
		"Armor above 99 uses uncapped, diminishing mitigation.")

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
	if inventory_menu:
		inventory_menu.queue_free()
		await process_frame
	paused = false

	var red_root := current_scene.get_node("WorldArt/Rooms/RedWing/EnemyEncounter")
	var authored_enemies: Array[Node] = []
	for node in red_root.get_children():
		if node.is_in_group(&"enemies"):
			authored_enemies.append(node)
	_check(not authored_enemies.is_empty(), "Red Wing keeps its authored objective encounter.")
	if not authored_enemies.is_empty():
		var target := authored_enemies[0]
		_check(target.is_in_group(&"threadlings") and target.get("use_ranged_shot") == true,
			"Painted Threadlings use their ranged shot.")
		var previous_exp: int = run.run_experience
		var hit := DamageData.new()
		hit.amount = target.health_component.max_health
		target.health_component.apply_damage(hit)
		_check(run.run_experience > previous_exp, "An authored enemy death awards run EXP.")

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
		_check(run.total_spawned > previous_spawns, "%s spawns a roaming enemy on painted terrain." % run.WING_NAMES[room])

	var blue_objective := current_scene.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	blue_objective.get_node("BlueButton1").call("activate", run.player)
	_check(blue_objective.get("_attempt_active") and blue_objective.get_node("EncounterEnemies").get_child_count() > 0,
		"The first Blue objective button still starts the timed encounter.")
	for button_name in ["BlueButton2", "BlueButton3"]:
		blue_objective.get_node(button_name).call("activate", run.player)
	_check(blue_objective.get("_spawned") and not blue_objective.get("_attempt_active"),
		"The three authored buttons complete the Blue objective.")

	var boss_door := current_scene.get_node("WorldArt/Rooms/BossArena/Doors/TriThreadDoor")
	boss_door.call("interact", run.player)
	_check(boss_door.get("closed"), "The boss door stays closed without the three fragments.")
	var progress := root.get_node("DemoProgress")
	for fragment in [&"power", &"essence", &"balance"]:
		progress.call("claim_thread", fragment)
	boss_door.call("interact", run.player)
	boss_door.call("interact", run.player)
	_check(not boss_door.get("closed"), "The three fragments open the existing boss door.")
	run.player.global_position = wing_points[run.Room.BOSS]
	run.player.velocity = Vector2.ZERO
	await _frames(3)
	_check(run._room == run.Room.BOSS and run.roaming.get_child_count() == 0,
		"Roaming wing enemies clear on entering the authored boss encounter.")

	run.spawns_paused = true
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

	run._queue_retry()
	await scene_changed
	var retry = current_scene.get_node("Run")
	_check(current_scene.scene_file_path == DEMO, "Retry reloads the painted scene.")
	_check(retry.player.weave_ranks.is_empty() and retry.run_experience == 0 and retry.pressure_time == 0.0,
		"Retry clears temporary Weave ranks, EXP and time.")
	print("PAINTED DEMO RUN: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)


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
