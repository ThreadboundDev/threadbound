extends RefCounted
## The chamber uses AB. Historical alternatives are for development comparisons.
const LAB := "res://docs/verification/player-look-lab/"
const LABELS := ["Original lighting", "A  Original 2D", "B  Current cel", "C  Illustrated",
	"D  Blender bake", "E  Thread & ink", "F  Indigo", "G  Charcoal",
	"H  Older cut", "I  Older cut in grey", "J  Folded collar",
	"K  Reference slate", "L  Reference blue", "M  Midnight + Loomed",
	"N  Graphite + Loomed", "O  Graphite + fitted blank", "P  Inset Loomed",
	"Q  Leather stitching", "R  Strapped Loomed", "S  Live graphite",
	"T  Carved", "U  Open joints", "V  Story ink",
	"W  Illustrated ink", "X  Painterly cel", "Y  Inked storybook", "Z  Cycles C", "AA  Live wash", "AB  Deep ink"]
const SHEETS := {1: "a", 4: "d", 6: "indigo", 7: "charcoal",
	8: "older", 9: "plain", 10: "wrap", 11: "reference", 12: "cobalt", 13: "midnight", 14: "graphite",
	15: "ivory", 16: "porcelain", 17: "saddle", 18: "strap"}
const WIDTHS := [0.0, 1.8, 2.8]
const INKS := ["Original", "Bold", "Heavy"]

const LIVE_GRAPHITE := 19
const CARVED := 20
const OPEN_JOINTS := 21
const STORY_INK := 22
const ILLUSTRATED_INK := 23
const PAINTERLY_CEL := 24
const INKED_STORYBOOK := 25
const MASKS := ["Loomed", "Shuttle", "Lantern"]
const CLOTH_PATH := LAB + "graphite-live.glb"
const MASK_PATH := "res://work/loomed-hermit-mask-studies/loomed-strapped.glb"

var mode := 0
var ink := 1
var visual: PlayerLive3DVisual
var _shader: Shader
var _sheet: ImageTexture
var _tick := 0.0
var _clock := 0.0
var _fallback := false


# Appearance overlay. It never equips an item or drives the animation player.
var _cloth: MeshInstance3D
var _mask_slot: BoneAttachment3D
var _starter: MeshInstance3D
var _doll: MeshInstance3D
var _covered: MeshInstance3D
var _grip: RefCounted
var _cut: MeshInstance3D
var _open: MeshInstance3D
var _porcelain: MeshInstance3D
var _ink_shader: Shader
var _folds: ImageTexture
var _paint := 0
var _designs: Array[Texture2D] = []
var _graphite: Material


const CYCLES_C := 26
const CYCLES_COUNT := 205
var _cycles_frames: Array[ImageTexture] = []
var _cycles_origins: Array[Vector2] = []
var _cycles_index := -1
var _last_action := &""
var _blend_left := 0.0


const LIVE_WASH := 27
const DEEP_INK := 28
var _deep_shader: Shader
var _overhead: ImageTexture
var _contact_pass: ShaderMaterial
var _wash_shader: Shader
var _contact: ImageTexture
var _contact_offsets: Dictionary
var _study_cloth: ShaderMaterial
var _study_mask: ShaderMaterial


func compare_wash() -> void:
	_paint = 1
	select(INKED_STORYBOOK if mode == LIVE_WASH else LIVE_WASH)


func compare_deep_ink() -> void:
	_paint = 1
	select(LIVE_WASH if mode == DEEP_INK else DEEP_INK)


func _load_wash() -> bool:
	if _wash_shader and _contact:
		return true
	var code := FileAccess.get_file_as_string(LAB + "live-wash.shader.txt")
	var data := FileAccess.open(LAB + "live-wash.bin", FileAccess.READ)
	if code.is_empty() or not data:
		return false
	var offsets = JSON.parse_string(data.get_line())
	if not offsets is Dictionary:
		return false
	_contact_offsets = offsets
	var values := data.get_buffer(data.get_length() - data.get_position())
	if values.is_empty():
		return false
	var rows := ceili(values.size() / 512.)
	values.resize(rows * 512)
	_contact = ImageTexture.create_from_image(Image.create_from_data(512, rows, false, Image.FORMAT_R8, values))
	_wash_shader = Shader.new()
	_wash_shader.code = code
	return true


