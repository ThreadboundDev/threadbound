extends "res://tools/environment/blue_masonry_trial.gd"
## Isolated 60 Hz input replay from the gate. See route.md for launch instructions.

const KEYS := {
	"r": "move_right", "l": "move_left", "u": "move_up", "j": "Jump",
	"s": "SpecialAttack", "a": "Attack", "g": "Grapple", "e": "interact", "x": "Dash",
}
# Tick, held actions and optional grapple aim point in world coordinates.
const ROUTE := [
	"0:rj 27:rjus 31:rj 37:j 53:gj:3096:-1465 55:j 77:r 101:ru 105:r 125:rj",
	"141:j 153:jus 155:j 176:rj 192:r 205:ru 226:rj 238:j 257:rj 269:r",
	"286:ru 301:l 308:lj 333:l 336:lj 359:l 372:u 380: 460:a 475:",
	"555:a 565: 646:r 659:rj 662:j 685:jus 688:j 716: 718:j 723:rj",
	"725:j 739: 743:u 746: 750:u 753: 757:ru 760:r 819:rj 838:j",
	"846:jus 849:j 871:je 874:rj 900:ra 910:r 945: 965:l 989: 1014:j",
	"1018:rj 1043:r 1068:rj 1098:r 1345:re 1349:r 1355:re 1359:l 1440:lj 1467:ljus",
	"1472:lj 1481:j 1499: 1501:j 1517:rj 1530:r 1545:ru 1559:l 1567:lj 1595:ljus",
	"1598:lj 1634:l 1647:lu 1719:lx 1723:l 1775:lj 1804:l 1844: 1875:r 1914:re",
	"1920:",
]

var tick := 0
var pressed := []
var max_grace := 0.0


func _initialize():
	_open.call_deferred()


func _open():
	var profile := OS.get_user_data_dir().replace("\\", "/")
	if not folder.is_absolute_path() or not profile.begins_with(folder + "/") \
			or not FileAccess.file_exists(folder + "/blue-trial.marker") or automated:
		push_error("Use an isolated trial profile without the stop capture option.")
		quit(2)
		return
	active = "--painted" not in OS.get_cmdline_user_args()
	islands = _texture("islands")
	bridges = _texture("bridges")
	details = _texture("details")
	stone = _texture("rock")
	var progress = root.get_node("DemoProgress")
	progress.clear_run()
	root.get_node("EquipManager").restore_loadout(progress.get_checkpoint_loadout())
	var level = load(DEMO).instantiate()
	# Set the spawn before entering the tree. The trial's review stops are disabled.
	level.get_node("Player").position = Vector2(2770, -625)
	level.tree_entered.connect(func(): current_scene = level, CONNECT_ONE_SHOT)
	root.add_child(level)
	await _entered()
	var success = await _play(level, progress)
	print("COMPLETE ", success, " masonry=", active, " max outside time=", max_grace)
	quit(0 if success else 1)


func _go():
	root.get_camera_2d().resume_player_follow()


func _process(_dt):
	return false


func _play(level, progress):
	var player = level.player
	var run = level.get_node("Run")
	var objective = level.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	if Engine.physics_ticks_per_second != 60 or progress.has_thread(&"balance"):
		return false
	for button in objective._buttons:
		button.active_changed.connect(func(b, on, actor):
			print("BUTTON ", tick, " ", b.name, " ", on, " remain=", objective._attempt_time_remaining)
			if on and actor == player:
				pressed.append(String(b.name))
		)
	var commands := {}
	for line in ROUTE:
		for item in line.split(" "):
			var parts = item.split(":")
			commands[int(parts[0])] = parts
	# The painted mantle leaves the player 18 units further right on the upper shelf.
	if not active:
		commands[648] = commands[646]
		commands.erase(646)
	else:
		# With the wider approach, keep steering through the jump. The new
		# mantle ends farther right, so release earlier on the next jump.
		commands.erase(725)
		commands[833] = commands[838]
		commands.erase(838)
	var previous = player.global_position
	var held := ""
	for frame in range(2050):
		await physics_frame
		tick = frame
		if current_scene != level or not is_instance_valid(player) or player.is_dead or paused:
			return false
		var pos = player.global_position
		max_grace = maxf(max_grace, level._outside_time)
		if player.god_mode_enabled or run.spawns_paused or max_grace >= 0.14 \
				or (previous.distance_to(pos) > 45 and not (player.is_ledge_hanging or player.is_ledge_climbing)):
			print("Unexpected state at ", tick, " ", previous, " -> ", pos)
			return false
		previous = pos
		if commands.has(tick):
			var cmd = commands[tick]
			held = cmd[1]
			if cmd.size() == 4:
				var target := Vector2(float(cmd[2]), float(cmd[3]))
				var aim = (target - player.current_gloves.get_grapple_origin_global_position()).normalized()
				for action in ["aim_left", "aim_right", "aim_up", "aim_down"]:
					Input.action_release(action)
				Input.action_press("aim_left" if aim.x < 0 else "aim_right", abs(aim.x))
				Input.action_press("aim_up" if aim.y < 0 else "aim_down", abs(aim.y))
		for key in KEYS:
			var action = KEYS[key]
			if key in held and not Input.is_action_pressed(action):
				Input.action_press(action)
			if key not in held and Input.is_action_pressed(action):
				Input.action_release(action)
		if progress.has_thread(&"balance"):
			print("BALANCE ", tick, " ", pos, " HP=", player.health_component.current_health)
			return pressed == ["BlueButton3", "BlueButton2", "BlueButton1"] and objective._attempt_time_remaining > 0
	print("Timed out at ", previous, " buttons=", pressed)
	return false
