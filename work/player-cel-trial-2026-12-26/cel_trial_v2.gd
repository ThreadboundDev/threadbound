extends SceneTree
## Trial 2: isolate the level-light wash and test the improved cel shader.
## Look-dev only. Makes no runtime/player changes.

const OUT := "res://work/player-cel-trial-2026-12-26/"
const CEL_SHADER := "res://work/player-cel-trial-2026-12-26/cel_toon.gdshader"

var visual
var report := {}


func _initialize() -> void:
	call_deferred("run")


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	(root.get_texture().get_image() as Image).save_png(OUT + name + "_full.png")
	if visual and visual._viewport:
		(visual._viewport.get_texture().get_image() as Image).save_png(OUT + name + "_viewport.png")


func cel_material(src: Material) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(CEL_SHADER) as Shader
	var texture: Texture2D = null
	var color := Color.WHITE
	if src is BaseMaterial3D:
		texture = (src as BaseMaterial3D).albedo_texture
		color = (src as BaseMaterial3D).albedo_color
	material.set_shader_parameter("use_tex", texture != null)
	if texture:
		material.set_shader_parameter("albedo_tex", texture)
	material.set_shader_parameter("tint", Vector3(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0)))
	return material


func live_meshes() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance.mesh or mesh_instance.get_meta("outline_only", false):
			continue
		if not mesh_instance.is_visible_in_tree():
			continue
		result.append(mesh_instance)
	return result


func apply_cel() -> int:
	var applied := 0
	for mesh_instance in live_meshes():
		var part := String(mesh_instance.name).to_lower()
		for surface in mesh_instance.mesh.get_surface_count():
			var src: Material = mesh_instance.get_active_material(surface)
			var material := cel_material(src)
			# Shield boards and small hardware stay flat so board seams do not stripe.
			if "shield" in part or "board" in part:
				material.set_shader_parameter("highlight_cut", 2.0)
				material.set_shader_parameter("rim_strength", 0.12)
			elif "sword" in part:
				material.set_shader_parameter("highlight_cut", 0.55)
				material.set_shader_parameter("highlight_lift", 0.16)
			mesh_instance.set_surface_override_material(surface, material)
		applied += 1
	return applied


func apply_outline(color: Color, source_pixels: float, small_factor: float = 0.45) -> int:
	var changed := 0
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var outline := node as MeshInstance3D
		if not outline.get_meta("outline_only", false) or not outline.is_visible_in_tree():
			continue
		var shell := outline.material_override as ShaderMaterial
		if not shell:
			continue
		var part := String(outline.get_parent().name).to_lower()
		var pixels := source_pixels
		for key in ["hand", "master_wrists", "grapple", "needle", "coil", "strap", "reel"]:
			if key in part:
				pixels *= small_factor
				break
		shell.set_shader_parameter("outline_source_pixels", pixels)
		shell.set_shader_parameter("outline_color", color)
		changed += 1
	return changed


func run() -> void:
	var scene: Node = load("res://Src/Environment/World/Chamber Of The First Weave.tscn").instantiate()
	scene.get_node("TutorialController").tutorial_enabled = false
	var welcome := scene.get_node_or_null("PlaytestWelcome")
	if welcome != null:
		welcome.free()
	root.add_child(scene)
	current_scene = scene
	await frames(150)
	var player = scene.get_node("Player")
	visual = player.live_3d_visual
	report["model_scene"] = visual.model_scene.resource_path
	report["display_light_mask"] = visual._display.light_mask
	report["receive_level_lighting"] = visual.receive_level_lighting
	report["display_exposure"] = visual._display.material.get_shader_parameter("exposure")
	var lights := []
	for node in scene.find_children("*", "PointLight2D", true, false):
		var light := node as PointLight2D
		if light.light_mask & visual._display.light_mask:
			lights.append({"name": String(scene.get_path_to(light)), "energy": light.energy, "color": light.color.to_html(false), "layer_mask": light.light_mask})
	report["affecting_2d_lights"] = lights
	print("CEL_TRIAL2 lights=", lights.size())

	# 05: current materials, but the composite no longer receives room 2D lights.
	visual._display.light_mask = 0
	await frames(3)
	await capture("05_current_no_level_light")

	# 06: cel v2 + 1.5px charcoal outline, still receiving room 2D lights.
	visual._display.light_mask = 2
	var base_pixels: float = 1.5 / float(visual.display_scale.x)
	report["cel_meshes"] = apply_cel()
	report["outline_meshes"] = apply_outline(Color("2e2622"), base_pixels)
	await frames(3)
	await capture("06_cel_v2_with_level_light")

	# 07: cel v2 + clean outline, no room 2D lights on the composite.
	visual._display.light_mask = 0
	await frames(3)
	await capture("07_cel_v2_no_level_light")

	FileAccess.open(OUT + "cel_trial_v2_report.json", FileAccess.WRITE).store_string(JSON.stringify(report, "\t"))
	print("CEL_TRIAL2_DONE")
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
