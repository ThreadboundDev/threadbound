extends SceneTree
## Isolated, one-frame comparison. Use a disposable user profile under the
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
	var enemy = run._spawn_enemy(0, player.global_position + Vector2(172,-36), run.roaming, 0, 1.0)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	if "--compare" in OS.get_cmdline_user_args():
		await _compare(ui)
	else:
		await _export()
	paused = false
	review.select(2)
	unload_current_scene()
	await _frames(30)
	quit()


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
	var vp = visual._viewport
	var camera = visual._camera
	var stream = FileAccess.open(folder + "/pose.bin", FileAccess.WRITE)
	var records = []
	var pens = []
	var outlines = []
	# Cache the exact skin deformation including the guard's per-bind offsets.
	for mesh in vp.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or not mesh.mesh:
			continue
		if mesh.get_meta("outline_only",false) or mesh.name == &"ObjectOutline":
			outlines.append(mesh)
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
			var material = mesh.get_active_material(i)
			if material is ShaderMaterial and material.shader == review._ink_shader:
				if material not in pens:
					pens.append(material)
	stream.close()
	var meta = FileAccess.open(folder + "/pose.json", FileAccess.WRITE)
	meta.store_string(JSON.stringify({"parts":records,"height":camera.size,"w":vp.size.x,"h":vp.size.y}))
	meta.close()
	print("SURFACES ", records.size(), " inks ", pens.size(), " shells ", outlines.size())
	# Project only the unlit dyes onto the hero camera. Preserve the exact
	# painted face, collar boundary and procedural saddle stitch locations.
	var dye := Shader.new()
	dye.code = review._ink_shader.code.replace("ALBEDO = final_color;", "ALBEDO = base;")
	assert(dye.code != review._ink_shader.code)
	for mesh in outlines:
		mesh.hide()
	for mat in pens:
		mat.shader = dye
	await _draw()
	vp.get_texture().get_image().save_png(folder + "/dyes.png")
	for mat in pens:
		mat.shader = review._ink_shader
	for mesh in outlines:
		mesh.show()
