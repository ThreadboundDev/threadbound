extends RefCounted
## Editor playtest only. The live rig continues to supply all gameplay sockets.
const LAB := "res://docs/verification/player-look-lab/"
const LABELS := ["Original lighting", "A  Original 2D", "B  Current cel", "C  Illustrated",
	"D  Blender bake", "E  Thread & ink", "F  Indigo", "G  Charcoal",
	"H  Older cut", "I  Older cut in grey", "J  Folded collar",
	"K  Reference slate", "L  Reference blue", "M  Midnight + Loomed",
	"N  Graphite + Loomed", "O  Graphite + fitted blank", "P  Inset Loomed",
	"Q  Leather stitching", "R  Strapped Loomed"]
const SHEETS := {1: "a", 4: "d", 6: "indigo", 7: "charcoal",
	8: "older", 9: "plain", 10: "wrap", 11: "reference", 12: "cobalt", 13: "midnight", 14: "graphite",
	15: "ivory", 16: "porcelain", 17: "saddle", 18: "strap"}
const WIDTHS := [0.0, 1.8, 2.8]
const INKS := ["Original", "Bold", "Heavy"]

var mode := 0
var ink := 1
var visual: PlayerLive3DVisual
var _shader: Shader
var _sheet: ImageTexture
var _tick := 0.0
var _clock := 0.0
var _fallback := false


func bind(player_visual: PlayerLive3DVisual) -> void:
	visual = player_visual
	_sheet = null
	mode = 2 if visual.cel_look_enabled else 0
	_fallback = false


func cycle_ink() -> void:
	ink = (ink + 1) % WIDTHS.size()


func caption() -> String:
	var label: String = LABELS[mode]
	if _fallback:
		label += " (live)"
	return "[  %s  ]     Outline: %s (RMB)" % [label, INKS[ink]]


func select(index: int) -> void:
	if not is_instance_valid(visual) or not visual._display:
		return
	var next := wrapi(index, 0, LABELS.size())
	# Exported debug builds may omit the editor-only comparison files.
	if not FileAccess.file_exists(LAB + "illustrated.shader.txt"):
		next = 2 if mode == 0 else 0
	var sheet: ImageTexture
	if SHEETS.has(next):
		var path := LAB + str(SHEETS[next]) + ".webp"
		if not FileAccess.file_exists(path):
			push_warning("Player review sheet missing: " + path)
			select(2)
			return
		var image := Image.load_from_file(path)
		if not image or image.is_empty():
			select(2)
			return
		sheet = ImageTexture.create_from_image(image)
	if next in [3, 5] and not _shader:
		var source := FileAccess.get_file_as_string(LAB + "illustrated.shader.txt")
		if source.is_empty():
			select(2)
			return
		_shader = Shader.new()
		_shader.code = source
	# Restore the cached originals before applying an experimental override.
	visual._viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if visual.cel_look_enabled == (next != 0):
		visual._refresh_look()
	else:
		visual.set_cel_look(next != 0)
	mode = next
	_sheet = sheet
	var mat := visual._display.material as ShaderMaterial
	mat.set_shader_parameter("review_atlas", _sheet)
	visual._display.set_instance_shader_parameter("review_thread", mode == 5)
	if mode in [3, 5]:
		_apply_illustration()
	_tick = 1.0
	update(0.0)


func _apply_illustration() -> void:
	for mesh in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var materials: Array = mesh.get_meta("cel_materials", [])
		var part := String(mesh.name)
		var layer := 0
		if "outfit" in part.to_lower():
			layer = 1
		elif "Doll" in part:
			layer = 2
		elif "Sword" in part:
			layer = 3
		for i in materials.size():
			var original := materials[i] as ShaderMaterial
			var illustrated := ShaderMaterial.new()
			illustrated.shader = _shader
			for key in ["use_tex", "albedo_tex", "tint"]:
				illustrated.set_shader_parameter(key, original.get_shader_parameter(key))
			illustrated.set_shader_parameter("layer", layer)
			mesh.set_surface_override_material(i, illustrated)


func update(delta: float) -> void:
	if not is_instance_valid(visual) or not visual._display or not visual._animation_player:
		return
	_clock += delta
	var mat := visual._display.material as ShaderMaterial
	visual._display.set_instance_shader_parameter("review_width", WIDTHS[ink])
	if mode == 5 and visual._skeleton and visual._pelvis_index >= 0:
		_tick += delta
		if _tick >= 1.0/15.0:
			_tick = fmod(_tick, 1.0/15.0)
			visual._viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			var hip := visual._skeleton.get_bone_global_pose(visual._pelvis_index).origin
			var pixel := visual._camera.unproject_position(visual._skeleton.to_global(hip))
			mat.set_shader_parameter("review_hip", pixel / Vector2(visual._viewport.size))
		mat.set_shader_parameter("review_running", absf(visual._player.velocity.x) > 20.0)
	var frame := _frame() if _sheet else -1
	_fallback = _sheet != null and frame < 0
	visual._display.set_instance_shader_parameter("review_frame", frame)


func _sample(first: int, count: int, phase: float) -> int:
	return first + clampi(floori(phase * count), 0, count - 1)


func _frame() -> int:
	# Only use recorded cells where we have an equivalent action. Never loop
	# an idle sprite over a roll, special, death or third combo strike.
	if visual._door_active or visual._player.is_in_prototype_water():
		return -1
	var legacy := mode == 1
	var action := visual._current_action
	var pos := visual.get_current_action_position()
	var phase := pos / maxf(visual.get_action_duration(action), 0.001)
	if action == &"casting_2" and visual._upper_body_overlay_active:
		return _sample(93, 6, phase) if legacy else _sample(48, 5, phase)
	if action == &"slash_2" and visual._player.is_attacking:
		if visual._logical_animation == &"Ground_Strike_0":
			return _sample(60, 14, pos/1.15) if legacy else _sample(35, 5, pos/1.15)
		if visual._logical_animation == &"Ground_Strike_1":
			phase = (pos-1.15)/1.18
			return _sample(74, 19, phase) if legacy else _sample(40, 7, phase)
		return -1
	if action == &"jump_1":
		match visual._logical_animation:
			&"Jump_Ascent", &"Double_Jump":
				phase = 1.0 - clampf(-visual._player.velocity.y/1000.0, 0.0, 1.0)
				return _sample(44, 4, phase) if legacy else _sample(22, 4, phase)
			&"Jump_Apex":
				return 49 if legacy else 26
			&"Jump_Descent":
				phase = clampf(visual._player.velocity.y/1000.0, 0.0, 1.0)
				return _sample(52, 4, phase) if legacy else _sample(27, 5, phase)
			&"Jump_Land":
				return 59 if legacy else 34
	if action == &"run_1":
		return _sample(33, 11, phase) if legacy else _sample(12, 10, phase)
	if action in [&"idle_1", &"idle_2", &"idle_3", &"idle_4"]:
		return _sample(0, 33, fmod(_clock, 2.2)/2.2) if legacy else _sample(0, 12, phase)
	return -1
