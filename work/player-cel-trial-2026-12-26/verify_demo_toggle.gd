extends SceneTree
## Checks the in-game look toggle in the real Demo 2.0 scene:
## button is visible, the first press switches every player mesh to the cel look,
## the second press restores the exact current-look materials and outlines.

const OUT := "res://work/player-cel-trial-2026-12-26/"
const SCENE := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"

var visual
var button: Button
var report := {}


func _initialize() -> void:
	call_deferred("run")


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func snapshot() -> Dictionary:
	var state := {}
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance.mesh:
			continue
		var path := String(visual._viewport.get_path_to(mesh_instance))
		if path.begins_with("LowerBodyAnimationSampler"):
			continue
		if mesh_instance.get_meta("outline_only", false):
			var shell := mesh_instance.material_override as ShaderMaterial
			if shell:
				state[path + " [outline]"] = {
					"pixels": shell.get_shader_parameter("outline_source_pixels"),
					"color": str(shell.get_shader_parameter("outline_color")),
				}
			continue
		var materials := []
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_surface_override_material(surface)
			if material is ShaderMaterial:
				materials.append("shader:" + (material as ShaderMaterial).shader.resource_path)
			elif material is BaseMaterial3D:
				materials.append("base")
			else:
				materials.append(str(material))
		state[path] = materials
	return state


func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	(root.get_texture().get_image() as Image).save_png(OUT + name + ".png")


func run() -> void:
	var scene: Node = load(SCENE).instantiate()
	var tutorial := scene.get_node_or_null("TutorialController")
	if tutorial != null:
		tutorial.tutorial_enabled = false
	var welcome := scene.get_node_or_null("PlaytestWelcome")
	if welcome != null:
		welcome.free()
	root.add_child(scene)
	current_scene = scene
	await frames(150)
	var player = scene.get_node("Player")
	visual = player.live_3d_visual
	button = root.get_node_or_null("DebugUI/DebugCanvas/PlayerLookToggle") as Button
	report["button_found"] = button != null
	if not button:
		_finish(scene)
		return
	report["button_visible_initial"] = button.visible
	report["button_text_initial"] = button.text
	report["receive_level_lighting"] = visual.receive_level_lighting
	report["exposure_initial"] = visual._display.material.get_shader_parameter("exposure")
	var before := snapshot()
	report["current_state"] = before
	await capture("20_runtime_current_full")

	report["button_rect"] = str(button.get_global_rect())
	button.pressed.emit()
	await frames(3)
	await process_frame
	report["cel_enabled_after_press"] = visual.cel_look_enabled
	report["button_text_cel"] = button.text
	var cel_state := snapshot()
	report["cel_state"] = cel_state
	await capture("21_runtime_cel_full")

	button.pressed.emit()
	await frames(3)
	await process_frame
	report["cel_enabled_after_second_press"] = visual.cel_look_enabled
	report["button_text_restored"] = button.text
	var after := snapshot()
	report["restored_matches_current"] = str(after) == str(before)
	report["restored_state"] = after
	report["exposure_after"] = visual._display.material.get_shader_parameter("exposure")
	await capture("22_runtime_back_full")
	_finish(scene)


func _finish(scene: Node) -> void:
	FileAccess.open(OUT + "verify_demo_toggle_report.json", FileAccess.WRITE).store_string(JSON.stringify(report, "\t"))
	print("VERIFY_TOGGLE_DONE ", JSON.stringify({
		"button_found": report.get("button_found"),
		"button_visible_initial": report.get("button_visible_initial"),
		"button_text_initial": report.get("button_text_initial"),
		"cel_enabled_after_press": report.get("cel_enabled_after_press"),
		"button_text_cel": report.get("button_text_cel"),
		"cel_enabled_after_second_press": report.get("cel_enabled_after_second_press"),
		"restored_matches_current": report.get("restored_matches_current"),
		"exposure_initial": report.get("exposure_initial"),
		"exposure_after": report.get("exposure_after"),
	}))
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