func _load_deep_ink() -> bool:
	if _deep_shader and _contact_pass:
		return true
	var code := FileAccess.get_file_as_string(LAB + "contact-ink.shader.txt")
	var values := FileAccess.get_file_as_bytes(LAB + "deep-ink.bin")
	if code.is_empty() or values.is_empty() or values.size() * 4 != FileAccess.get_file_as_bytes(LAB + "jointed-folds.bin").size():
		return false
	var rows := ceili(values.size() / 256.)
	values.resize(rows * 256)
	_overhead = ImageTexture.create_from_image(Image.create_from_data(256, rows, false, Image.FORMAT_R8, values))
	_deep_shader = Shader.new()
	_deep_shader.code = "#define DEEP_INK\n" + _wash_shader.code
	_contact_pass = ShaderMaterial.new()
	_contact_pass.shader = Shader.new()
	_contact_pass.shader.code = code
	return true


func _apply_wash() -> void:
	_study_cloth = _cut.material_override
	_study_mask = _porcelain.material_override
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or not node.mesh or node.get_meta("outline_only", false):
			continue
		var name := String(node.name)
		var layer := 1
		if node == _cut:
			layer = 0
		elif node == _open:
			name = "OpenDoll"
		elif node == _porcelain:
			name = "Porcelain"
			layer = 5
		elif node == visual._sword_mesh:
			layer = 3
		elif name == "Shield_Original_Front":
			layer = 4
		elif name.begins_with("Shield_"):
			layer = 6
		elif name.begins_with("Base_") or name.begins_with("Grapple_"):
			layer = 2
		elif not name.begins_with("Doll_Covered_"):
			continue
		for i in node.mesh.get_surface_count():
			var source := node.get_active_material(i) as ShaderMaterial
			if not source:
				continue
			var mat := ShaderMaterial.new()
			mat.shader = _deep_shader if mode == DEEP_INK else _wash_shader
			if mode == DEEP_INK:
				mat.next_pass = _contact_pass
			for key in ["albedo_tex", "tint", "use_tex"]:
				mat.set_shader_parameter(key, source.get_shader_parameter(key))
			mat.set_shader_parameter("layer", layer)
			mat.set_shader_parameter("contact_map", _contact)
			var id := "%s/%d/%d" % [name, node.mesh.surface_get_array_len(i), node.mesh.surface_get_array_index_len(i)]
			var offset := int(_contact_offsets.get(id, -1))
			if offset + node.mesh.surface_get_array_len(i) > _contact.get_width() * _contact.get_height():
				offset = -1
			mat.set_shader_parameter("contact_offset", offset)
			var board := int(_contact_offsets.get(id + ":uv", -1))
			var count: int = node.mesh.surface_get_array_len(i)
			if board >= 0 and board + 2 * count <= _contact.get_width() * _contact.get_height():
				mat.set_shader_parameter("board_offset", Vector2i(board, board + count))
			if node == _porcelain:
				mat.set_shader_parameter("paint", _designs[_paint])
				node.material_override = mat
			elif node == _cut:
				mat.set_shader_parameter("fold_map", _folds)
				if mode == DEEP_INK:
					mat.set_shader_parameter("overhead_map", _overhead)
				node.material_override = mat
			else:
				node.set_surface_override_material(i, mat)


func compare_cycles() -> void:
	# Both sides of the comparison wear the same Shuttle paint.
	_paint = 1
	select(INKED_STORYBOOK if mode == CYCLES_C else CYCLES_C)


func _load_cycles() -> bool:
	if not _cycles_frames.is_empty():
		return true
	var file := FileAccess.open(LAB + "cycles-c.bin", FileAccess.READ)
	if not file or file.get_32() != 0x43424331 or file.get_32() != CYCLES_COUNT:
		return false
	var frames: Array[ImageTexture] = []
	var origins: Array[Vector2] = []
	for i in CYCLES_COUNT:
		var origin := Vector2i(file.get_16(), file.get_16())
		var size := Vector2i(file.get_16(), file.get_16())
		var length := file.get_32()
		if size.x <= 0 or size.y <= 0 or size.x % 4 or size.y % 4:
			return false
		if origin.x + size.x > 1600 or origin.y + size.y > 1800 or length <= 0 or length > file.get_length() - file.get_position():
			return false
		var bytes := file.get_buffer(length).decompress(size.x * size.y, FileAccess.COMPRESSION_ZSTD)
		if bytes.size() != size.x * size.y:
			return false
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_BPTC_RGBA, bytes)
		if not image:
			return false
		frames.append(ImageTexture.create_from_image(image))
		origins.append(Vector2(origin))
	_cycles_frames = frames
	_cycles_origins = origins
	return true


