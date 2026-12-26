extends SceneTree
## Trial 3: capture in the real Demo 2.0 Chamber, whose Live3DVisual overrides
## (modular doll, 1 px outline, no level lighting) define the current look.
## Look-dev only. Makes no runtime/player changes.

const OUT := "res://work/player-cel-trial-2026-12-26/"
const CEL_SHADER := "res://work/player-cel-trial-2026-12-26/cel_toon.gdshader"
const SCENE := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"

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
			if "shield" in part or "board" in part:
				material.set_shader_parameter("highlight_cut", 2.0)
				material.set_shader_parameter("rim_strength", 0.12)
			elif "sword" in part:
				material.set_shader_parameter("highlight_cut", 0.55)
				material.set_shader_parameter("highlight_lift", 0.16)
			mesh_instance.set_surface_override_material(surface, material)
		applied += 1
	return applied


func outline_color_for(mesh_name: String) -> Color:
	var part := mesh_name.to_lower()
	if "sword" in part or "grapple" in part or "metal" in part:
		return Color("394650")
	if "doll" in part or "hand" in part or "wood" in part:
		return Color("4b3928")
	if "boot" in part or "glove" in part or "shield" in part or "leather" in part:
		return Color("483727")
	return Color("303c49")


func apply_outline(color: Color, source_pixels: float, colored_per_part := false, small_factor: float = 0.45) -> int:
	var changed := 0
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var outline := node as MeshInstance3D
		if not outline.get_meta("outline_only", false) or not outline.is_visible_in_tree():
			continue
		var shell := outline.material_override as ShaderMaterial
		if not shell:
			continue
		var parent := outline.get_parent() as MeshInstance3D
		var part := String(parent.name).to_lower() if parent else ""
		var pixels := source_pixels
		for key in ["hand", "master_wrists", "grapple", "needle", "coil", "strap", "reel"]:
			if key in part:
				pixels *= small_factor
				break
		shell.set_shader_parameter("outline_source_pixels", pixels)
		shell.set_shader_parameter("outline_color", outline_color_for(part) if colored_per_part else color)
		changed += 1
	return changed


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
	report["scene"] = SCENE
	report["model_scene"] = visual.model_scene.resource_path
	report["object_outline_width"] = visual.object_outline_width
	report["material_colored_outline"] = visual.material_colored_outline
	report["receive_level_lighting"] = visual.receive_level_lighting
	report["display_exposure"] = visual._display.material.get_shader_parameter("exposure")
	report["equipment"] = {}
	if visual.equipment_visuals:
		for slot in visual.equipment_visuals._roots:
			var item = visual.equipment_visuals.equipped.get(slot)
			report["equipment"][String(slot)] = String(item.item_id) if item else ""
	print("CEL_TRIAL3 model=", report.model_scene, " outline=", report.object_outline_width, " colored=", report.material_colored_outline, " level_light=", report.receive_level_lighting, " exposure=", report.display_exposure)

	# 10: the real Demo 2.0 look.
	await capture("10_demo_current")

	# 11: cel + clean neutral charcoal outline (1.25 gameplay px).
	report["cel_meshes"] = apply_cel()
	report["outline_meshes"] = apply_outline(Color("2e2622"), 1.25 / float(visual.display_scale.x))
	await frames(3)
	await capture("11_demo_cel_clean")

	# 12: cel + per-material colored outline (the roguelite playtest setting uses colored ink).
	apply_outline(Color("2e2622"), 1.25 / float(visual.display_scale.x), true)
	await frames(3)
	await capture("12_demo_cel_colored")

	FileAccess.open(OUT + "cel_trial_v3_report.json", FileAccess.WRITE).store_string(JSON.stringify(report, "\t"))
	print("CEL_TRIAL3_DONE")
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
