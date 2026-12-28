extends SceneTree
## Isolated guard and motion comparisons. Use a disposable user profile under the
## output directory. Never start New Journey on the developer's real saves.
var folder := OS.get_environment("GUARD_REVIEW_DIR").replace("\\", "/").trim_suffix("/")
var visual
var review


func _initialize():
	_run.call_deferred()


func _frames(count):
	for i in count:
		await physics_frame


func _draw():
	for i in 4:
		await RenderingServer.frame_post_draw


func _run():
	var profile := OS.get_user_data_dir().replace("\\", "/")
	if not folder.is_absolute_path() or not profile.begins_with(folder + "/"):
		push_error("GUARD_REVIEW_DIR must contain a disposable game profile.")
		quit(2)
		return
	change_scene_to_file("res://Src/UI/MainMenu/main_menu.tscn")
	await scene_changed
	current_scene.call("_start_new_journey")
	await scene_changed
	var run = current_scene.get_node("Run")
	var player = run.player
	var welcome = current_scene.get_node_or_null("PlaytestWelcome")
	if welcome:
		welcome.begin_button.pressed.emit()
	await _frames(60)
	current_scene.get_node("TutorialController").debug_complete_tutorial()
	await _frames(10)
	run.spawns_paused = true
	visual = player.live_3d_visual
	player.global_position = Vector2(-500, -2350)
	player.velocity = Vector2.ZERO
	root.get_camera_2d().resume_player_follow()
	await _frames(55)
	var ui = root.get_node("DebugUI")
	review = ui._review
	review.ink = 1
	await _frames(45)
	var motion = "--motion" in OS.get_cmdline_user_args()
	if not motion:
		visual._animation_player.pause()
	ui.canvas_layer.hide()
	run.hud.hide()
	review.select(review.INKED_STORYBOOK)
	review.cycle_mask()
	await _frames(15)
	if review.mode != review.INKED_STORYBOOK or visual._current_action != &"idle_4":
		push_error("Expected live Y and idle_4.")
		quit(3)
		return
	print("GUARD ", review.caption(), " ", visual.get_current_action_position(), " ", visual._camera.size)
	if motion:
		await _motion(ui, player)
	else:
		await _guard(ui, run, player)
	paused = false
	review.select(2)
	unload_current_scene()
	await _frames(30)
	quit()


func _guard(ui, run, player):
	var enemy = run._spawn_enemy(0, player.global_position + Vector2(172,-36), run.roaming, 0, 1.0)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	if "--compare" in OS.get_cmdline_user_args():
		await _compare(ui)
	else:
		await _export()


func _compare(ui):
	var display = visual._display
	var live = display.texture
	var images = {"live": live}
	for pass_name in ["cycles", "print"]:
		var image = Image.load_from_file(folder + "/" + pass_name + ".png")
		assert(image and image.get_size() == visual._viewport.size)
		images[pass_name] = ImageTexture.create_from_image(image)
	for zoom in ["gameplay", "close"]:
		if zoom == "close":
			ui._adjust_art_test_zoom(3.15)
		await _frames(8)
		paused = true
		for key in images:
			display.texture = images[key]
			await _draw()
			var rect = Rect2i(868,420,344,204) if zoom == "gameplay" else Rect2i(692,208,1072,592)
			var shot = root.get_texture().get_image().get_region(rect)
			assert(shot.save_png(folder.path_join(key + "-" + zoom + ".png")) == OK)
		display.texture = live
		paused = false


func _export():
	paused = true
	await _draw()
	var pens = []
	var outlines = []
	_collect_inks(pens, outlines)
	_write_pose(folder)
	_set_dye(pens, outlines)
	await _draw()
	visual._viewport.get_texture().get_image().save_png(folder + "/dyes.png")
	_restore_ink(pens, outlines)


func _collect_inks(pens, outlines):
	for mesh in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or not mesh.mesh:
			continue
		if mesh.get_meta("outline_only",false) or mesh.name == &"ObjectOutline":
			outlines.append(mesh)
			continue
		for i in mesh.mesh.get_surface_count():
			var material = mesh.get_active_material(i)
			if material is ShaderMaterial and material.shader == review._ink_shader:
				if material not in pens:
					pens.append(material)


