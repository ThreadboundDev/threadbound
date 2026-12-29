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
	var test := "--test-cycles" in OS.get_cmdline_user_args()
	if not motion and not test:
		visual._animation_player.pause()
	ui.canvas_layer.hide()
	run.hud.hide()
	var wash := "--wash" in OS.get_cmdline_user_args()
	var deep := "--deep" in OS.get_cmdline_user_args()
	if deep or "--return-aa" in OS.get_cmdline_user_args():
		var key := InputEventKey.new()
		key.keycode = KEY_APOSTROPHE
		key.ctrl_pressed = true
		key.pressed = true
		ui._unhandled_input(key)
		if review.mode != review.DEEP_INK or not _valid_wash_switch(review.DEEP_INK):
			push_error("Deep ink shortcut failed.")
			quit(15)
			return
		if not deep:
			ui._unhandled_input(key)
			wash = true
	elif wash or "--return-y" in OS.get_cmdline_user_args():
		var key := InputEventKey.new()
		key.keycode = KEY_BRACKETLEFT
		key.ctrl_pressed = true
		key.pressed = true
		ui._unhandled_input(key)
		if review.mode != review.LIVE_WASH or review._cut.material_override.shader != review._wash_shader:
			push_error("Ctrl+[ did not activate live wash.")
			quit(13)
			return
		if not wash:
			ui._unhandled_input(key)
	else:
		review.select(review.INKED_STORYBOOK)
		review.cycle_mask()
	await _frames(15)
	var expected = review.LIVE_WASH if wash else review.INKED_STORYBOOK
	if review.mode != (review.DEEP_INK if deep else expected) or visual._current_action != &"idle_4":
		push_error("Expected selected live look and idle_4.")
		quit(3)
		return
	print("GUARD ", review.caption(), " ", visual.get_current_action_position(), " ", visual._camera.size)
	if "--test-wash" in OS.get_cmdline_user_args():
		for target in [review.LIVE_WASH, review.CYCLES_C, review.LIVE_WASH, review.INKED_STORYBOOK,
				review.DEEP_INK, review.CYCLES_C, review.DEEP_INK, review.LIVE_WASH]:
			var shortcut := InputEventKey.new()
			shortcut.keycode = KEY_BRACKETRIGHT if target == review.CYCLES_C else KEY_BRACKETLEFT
			if target == review.DEEP_INK or review.mode == review.DEEP_INK and target == review.LIVE_WASH:
				shortcut.keycode = KEY_APOSTROPHE
			shortcut.ctrl_pressed = true
			shortcut.pressed = true
			ui._unhandled_input(shortcut)
			await _frames(8)
			if review.mode != target or not _valid_wash_switch(target):
				push_error("Shading switch failed at " + review.caption())
				quit(14)
				return
			print("SWITCH ", review.caption())
		print("WASH PASS")
	elif test:
		if not await _check_cycles(ui, player):
			push_error("Cycles replay checks failed")
			quit(8)
			return
		print("CYCLES PASS")
	elif motion:
		await _motion(ui, player)
	else:
		await _guard(ui, run, player)
	paused = false
	review.select(2)
	unload_current_scene()
	await _frames(30)
	quit()


func _toggle_cycles():
	var key := InputEventKey.new()
	key.keycode = KEY_BRACKETRIGHT
	key.ctrl_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	var release = key.duplicate()
	release.pressed = false
	Input.parse_input_event(release)


func _valid_wash_switch(target):
	var wash = target == review.LIVE_WASH
	for mesh in [review._cut, review._porcelain]:
		if (mesh.material_override.shader == review._wash_shader) != wash:
			return false
		if (mesh.material_override.shader == review._deep_shader) != (target == review.DEEP_INK):
			return false
		if (mesh.material_override.next_pass != null) != (target == review.DEEP_INK):
			return false
	if target == review.CYCLES_C:
		return review._cycles_frames.size() == review.CYCLES_COUNT
	return review._cycles_frames.is_empty() and visual._viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS


