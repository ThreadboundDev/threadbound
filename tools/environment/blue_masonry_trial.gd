extends SceneTree
## Local art review only. Launch from Play Blue.cmd with an isolated profile.
const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const Woven := preload("res://Src/Environment/World/woven_chamber.gd")
const GATE_PATH := Woven.GATE_PATH
var art: Woven
var active := true
const STOPS := [Vector2(4050,-2350), Vector2(4240,-3620), Vector2(6810,-1060),
	Vector2(4740,-545), Vector2(3440,-555), Vector2(2770,-625),
	Vector2(7130,-300), Vector2(4590,-42), Vector2(1780,-802),
	Vector2(-500,-1310), Vector2(0,-2342), Vector2(0,478),
	Vector2(0,3502), Vector2(-1500,2786), Vector2(170,-4634)]
var retried := false
const HALL_START := 9
# Additional stops are review placements only. Boss access still uses
# all three fragments in normal play.
const TOUR := STOPS + [
	Vector2(-2270,-549), Vector2(-7860,-3874), Vector2(-3060,-3622), Vector2(-6290,-1822),
	Vector2(-1908,1499), Vector2(-7550,736), Vector2(-4860,2278), Vector2(-5490,3806),
	Vector2(1760,4072), Vector2(4750,2530), Vector2(-5340,1480)]
var stop := 15 if "--red" in OS.get_cmdline_user_args() else 19 if "--yellow" in OS.get_cmdline_user_args() else 23 if "--triune" in OS.get_cmdline_user_args() else HALL_START if "--hall" in OS.get_cmdline_user_args() else 8 if "--gate" in OS.get_cmdline_user_args() else 1
var folder := OS.get_environment("BLUE_TRIAL_DIR").replace("\\","/").trim_suffix("/")
var automated := "--capture" in OS.get_cmdline_user_args()
var armed := false
var last_toggle := false
var last_next := false


func _initialize():
	_start.call_deferred()


func _start():
	var profile := OS.get_user_data_dir().replace("\\","/")
	if not folder.is_absolute_path() or not profile.begins_with(folder + "/") or not FileAccess.file_exists(folder + "/blue-trial.marker"):
		push_error("Launch with Play Blue.cmd. The trial needs a disposable profile.")
		quit(2)
		return
	if change_scene_to_file("res://Src/UI/MainMenu/main_menu.tscn") != OK:
		quit(2)
		return
	await scene_changed
	scene_changed.connect(_entered)
	current_scene.call("_start_new_journey")


func _frames(count):
	for i in count:
		await physics_frame


func _entered():
	armed = false
	var scene := current_scene
	if scene.scene_file_path != DEMO:
		return
	var welcome = scene.get_node_or_null("PlaytestWelcome")
	if welcome:
		welcome.begin_button.pressed.emit()
	await _frames(45)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	scene.get_node("TutorialController").debug_complete_tutorial()
	var run = scene.get_node("Run")
	if automated:
		run.spawns_paused = true
	art = scene.woven
	art.comparison = true
	_show_style()
	_go()
	var ui = root.get_node("DebugUI")
	armed = true
	print("BLUE READY ", art.look.caption(), " | shelves ", art.original.size())
	if automated:
		await _test(scene, run, ui)


func _process(_dt):
	if armed and not automated and not paused and is_instance_valid(art.kit):
		var toggle := Input.is_key_pressed(KEY_F5)
		var next := Input.is_key_pressed(KEY_PAGEDOWN)
		if toggle and not last_toggle and not current_scene.get_node(GATE_PATH)._is_opening and not art._passage_busy():
			active = not active
			_show_style()
			# A different underside could engulf a jumping player.
			if current_scene.get_node("Player")._has_solid_overlap(current_scene.player.global_position):
				active = not active
				_show_style()
				root.title = "Blue   |   Move clear of the ledge and press F5 again"
		if next and not last_next:
			stop = (stop + 1) % TOUR.size()
			_go()
		last_toggle = toggle
		last_next = next
	return false


func _go():
	current_scene._place_player(TOUR[stop])
	art.reset_entrances(TOUR[stop])
	var camera := root.get_camera_2d()
	camera.resume_player_follow()
	camera.reset_smoothing()
	_title()


func _title():
	root.title = "Threadbound   |   Chamber of the First Weave   %d / %d   |   %s   |   F5 compare    PgDn next    R retry" % [
		stop+1, TOUR.size(), "Woven chamber" if active else "Original painting"]


func _show_style():
	art.set_woven(active)
	_title()


func _snap(key):
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.save_png(folder.path_join(key+".png")) == OK)