func _write_pose(destination):
	var vp = visual._viewport
	var camera = visual._camera
	var stream = FileAccess.open(destination + "/pose.bin", FileAccess.WRITE)
	var records = []
	# Cache the exact skin deformation including the guard's per-bind offsets.
	for mesh in vp.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or not mesh.mesh:
			continue
		if mesh.get_meta("outline_only",false) or mesh.name == &"ObjectOutline":
			continue
		var posed = mesh.bake_mesh_from_current_skeleton_pose() if mesh.skin else mesh.mesh
		var transform = camera.global_transform.affine_inverse() * mesh.global_transform
		for i in posed.get_surface_count():
			var arrays = posed.surface_get_arrays(i)
			var points: PackedVector3Array = transform * arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for j in normals.size():
				normals[j] = (transform.basis * normals[j]).normalized()
			var name = "Porcelain" if mesh == review._porcelain else str(mesh.name)
			records.append([name, points.size(), indices.size()])
			stream.store_buffer(points.to_byte_array())
			stream.store_buffer(normals.to_byte_array())
			stream.store_buffer(indices.to_byte_array())
	stream.close()
	var meta = FileAccess.open(destination + "/pose.json", FileAccess.WRITE)
	meta.store_string(JSON.stringify({"parts":records,"height":camera.size,"w":vp.size.x,"h":vp.size.y}))
	meta.close()


func _set_dye(pens, outlines):
	# Project only the unlit dyes onto the hero camera. Preserve the exact
	# painted face, collar boundary and procedural saddle stitch locations.
	var dye := Shader.new()
	dye.code = review._ink_shader.code.replace("ALBEDO = final_color;", "ALBEDO = base;")
	assert(dye.code != review._ink_shader.code)
	for mesh in outlines:
		mesh.hide()
	for mat in pens:
		mat.shader = dye


func _restore_ink(pens, outlines):
	for mat in pens:
		mat.shader = review._ink_shader
	for mesh in outlines:
		mesh.show()


# Isolated 60 Hz motion proof. The same input script drives the dye pass,
# live reference and sprite replay. The viewport and game clock stay live.
const MOTION_FRAMES := 204
const RUN_START := 72
const RUN_END := 132
const STRIKE := 140


func _press(action, down):
	var event = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = down
	Input.parse_input_event(event)


func _motion(ui, player):
	var args = OS.get_cmdline_user_args()
	var capture = "--poses" in args
	var baked = "--sprites" in args
	var close = "--close" in args
	var label = "poses" if capture else ("cycles" if baked else "live") + ("-close" if close else "-play")
	var target = folder.path_join(label)
	DirAccess.make_dir_recursive_absolute(target)
	var display = visual._display
	var live = display.texture
	var output = FileAccess.open(target + "/timing.tsv", FileAccess.WRITE)
	if close:
		ui._adjust_art_test_zoom(3.15)
	player.global_position = Vector2(510, -2350)
	player.velocity = Vector2.ZERO
	await _frames(42)
	var pens = []
	var outlines = []
	if capture:
		_collect_inks(pens, outlines)
		_set_dye(pens, outlines)
	await _frames(10)
	var sprite: ImageTexture
	for i in MOTION_FRAMES:
		match i:
			RUN_START: _press("move_left", true)
			RUN_END: _press("move_left", false)
			# Aim explicitly so the desktop cursor cannot mirror one replay.
			STRIKE - 1: Input.action_press("aim_right")
			STRIKE: _press("Attack", true)
			STRIKE + 13: _press("Attack", false)
			STRIKE + 17: _press("Attack", true)
			STRIKE + 28: _press("Attack", false)
			STRIKE + 48: Input.action_release("aim_right")
		if baked:
			var frame = Image.load_from_file(folder + "/prints/%04d.png" % i)
			if not frame or frame.get_size() != visual._viewport.size:
				push_error("Missing full-resolution frame %d" % i)
				quit(4)
				return
			if sprite:
				sprite.update(frame)
			else:
				sprite = ImageTexture.create_from_image(frame)
				display.texture = sprite
		await RenderingServer.frame_post_draw
		var hand = visual._skeleton.get_bone_global_pose(visual._skeleton.find_bone("hand.R")).origin
		output.store_line("%d\t%s\t%s\t%.8f\t%s\t%s\t%s" % [i, visual._current_action,
			visual._logical_animation, visual.get_current_action_position(), hand, player.global_position, display.flip_h])
		var dest = target.path_join("%04d" % i)
		if capture:
			DirAccess.make_dir_recursive_absolute(dest)
			_write_pose(dest)
			var dye_frame = visual._viewport.get_texture().get_image()
			if dye_frame.save_png(dest + "/dyes.png") != OK:
				quit(5)
				return
		else:
			var center = display.get_global_transform_with_canvas().origin
			var size = Vector2i(1120, 840) if close else Vector2i(480, 320)
			var origin = Vector2i(roundi(center.x) - size.x/2, roundi(center.y) - (666 if close else 242))
			var image = root.get_texture().get_image()
			var rect = Rect2i(origin, size)
			if not Rect2i(Vector2i.ZERO, image.get_size()).encloses(rect):
				push_error("Out of frame %d %s" % [i, rect])
			if image.get_region(rect).save_png(dest + ".png") != OK:
				quit(6)
				return
		if i % 30 == 0:
			print(label, " ", i, " ", visual._logical_animation, " ", player.global_position)
	output.close()
	display.texture = live
	if capture:
		_restore_ink(pens, outlines)
	print("FINISHED ", label, " ", MOTION_FRAMES)
