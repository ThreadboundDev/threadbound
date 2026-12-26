extends SceneTree
## Look-dev trial: reports the real in-game player model and gear, then captures
## the Chamber player as-is, and again with a flat 3-tone cel shader plus a
## thinner charcoal outline. Makes no runtime/player changes.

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
	var full: Image = root.get_texture().get_image()
	full.save_png(OUT + name + "_full.png")
	if visual and visual._viewport:
		var native: Image = visual._viewport.get_texture().get_image()
		native.save_png(OUT + name + "_viewport.png")


func cel_material(src: Material) -> ShaderMaterial:
	var shader := load(CEL_SHADER) as Shader
	var material := ShaderMaterial.new()
	material.shader = shader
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
		for surface in mesh_instance.mesh.get_surface_count():
			var src: Material = mesh_instance.get_active_material(surface)
			mesh_instance.set_surface_override_material(surface, cel_material(src))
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

	report["display"] = DisplayServer.get_name()
	report["on_floor"] = player.is_on_floor()
	report["model_scene"] = visual.model_scene.resource_path
	report["model_is_bundled"] = visual.model_scene == visual.MODEL
	report["object_outline_width"] = visual.object_outline_width
	report["material_colored_outline"] = visual.material_colored_outline
	report["display_exposure"] = visual._display.material.get_shader_parameter("exposure")
	report["equipment"] = {}
	if visual.equipment_visuals:
		for slot in visual.equipment_visuals._roots:
			var item = visual.equipment_visuals.equipped.get(slot)
			report["equipment"][String(slot)] = {
				"item_id": String(item.item_id) if item else "",
				"paths": item.model_paths if item else [],
			}
	var mesh_report := []
	for mesh_instance in live_meshes():
		var materials := []
		for surface in mesh_instance.mesh.get_surface_count():
			var m: Material = mesh_instance.get_active_material(surface)
			var tex := ""
			if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture:
				tex = (m as BaseMaterial3D).albedo_texture.resource_path.get_file()
			materials.append("%s [%s]" % [m.resource_name if m else "none", tex])
		mesh_report.append({"name": String(mesh_instance.name), "surfaces": mesh_instance.mesh.get_surface_count(), "materials": materials})
	report["meshes"] = mesh_report
	print("CEL_TRIAL_MODEL ", JSON.stringify({"model": report.model_scene, "equipment": report.equipment}))

	# 01: the real current look.
	await capture("01_current")

	# 02: cel shading + a clean 1.5 gameplay-pixel charcoal outline.
	var cel_count := apply_cel()
	var base_pixels: float = 1.5 / float(visual.display_scale.x)
	var outline_count := apply_outline(Color("2e2622"), base_pixels)
	report["cel_meshes"] = cel_count
	report["outline_meshes"] = outline_count
	report["cel_outline_gameplay_pixels"] = 1.5
	await frames(3)
	await capture("02_cel_clean")

	# 03: same cel shading with the current 2.0-pixel outline thickness for comparison.
	apply_outline(Color("2e2622"), 2.0 / visual.display_scale.x)
	await frames(3)
	await capture("03_cel_width_2px")

	# 04: cel shading with no outline at all, to judge form alone.
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		if node.get_meta("outline_only", false):
			(node as MeshInstance3D).visible = false
	await frames(3)
	await capture("04_cel_no_outline")

	FileAccess.open(OUT + "cel_trial_report.json", FileAccess.WRITE).store_string(JSON.stringify(report, "\t"))
	print("CEL_TRIAL_DONE")
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