func _cycles_frame(delta: float) -> int:
	var action := visual._current_action
	var pos := visual.get_current_action_position()
	if action != _last_action:
		_last_action = action
		# Let Y handle the live blend out of arbitrary poses before a loop.
		_blend_left = .10 if action in [&"run_1", &"idle_4"] else 0.0
	_blend_left = maxf(0., _blend_left - delta)
	var player := visual._player
	if _blend_left > 0. or visual._door_active or visual._upper_body_overlay_active or player.is_in_prototype_water():
		return -1
	if not player.is_on_floor() or visual._viewport.size != Vector2i(1600, 1800):
		return -1
	var equipment := visual.equipment_visuals
	if not equipment or equipment.equipped.has(&"mask_preview") or not equipment._grapple_stowed:
		return -1
	for slot in [&"gloves", &"boots", &"head_chest", &"weapon"]:
		var item = equipment.equipped.get(slot)
		if not item or not String(item.item_id).begins_with("base_"):
			return -1
	var logical := visual._logical_animation
	if action == &"idle_4" and logical in [&"Idle", &""]:
		return clampi(roundi(pos * 48.), 0, 97)
	if action == &"run_1" and logical == &"Run":
		return 98 + posmod(roundi(pos * 48.), 34)
	if action == &"slash_2" and player.is_attacking and player.current_attack_uses_ground_combo:
		# Follow clip time even when attack-speed bonuses change the wall clock.
		match logical:
			&"Ground_Strike_0": return 132 + clampi(roundi(pos / .04920534) - 1, 0, 23)
			&"Ground_Strike_1": return 156 + clampi(roundi((pos - 1.15) / .04920534) - 1, 0, 23)
			&"Ground_Strike_2": return 180 + clampi(roundi((pos - 2.33) / .04920534) - 1, 0, 24)
	return -1


func _update_cycles(delta: float, mat: ShaderMaterial) -> void:
	var index := _cycles_frame(delta)
	_fallback = index < 0
	if index == _cycles_index:
		return
	_cycles_index = index
	if _fallback:
		visual._viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		visual._display.set_instance_shader_parameter("review_frame", -1)
		return
	# Save the 3D draw on baked frames. Skeleton updates still drive the
	# sword trail, gameplay sockets and return to uncaptured moves.
	visual._viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mat.set_shader_parameter("review_atlas", _cycles_frames[index])
	visual._display.set_instance_shader_parameter("review_origin", _cycles_origins[index])
	visual._display.set_instance_shader_parameter("review_frame", -2)


func compare_live() -> void:
	select(2 if mode == LIVE_GRAPHITE else LIVE_GRAPHITE)


func _read_study(path: String) -> Node:
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state)


func _study_surface(source: MeshInstance3D, shader: Shader, porcelain: bool) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = source.mesh
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("porcelain", porcelain)
	var base := source.mesh.surface_get_material(0) as BaseMaterial3D
	mat.set_shader_parameter("albedo_tex", base.albedo_texture)
	result.material_override = mat
	return result


# The Reference covers more wood than the short starter outfit. Trim only
# the review copy in rest space, so moving knees cannot poke through the pants.
func _covered_doll(rig: Skeleton3D, source: MeshInstance3D, hem := .475) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for surface in source.mesh.get_surface_count():
		var arrays := source.mesh.surface_get_arrays(surface)
		if hem > .7:
			# Both shin surfaces share a jagged material boundary at 0.429 m,
			# just above the 0.418 m boot. Ease that seam below the cuff on
			# the review mesh only. Keep vertex IDs for the baked ink maps.
			var shins: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for j in shins.size():
				var y := shins[j].y
				shins[j].y -= .057 * smoothstep(.28,.40,y) * (1. - smoothstep(.43,.52,y))
			arrays[Mesh.ARRAY_VERTEX] = shins
		if surface == 0:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var visible := PackedInt32Array()
			for i in range(0, indices.size(), 3):
				var center := (points[indices[i]] + points[indices[i+1]] + points[indices[i+2]]) / 3.0
				var leg := center.y > hem and center.y < 1.3
				var chest := absf(center.x) < .28 and center.y < 1.525 and center.y > 1.3
				var shoulder := absf(center.x) > .1 and absf(center.x) < .28 and center.y >= 1.525 and center.y < 1.59
				if leg or chest or shoulder:
					continue
				visible.append(indices[i])
				visible.append(indices[i+1])
				visible.append(indices[i+2])
			arrays[Mesh.ARRAY_INDEX] = visible
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(surface, source.get_meta("cel_materials")[surface])
	var covered := MeshInstance3D.new()
	covered.name = "ReviewDoll"
	covered.mesh = mesh
	covered.skin = source.skin
	covered.skeleton = NodePath("..")
	rig.add_child(covered)
	return covered