func _check_cycles(ui, player):
	# Score identical fixed-step playbacks by elapsed wall time, excluding
	# texture loading and readback. The simulation clock is always 60 Hz.
	var totals := {false: [], true: []}
	var calls := {false: [], true: []}
	for trial in 6:
		player.global_position = Vector2(510, -2350)
		player.velocity = Vector2.ZERO
		await _frames(48)
		if trial > 0:
			var start := Time.get_ticks_usec()
			_toggle_cycles()
			for tick in 3:
				await RenderingServer.frame_post_draw
			print("TOGGLE including three frames ms ", (Time.get_ticks_usec() - start) / 1000.)
			await _frames(12)
		var baked := trial % 2 == 1
		if review.mode != (review.CYCLES_C if baked else review.INKED_STORYBOOK):
			push_error("Failed Ctrl+] toggle")
			return false
		print("TEST ", trial, " ", review.caption(), " texture bytes ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
		var samples := {}
		var counts := {}
		var previous := Time.get_ticks_usec()
		for i in 304:
			match i:
				72: _press("move_left", true)
				132: _press("move_left", false)
				139: Input.action_press("aim_right")
				140, 157, 176: _press("Attack", true)
				153, 168, 184: _press("Attack", false)
				216: Input.action_release("aim_right")
				228: _press("Jump", true)
				244: _press("Jump", false)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var action = visual._logical_animation
			var index = review._cycles_index
			var elapsed := (now - previous) / 1000.
			previous = now
			var group := "jump" if i >= 228 else ("idle" if i < 72 else ("run" if i < 132 else "combo"))
			if not samples.has(group):
				samples[group] = []
			if i >= 6:
				samples[group].append(elapsed)
				if i < 228:
					totals[baked].append(elapsed)
					calls[baked].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			if index >= 0:
				counts[action] = counts.get(action, 0) + 1
				if not baked or visual._viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
					return false
			elif visual._viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
				return false
			if String(action).begins_with("Jump"):
				if index >= 0:
					return false
				counts["fallback"] = counts.get("fallback", 0) + 1
			if i % 30 == 0:
				print("FRAME ", i, " ", action, " ", index)
		print("COUNTS ", counts)
		if counts.get("fallback", 0) == 0:
			return false
		if baked:
			if review._cycles_index < 0 or visual._logical_animation != &"Idle":
				return false
			for action in [&"Idle", &"Run", &"Ground_Strike_0", &"Ground_Strike_1", &"Ground_Strike_2"]:
				if counts.get(action, 0) < 15:
					return false
		for group in samples:
			var s = samples[group]
			s.sort()
			print("WALL ", trial, " ", group, " median ", s[s.size()/2], " p95 ", s[int(s.size()*.95)])
		if trial == 1:
			ui._adjust_art_test_zoom(3.15)
			await _frames(18)
			var center = visual._display.get_global_transform_with_canvas().origin
			var shot = root.get_texture().get_image().get_region(Rect2i(Vector2i(center) - Vector2i(470, 602), Vector2i(940, 700)))
			shot.save_png(folder.path_join("playable.png"))
			ui._adjust_art_test_zoom(0.)
	for baked in totals:
		var values = totals[baked]
		values.sort()
		calls[baked].sort()
		print("SUMMARY baked ", baked, " samples ", values.size(), " median ", values[values.size()/2],
			" p95 ", values[int(values.size()*.95)], " draw calls ", calls[baked][values.size()/2])
	# Also verify direct access from the starting look and after a sheet.
	for mode in [2, 4]:
		review.select(mode)
		_toggle_cycles()
		await _frames(10)
		if review.mode != review.CYCLES_C or review._cycles_frames.size() != 205:
			return false
		review.select(mode)
		if not review._cycles_frames.is_empty() or visual._viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			return false
	return true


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
	var extra = "--complete" in args
	var loop_start = "--loop-start" in args
	if (extra or loop_start) and ("--poses" not in args or "--sprites" in args or (loop_start and extra)):
		push_error("Use --poses with a single supplementary capture.")
		quit(7)
		return
	var capture = "--poses" in args
	var export_y = "--export-y" in args
	var replay_y = "--replay-y" in args
	var small_y = "--y75" in args
	var baked = "--sprites" in args or replay_y or small_y
	if (export_y or replay_y or small_y) and (capture or "--sprites" in args or (export_y and baked) or (small_y and replay_y)):
		push_error("Use a single Y proof mode.")
		quit(10)
		return
	var close = "--close" in args
	var label = "poses" if capture else ("cycles" if baked else "live") + ("-close" if close else "-play")
	if replay_y or small_y:
		label = ("y75" if small_y else "png") + ("-close" if close else "-play")
	if "--wash" in args or "--deep" in args or "--return-aa" in args:
		if capture or baked or export_y:
			quit(12)
			return
		label = ("deep" if "--deep" in args else "wash") + ("-close" if close else "-play")
	var exports = folder.path_join("y-frames")
	if export_y:
		DirAccess.make_dir_recursive_absolute(exports)
	var target = folder.path_join(label)
	DirAccess.make_dir_recursive_absolute(target)
	var display = visual._display
	var live = display.texture
	var output = FileAccess.open(target + "/timing.tsv", FileAccess.WRITE)
	if close:
		ui._adjust_art_test_zoom(3.15)
	player.global_position = Vector2(510, -2350)
	player.velocity = Vector2.ZERO
	await _frames(113 if loop_start else (15 if extra else 42))
	if extra:
		for action in visual._clips:
			print("CLIP ", action, " ", visual.get_action_duration(action))
	var pens = []
	var outlines = []
	if capture:
		_collect_inks(pens, outlines)
		_set_dye(pens, outlines)
	await _frames(10)
	# Reuse the native canvas footprint for the smaller texture. This keeps
	# the ground registration, outline in screen pixels and lighting constant.
	var native_material = display.material
	if small_y:
		var shader := Shader.new()
		var source: String = native_material.shader.code
		shader.code = source.replace("return texture(live_image, uv);", "return texture(review_atlas, uv);")
		assert(shader.code != source)
		display.material = native_material.duplicate()
		display.material.shader = shader
	var sprite: ImageTexture
	var saved := 0
	for i in (8 if loop_start else (270 if extra else MOTION_FRAMES)):
		match i:
			RUN_START: _press("move_left", true)
			RUN_END: _press("move_left", false)
			# Aim explicitly so the desktop cursor cannot mirror one replay.
			STRIKE - 1: Input.action_press("aim_right")
			STRIKE: _press("Attack", true)
			STRIKE + 13: _press("Attack", false)
			STRIKE + 17: _press("Attack", true)
			STRIKE + 28: _press("Attack", false)
			STRIKE + 36:
				if extra:
					_press("Attack", true)
			STRIKE + 44:
				if extra:
					_press("Attack", false)
			STRIKE + 48:
				if not extra:
					Input.action_release("aim_right")
		if baked:
			var frames_dir = exports if replay_y or small_y else folder.path_join("prints")
			var frame = Image.load_from_file(frames_dir.path_join("%04d.png" % i))
			if not frame or frame.get_size() != visual._viewport.size:
				push_error("Missing full-resolution frame %d" % i)
				quit(4)
				return
			if small_y:
				frame.resize(1200, 1350, Image.INTERPOLATE_LANCZOS)
				frame.fix_alpha_edges()
				if frame.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB) != OK:
					quit(11)
					return
			if sprite:
				sprite.update(frame)
			else:
				sprite = ImageTexture.create_from_image(frame)
				if small_y:
					display.material.set_shader_parameter("review_atlas", sprite)
				else:
					display.texture = sprite
		await RenderingServer.frame_post_draw
		if extra and i >= 27 and visual._logical_animation != &"Ground_Strike_2":
			if saved > 27:
				Input.action_release("aim_right")
				break
			continue
		var hand = visual._skeleton.get_bone_global_pose(visual._skeleton.find_bone("hand.R")).origin
		output.store_line("%d\t%s\t%s\t%.8f\t%s\t%s\t%s" % [saved, visual._current_action,
			visual._logical_animation, visual.get_current_action_position(), hand, player.global_position, display.flip_h])
		var dest = target.path_join("%04d" % saved)
		saved += 1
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
			if export_y:
				var raw = visual._viewport.get_texture().get_image()
				if raw.save_png(exports.path_join("%04d.png" % i)) != OK:
					quit(9)
					return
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
	display.material = native_material
	display.texture = live
	if capture:
		_restore_ink(pens, outlines)
	print("FINISHED ", label, " ", saved)
