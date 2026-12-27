extends RefCounted
## Live review corrective skin. The animation tracks, sword and wrist sockets stay live.
var _sword: MeshInstance3D
var _blade: Skin
var _blade_ink: MeshInstance3D
var _guard_skin: Skin
var _blade_outline: Skin
var _right_slots := {}
var _angle := 0.0
var _hands: MeshInstance3D
var _outline: MeshInstance3D
var _original: Skin
var _original_outline: Skin
var _fit: Skin
var _rig: Skeleton3D
var _left: int
var _left_bind: Transform3D
var _chains: Array[Array] = []
var _thumb: Array[int] = []
var _thumb_offset: Vector3
var _bones: Dictionary = {}
const CURL_WEIGHT := 0.85
const HINGE_INSETS := [0.0, 0.003, 0.006]


func _vec(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func prepare(visual: PlayerLive3DVisual, path: String) -> bool:
	_hands = visual._master_hand_mesh
	_rig = visual._skeleton
	if not _hands or not _hands.skin or not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has_all(["grip", "flex", "thumb"]):
		return false
	_original = _hands.skin
	_outline = _hands.get_node_or_null("ObjectOutline")
	if _outline:
		_original_outline = _outline.skin
	_fit = _original.duplicate()
	var slots := {}
	for i in _original.get_bind_count():
		var name := _original.get_bind_name(i)
		slots[name] = i
		_bones[i] = _rig.find_bone(name)
	if not slots.has_all([&"hand.R", &"hand.L"]) or data.grip.size() != 15 or data.flex.size() != 4:
		return false
	var right_bind := _original.get_bind_pose(slots[&"hand.R"])
	_left = _bones[slots[&"hand.L"]]
	_left_bind = _original.get_bind_pose(slots[&"hand.L"])
	# Each carved sword finger has a constant transform in the sword hand.
	for key in data.grip:
		if not slots.has(key) or not key.ends_with(".R"):
			return false
		var t: Array = data.grip[key]
		var pose := Transform3D(_vec(t[0]), _vec(t[1]), _vec(t[2]), _vec(t[3]))
		_fit.set_bind_name(slots[key], &"hand.R")
		_fit.set_bind_pose(slots[key], right_bind * pose)
	for finger in data.flex:
		var points: Array = data.flex[finger]
		var chain := [_vec(points[0])]
		for j in 3:
			var name := StringName("%s.0%d.L" % [finger, j+1])
			if not slots.has(name) or _bones[slots[name]] < 0:
				return false
			var slot: int = slots[name]
			_fit.set_bind_name(slot, &"hand.L")
			var start := _vec(points[j+1])
			var end := _vec(points[j+2])
			# Sink the segment base slightly into the preceding round hinge.
			start += start.direction_to(end) * HINGE_INSETS[j]
			chain.append([slot, start, end])
		_chains.append(chain)
	_sword = visual._sword_mesh
	if _sword and _sword.skin:
		_blade = _sword.skin
		_guard_skin = _blade.duplicate()
		_blade_ink = _sword.get_node_or_null("ObjectOutline")
		if _blade_ink:
			_blade_outline = _blade_ink.skin
		for i in _fit.get_bind_count():
			if _fit.get_bind_name(i) == &"hand.R":
				_right_slots[i] = _fit.get_bind_pose(i)
	_thumb_offset = _vec(data.thumb)
	for j in 3:
		var name := StringName("thumb.0%d.L" % (j+1))
		if not slots.has(name) or _bones[slots[name]] < 0:
			return false
		_thumb.append(slots[name])
		_fit.set_bind_name(slots[name], &"hand.L")
	return true


func activate() -> void:
	_hands.skin = _fit
	if _outline:
		_outline.skin = _fit


func restore() -> void:
	_reset_guard()
	if is_instance_valid(_hands) and _hands.skin == _fit:
		_hands.skin = _original
	if is_instance_valid(_outline) and _outline.skin == _fit:
		_outline.skin = _original_outline


func _relative(palm_inverse: Transform3D, slot: int) -> Transform3D:
	return palm_inverse * _rig.get_bone_global_pose(_bones[slot]) * _original.get_bind_pose(slot)


func _set_pose(slot: int, local: Transform3D) -> void:
	var pose := _left_bind * local
	if not _fit.get_bind_pose(slot).is_equal_approx(pose):
		_fit.set_bind_pose(slot, pose)


func update() -> void:
	var inverse := (_rig.get_bone_global_pose(_left) * _left_bind).affine_inverse()
	# Keep the animated relative bends. Rebuild the chain from each fitted
	# socket so the fingers remain seated as the grapple hand opens.
	for chain in _chains:
		var pivot: Vector3 = chain[0]
		var parent := Basis.IDENTITY
		var bent := Basis.IDENTITY
		for j in range(1, chain.size()):
			var part: Array = chain[j]
			var slot: int = part[0]
			var source := _relative(inverse, slot).basis.orthonormalized()
			var turn := (parent.transposed() * source).get_rotation_quaternion()
			bent = bent * Basis(Quaternion.IDENTITY.slerp(turn, CURL_WEIGHT))
			parent = source
			var local := Transform3D(bent, pivot - bent * part[1])
			_set_pose(slot, local)
			pivot = local * part[2]
	for slot in _thumb:
		var local := _relative(inverse, slot)
		local.origin += _thumb_offset
		_set_pose(slot, local)


func _reset_guard() -> void:
	if is_instance_valid(_sword) and _sword.skin == _guard_skin:
		_sword.skin = _blade
	if is_instance_valid(_blade_ink) and _blade_ink.skin == _guard_skin:
		_blade_ink.skin = _blade_outline
	for slot in _right_slots:
		_fit.set_bind_pose(slot, _right_slots[slot])
	_angle = 0.0


# Rotate the fitted palm, all fingers and blade around one wrist seat. Never
# move an animated bone, contact point or trail socket for a guard study.
func guard(visual: PlayerLive3DVisual, enabled: bool, delta: float) -> void:
	# The throw overlay clears its logical name when returning to the idle clip.
	var idle := visual._current_action == &"idle_4" and visual._logical_animation in [&"Idle", &""]
	if not enabled or not idle or visual._door_active or not is_instance_valid(_sword):
		if _angle != 0.0:
			_reset_guard()
		return
	_angle = move_toward(_angle, 17.0, delta * 170.0)
	var hand := _rig.get_bone_global_pose(_rig.find_bone("hand.R"))
	var axis := (hand.basis.inverse() * Vector3.RIGHT).normalized()
	var pivot: Vector3 = PlayerLive3DVisual.MASTER_WRIST_SEATS["R"][0]
	var turn := Basis(axis, deg_to_rad(_angle))
	var offset := Transform3D(turn, pivot - turn * pivot)
	for slot in _right_slots:
		_fit.set_bind_pose(slot, offset * _right_slots[slot])
	for i in _blade.get_bind_count():
		if _blade.get_bind_name(i) == &"hand.R":
			_guard_skin.set_bind_pose(i, offset * _blade.get_bind_pose(i))
	_sword.skin = _guard_skin
	if _blade_ink:
		_blade_ink.skin = _guard_skin