func _bind_cloth(rig: Skeleton3D, cloth: MeshInstance3D) -> Skin:
	var donor := cloth.get_node_or_null(cloth.skeleton) as Skeleton3D
	if not donor:
		return null
	var skin := Skin.new()
	for i in cloth.skin.get_bind_count():
		var bone := cloth.skin.get_bind_name(i)
		if bone.is_empty():
			bone = donor.get_bone_name(cloth.skin.get_bind_bone(i))
		var index := rig.find_bone(bone)
		var source := donor.find_bone(bone)
		if index < 0 or source < 0 or not donor.get_bone_global_rest(source).is_equal_approx(rig.get_bone_global_rest(index)):
			return null
		skin.add_named_bind(bone, cloth.skin.get_bind_pose(i))
	return skin


func _prepare_studies() -> bool:
	if is_instance_valid(_cut):
		return true
	var outfit := _read_study(LAB + "jointed.glb")
	var mask := _read_study(LAB + "tailored.glb")
	var cloth := outfit.find_child("Base_LegacyOutfit_Reference", true, false) as MeshInstance3D if outfit else null
	var shell := mask.find_child("Blank Porcelain Mask", true, false) as MeshInstance3D if mask else null
	var rig := visual._skeleton
	var skin := _bind_cloth(rig, cloth) if cloth and cloth.skin else null
	var code := FileAccess.get_file_as_string(LAB + "story-ink.shader.txt")
	if skin and shell and not code.is_empty():
		_ink_shader = Shader.new()
		_ink_shader.code = code
		_graphite = _cloth.material_override
		_cut = _study_surface(cloth, _ink_shader, false)
		_cut.name = "ReviewCuffs"
		_cut.skin = skin
		_cut.skeleton = NodePath("..")
		rig.add_child(_cut)
		_open = _covered_doll(rig, _doll, .795)
		_porcelain = _study_surface(shell, _ink_shader, true)
		_mask_slot.add_child(_porcelain)
		_designs = [_porcelain.material_override.get_shader_parameter("albedo_tex")]
		for file in ["shuttle.svg", "lantern.svg"]:
			var image := Image.new()
			if image.load_svg_from_string(FileAccess.get_file_as_string(LAB + file)) == OK:
				image.generate_mipmaps()
				_designs.append(ImageTexture.create_from_image(image))
			else:
				push_warning("Missing review paint " + file)
				_designs.append(_designs[0])
	if mask:
		mask.free()
	if outfit:
		outfit.free()
	return is_instance_valid(_cut)


func cycle_mask() -> void:
	if mode < CARVED or mode == CYCLES_C:
		return
	_paint = (_paint + 1) % _designs.size()
	_porcelain.material_override.set_shader_parameter("paint", _designs[_paint])


# The Blender lookup uses jointed.glb vertex order, including split UVs.
# Only the review cloth samples it. No texture or mesh is replaced on V.
func _load_folds() -> bool:
	if _folds:
		return true
	var data := FileAccess.get_file_as_bytes(LAB + "jointed-folds.bin")
	var count: int = _cut.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	if data.is_empty() or data.size() != count * 4:
		return false
	var rows := ceili(float(count) / 256.)
	data.resize(rows * 256 * 4)
	_folds = ImageTexture.create_from_image(Image.create_from_data(256, rows, false, Image.FORMAT_RGBA8, data))
	_cut.material_override.set_shader_parameter("fold_map", _folds)
	return true