func _test_gate(player) -> bool:
	# Run from the wheel to the flowers, double jump to the gate,
	# use the normal two prompts, then cross back before the drop.
	var gate = current_scene.get_node(GATE_PATH)
	var normal_z: int = player.z_index
	var covered := art.veil.visible and art.reveal == 0.
	Input.action_press("move_right")
	for i in 240:
		if player.global_position.x >= 1110.:
			break
		await physics_frame
	for i in 2:
		Input.action_press("Jump")
		await _frames(33)
		Input.action_release("Jump")
		await _frames(8)
	await _frames(34)
	var landed: bool = player.is_on_floor() and player.global_position.distance_to(STOPS[8]) < 200.
	print("ARCH jump from hall=",landed," at ",player.global_position)
	await _frames(78)
	var blocked: bool = gate.closed and not gate.blocker_shape.disabled and absf(player.global_position.x - gate.global_position.x + 46) < 5
	for i in 2:
		Input.action_press("interact")
		await _frames(3)
		Input.action_release("interact")
		await _frames(12)
	await _frames(80)
	var charging: bool = gate._is_opening and not gate.blocker_shape.disabled and player.global_position.x < gate.global_position.x
	Input.action_release("move_right")
	await _frames(108)
	var held: bool = gate.blocker_shape.disabled and art.veil.visible and art.reveal == 0.
	Input.action_press("move_right")
	for i in 145:
		await physics_frame
		if player.global_position.x >= gate.global_position.x + 306:
			break
	Input.action_release("move_right")
	print("ARCH crossing x=",player.global_position.x," open=",not gate.closed," clear=",gate.blocker_shape.disabled)
	var lifting := art.veil.visible and art.reveal > 0. and art.reveal < 1.
	var through: bool = gate.blocker_shape.disabled and gate.opened_low_sprite.visible and gate.opened_high_sprite.visible and player.global_position.x > gate.global_position.x + 265
	var near: Sprite2D = gate.opened_high_sprite
	through = through and near.material == null and near.z_index > normal_z and near.position.x > 0.
	through = through and gate.opened_low_sprite.z_index < player.z_index
	Input.action_press("move_left")
	await _frames(98)
	Input.action_release("move_left")
	var back: bool = player.global_position.x < gate.global_position.x - 315 and player.z_index == normal_z
	print("ARCH blocked=",blocked," charge=",charging," through=",through," back=",back)
	var clear := not art.veil.visible and art.reveal == 1.
	print("ARCH facade closed=",covered," held=",held," lifting=",lifting," cleared=",clear)
	return landed and blocked and charging and through and back and covered and held and lifting and clear


func _test(scene, run, ui):
	var player = run.player
	var failed := false
	if retried:
		await _frames(48)
		var ok: bool = player.is_on_floor() and run._room == run.Room.BLUE and art.original.size() == 13
		var gate = scene.get_node(GATE_PATH)
		ok = ok and not art.veil.visible and not gate.closed and gate.blocker_shape.disabled and gate.opened_high_sprite.visible and gate.opened_low_sprite.visible
		print("BLUE RETRY ",ok)
		quit(0 if ok else 1)
		return
	ui.canvas_layer.hide()
	await _frames(2) # Sync the replaced CollisionPolygon2D shapes before querying space.
	var count := 0
	for shape in art.replacement:
		var poly: PackedVector2Array = shape.polygon
		for t in [.25,.5,.75]:
			var p: Vector2 = shape.to_global(poly[0].lerp(poly[1],t))
			var ray := PhysicsRayQueryParameters2D.create(p + Vector2.DOWN*146, p+Vector2.DOWN*8, 1, [player.get_rid()])
			var hit := root.world_2d.direct_space_state.intersect_ray(ray)
			if hit.is_empty() or hit.collider != shape.get_parent() or hit.normal.y <= 0:
				push_error("Missed bottom on %s at %s hit %s" % [shape.name,p,hit])
				failed = true
			else:
				count += 1
	print("BLUE UNDERSIDE RAYS ", count)

	run.hud.hide()
	for i in STOPS.size():
		stop = i
		_go()
		await _frames(70)
		var room = run.Room.CHAMBER if i >= 8 else run.Room.BLUE
		if not player.is_on_floor() or run._room != room or player.global_position.distance_to(STOPS[i]) > 80:
			failed = true
		print("STOP ",i," at ",player.global_position," floor=",player.is_on_floor()," room=",run._room)
		paused = true
		await _snap("blue%d" % i)
		if i == 1 or i == 2:
			var framing := root.canvas_transform
			var center := root.get_visible_rect().size * .5
			var focus: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0, 25)
			root.canvas_transform = Transform2D(0.,Vector2.ONE*2.5,0.,center-focus*2.5)*framing
			await _snap("close%d" % i)
			root.canvas_transform = framing
		if i in [1,HALL_START]:
			active = false
			_show_style()
			await _snap("before" if i == 1 else "hall-before")
			active = true
			_show_style()
		paused = false
	stop = HALL_START
	_go()
	await _frames(50)
	if not await _test_gate(player):
		failed = true
	# Exercise live movement across the stitched bridge and bump the lower shelf.
	stop = 1
	_go()
	await _frames(25)
	var start: Vector2 = player.global_position
	Input.action_press("move_right")
	await _frames(18)
	Input.action_release("move_right")
	Input.action_press("Jump")
	await _frames(16)
	Input.action_release("Jump")
	print("RUN + JUMP ", player.global_position - start)
	if player.global_position.x < start.x + 30 or player.global_position.y > start.y - 45:
		failed = true
	await _frames(56)
	scene._place_player(Vector2(4840,-35))
	await _frames(18)
	var hit := false
	Input.action_press("Jump")
	for i in 46:
		if i == 14:
			Input.action_release("Jump")
		if i == 16:
			Input.action_press("Jump")
		await physics_frame
		if player.is_on_ceiling():
			hit = true
			break
	Input.action_release("Jump")
	print("UNDERSIDE ",hit," pos=",player.global_position)
	if not hit:
		failed = true
	stop = 0
	_go()
	run.spawns_paused = false
	run.next_wave = 0.
	await _frames(65)
	print("LIVE ROAMERS ",run.roaming.get_child_count())
	if run.roaming.get_child_count() == 0:
		failed = true
	await _snap("live")
	var objective = scene.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	var offsets := [Vector2(0,-140), Vector2(-145,0), Vector2(0,130)]
	for i in 3:
		var button = objective.get_node("BlueButton%d" % (i+1))
		scene._place_player(button.global_position + offsets[i])
		await _frames(4)
		if not button.overlaps_body(player) or player._has_solid_overlap(player.global_position):
			failed = true
			push_error("Button clearance failed " + str(i+1))
	print("BLUE TEST COMPLETE failed=",failed)
	if failed:
		quit(1)
		return
	retried = true
	run._queue_retry()