func _style_study() -> void:
	var short_cut := mode >= OPEN_JOINTS
	_covered.visible = not short_cut
	_open.visible = short_cut
	_cloth.visible = not short_cut
	_cut.visible = short_cut
	_mask_slot.get_child(0).hide()
	_porcelain.show()
	_porcelain.material_override.set_shader_parameter("paint", _designs[_paint])
	if not short_cut:
		_cloth.material_override = _cut.material_override
	var treatment := clampi(mode - STORY_INK, 0, INKED_STORYBOOK - STORY_INK)
	_cut.material_override.set_shader_parameter("graphic", mode >= STORY_INK)
	_cut.material_override.set_shader_parameter("treatment", treatment)
	_porcelain.material_override.set_shader_parameter("treatment", treatment)
	# These overrides are local to the review. The normal look refresh resets
	# equipment. Review-only wood is restored explicitly when leaving.
	for node in visual._viewport.find_children("*", "MeshInstance3D", true, false):
		var part := String(node.name)
		var layer := 0
		var source: MeshInstance3D = node
		if node == _covered or node == _open:
			source = _doll
			layer = 1
		elif part.begins_with("Doll_Covered_"):
			layer = 1
		elif part.begins_with("Base_Boot") or part.begins_with("Base_Bracer"):
			layer = 2
		elif node == visual._sword_mesh:
			layer = 3
		elif part == "Shield_Original_Front":
			layer = 4
		else:
			continue
		var materials: Array = source.get_meta("cel_materials", [])
		for i in materials.size():
			var inked := ShaderMaterial.new()
			inked.shader = _ink_shader
			inked.set_shader_parameter("layer", layer)
			inked.set_shader_parameter("graphic", mode >= STORY_INK)
			inked.set_shader_parameter("treatment", treatment)
			for key in ["albedo_tex", "tint", "use_tex"]:
				inked.set_shader_parameter(key, materials[i].get_shader_parameter(key))
			node.set_surface_override_material(i, inked)


func _prepare_live() -> bool:
	var rig := visual._skeleton
	if not rig or rig.find_bone("head") < 0:
		return false
	_starter = visual._viewport.find_child("A - Original pieces, unified outfit", true, false)
	_doll = rig.get_node_or_null("Threadborne_Doll")
	if not _starter or not _starter.is_visible_in_tree() or not _doll or not _doll.visible:
		return false
	if is_instance_valid(_cloth) and is_instance_valid(_mask_slot):
		return true
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(LAB + "graphite-live.shader.txt")
	var outfit := _read_study(CLOTH_PATH)
	var mask := _read_study(MASK_PATH)
	var ok := false
	if outfit and mask and not shader.code.is_empty():
		var cloth := outfit.find_child("Base_LegacyOutfit_Reference", true, false) as MeshInstance3D
		var shell := mask.find_child("Blank Porcelain Mask", true, false) as MeshInstance3D
		if cloth and shell and cloth.skin:
			ok = _attach_live(rig, cloth, shell, shader)
	if outfit:
		outfit.free()
	if mask:
		mask.free()
	return ok


func _attach_live(rig: Skeleton3D, cloth: MeshInstance3D, shell: MeshInstance3D, shader: Shader) -> bool:
	var skin := _bind_cloth(rig, cloth)
	if not skin:
		return false
	_grip = preload("res://Src/Global/graphite_grip_review.gd").new()
	if not _grip.prepare(visual, LAB + "graphite-grip.json"):
		_grip = null
		return false
	_covered = _covered_doll(rig, _doll)
	_cloth = _study_surface(cloth, shader, false)
	_cloth.name = "ReviewGraphite"
	_cloth.skin = skin
	_cloth.skeleton = NodePath("..")
	rig.add_child(_cloth)
	_mask_slot = BoneAttachment3D.new()
	_mask_slot.name = "ReviewLoomed"
	_mask_slot.bone_name = "head"
	rig.add_child(_mask_slot)
	_mask_slot.add_child(_study_surface(shell, shader, true))
	return true


func _hide_live() -> void:
	if _study_cloth and is_instance_valid(_cut):
		_cut.material_override = _study_cloth
		_porcelain.material_override = _study_mask
	_study_cloth = null
	_study_mask = null
	if _grip:
		_grip.restore()
	if is_instance_valid(_cut):
		_cut.hide()
		_open.hide()
		_porcelain.hide()
		_mask_slot.get_child(0).show()
		_cloth.material_override = _graphite
		for i in _covered.mesh.get_surface_count():
			_covered.set_surface_override_material(i, null)
	if is_instance_valid(_cloth):
		_cloth.hide()
	if is_instance_valid(_mask_slot):
		_mask_slot.hide()
	if is_instance_valid(_covered):
		_covered.hide()
	if mode >= LIVE_GRAPHITE and is_instance_valid(_starter) and _starter.is_inside_tree():
		_starter.show()
		if is_instance_valid(_doll):
			_doll.show()


func bind(player_visual: PlayerLive3DVisual) -> void:
	_hide_live()
	for extra in [_open, _cut]:
		if is_instance_valid(extra):
			extra.queue_free()
	_open = null
	_cut = null
	_porcelain = null
	_designs.clear()
	_folds = null
	_graphite = null
	_paint = 0
	if is_instance_valid(_cloth):
		_cloth.queue_free()
	if is_instance_valid(_mask_slot):
		_mask_slot.queue_free()
	if is_instance_valid(_covered):
		_covered.queue_free()
	_grip = null
	_covered = null
	_doll = null
	_cloth = null
	_mask_slot = null
	_starter = null
	_cycles_frames.clear()
	_cycles_origins.clear()
	_cycles_index = -1
	visual = player_visual
	_sheet = null
	mode = 2 if visual.cel_look_enabled else 0
	_fallback = false


func use_default() -> void:
	ink = 1
	if not OS.get_cmdline_user_args().has("--original-player"):
		select(DEEP_INK)


func cycle_ink() -> void:
	ink = (ink + 1) % WIDTHS.size()


func caption() -> String:
	var label: String = LABELS[mode]
	if mode >= CARVED:
		label += " / " + MASKS[_paint]
	if _fallback:
		label += " (live Y)" if mode == CYCLES_C else " (live)"
	return "[  %s  ]     Outline: %s (RMB)" % [label, INKS[ink]]


func select(index: int) -> void:
	if not is_instance_valid(visual) or not visual._display:
		return
	var next := wrapi(index, 0, LABELS.size())
	# Exported debug builds may omit the editor-only comparison files.
	if next != DEEP_INK and not FileAccess.file_exists(LAB + "illustrated.shader.txt"):
		next = 2 if mode == 0 else 0
	if next in [LIVE_WASH, DEEP_INK]:
		_paint = 1
		if not _load_wash():
			push_warning("Missing live wash materials. Showing Y.")
			next = INKED_STORYBOOK
		elif next == DEEP_INK and not _load_deep_ink():
			push_warning("Missing contact ink. Showing AA.")
			next = LIVE_WASH
	if next == CYCLES_C:
		if _load_cycles():
			_paint = 1
		else:
			push_warning("Missing or invalid Cycles C preview. Showing Y.")
			next = INKED_STORYBOOK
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
	_hide_live()
	if next >= LIVE_GRAPHITE:
		if _prepare_live() and (next == LIVE_GRAPHITE or _prepare_studies()):
			if next >= ILLUSTRATED_INK and not _load_folds():
				push_warning("Missing fold bake for ink review. Showing V.")
				next = STORY_INK
			_grip.activate()
			_starter.hide()
			_doll.hide()
			_covered.show()
			_cloth.show()
			_mask_slot.show()
		else:
			_hide_live()
			push_warning("Live graphite review requires starter gear, the hand fit and both study models.")
			next = 2
	# Restore the cached originals before applying an experimental override.
	visual._viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if visual.cel_look_enabled == (next != 0):
		visual._refresh_look()
	else:
		visual.set_cel_look(next != 0)
	visual._display.set_instance_shader_parameter("review_frame", -1)
	_cycles_index = -1
	_last_action = &""
	_blend_left = 0.
	if next != CYCLES_C:
		_cycles_frames.clear()
		_cycles_origins.clear()
	mode = next
	if mode >= CARVED:
		_style_study()
	if mode in [LIVE_WASH, DEEP_INK]:
		_apply_wash()
	visual._display.set_instance_shader_parameter("review_pen", mode in [ILLUSTRATED_INK, INKED_STORYBOOK, CYCLES_C, LIVE_WASH, DEEP_INK])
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
	# A new loadout can retire the starter or reset body coverage.
	if mode >= LIVE_GRAPHITE and (not is_instance_valid(_starter) or not _starter.is_inside_tree()):
		select(2)
		return
	if mode >= LIVE_GRAPHITE:
		_doll.hide()
		_grip.update()
		_grip.guard(visual, mode >= CARVED, delta)
	_clock += delta
	var mat := visual._display.material as ShaderMaterial
	visual._display.set_instance_shader_parameter("review_width", WIDTHS[ink] * (.80 if mode == PAINTERLY_CEL else 1.0))
	if mode == CYCLES_C:
		_update_cycles(delta, mat)
		return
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
