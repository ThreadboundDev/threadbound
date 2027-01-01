@tool
class_name PlayerLive3DVisual
extends Node2D

const MODEL := preload("res://Assets/Threadborne/Player/Equipped3DTest/threadborne_equipped_combat_swings.glb")
const DOLL_PREVIEW_PATH := "res://Assets/Threadborne/Player/LocalDoll/threadborne_doll_equipped.glb"
const MODULAR_DOLL_PATH := "res://Assets/Threadborne/Player/LocalDoll/threadborne_doll_modular.glb"
const APPROVED_IDLE := preload("res://Src/Characters/Player/Animations/approved_idle_4.tres")
const APPROVED_IDLE_VARIATION := preload("res://Src/Characters/Player/Animations/approved_idle_2.tres")
const APPROVED_IDLE_CLIP := &"approved/idle_4"
const MASTER_HANDS_MESH := "Master_Wrists_and_Hands"
# Each entry pairs the master ball center in hand space with its approved seat in forearm space.
const MASTER_WRIST_SEATS := {
	"L": [Vector3(-0.013156, -0.002788, 0.026796), Vector3(-0.006148, 0.255651, -0.010572)],
	"R": [Vector3(0.013163, -0.003584, 0.026722), Vector3(0.004329, 0.268128, -0.026755)],
}
const EQUIPMENT_VISUALS := preload("res://Src/Equipment/Visuals/player_equipment_visuals.gd")
const AUTHORED_ATTACKS := preload("res://Assets/Threadborne/Player/Equipped3DTest/threadborne_authored_attacks.glb")
const SWORD_SWEEP := preload("res://Src/VFX/sword_sweep_vfx.gd")
const THREAD_SWEEP := preload("res://Src/VFX/thread_sword_sweep.gd")
const OUTLINE_SHADER := preload("res://Src/Characters/Player/player_live_3d_outline.gdshader")
const MESH_OUTLINE_SHADER := preload("res://Src/Characters/Player/player_mesh_outline.gdshader")
const CEL_SHADER := preload("res://Src/Characters/Player/player_cel_toon.gdshader")
const OUTLINE_DEFAULT_COLOR := Color(0.015, 0.012, 0.012, 1.0)
const CEL_OUTLINE_COLOR := Color("2e2622")
const CEL_OUTLINE_PIXELS := 1.25
# Separate depth-tested contours stay visible when equipment overlaps the torso.
const WEAPON_INK := Color("241b1c")
const WEAPON_EDGE_PIXELS := {&"Threadborne_Sword": 1.75, &"Shield_Original_Front": 1.75}
const CEL_SMALL_OUTLINE_FACTOR := 0.45
const CEL_SMALL_OUTLINE_PARTS: Array[String] = ["hand", "master_wrists", "grapple", "needle", "coil", "strap", "reel"]
static var _outline_mesh_cache: Dictionary = {}

const LOOPING_ACTIONS := {
	&"idle_4": true,
	&"run_1": true,
	&"run_2": true,
	&"walk_1": true,
	&"walk_2": true,
	&"block_idle_1": true,
	&"crouch_idle_1": true,
	&"crouch_block_idle_1": true,
	&"grapple_swinging_1": true,
	&"water_idle_1": true,
	&"swimming_1": true,
	&"hanging_idle_1": true,
}

const IDLE_VARIATIONS: Array[StringName] = [&"idle_1", &"idle_2", &"idle_3"]

const LOWER_BODY_BONES: Array[StringName] = [
	&"pelvis",
	&"thigh.L", &"shin.L", &"foot.L", &"toe.L",
	&"thigh.R", &"shin.R", &"foot.R", &"toe.R",
]

@export var enabled := true
@export var model_scene: PackedScene = MODEL
@export var viewport_size := Vector2i(1600, 1200)
@export var display_scale := Vector2(0.25, 0.25)
@export_range(0.0, 12.0, 0.5) var ground_contact_inset := 0.0
@export var camera_size := 2.8
@export var object_outline_width := 2.0
@export var material_colored_outline := false
@export var cel_look_enabled := false
@export_range(0.0, 2.0, 0.01) var character_light_scale := 1.0
@export var receive_level_lighting := true
@export var idle_variation_delay := 6.0
@export var base_playback_speed := 1.25
@export_range(0.0, 1.0, 0.05) var upright_idle_strength := 1.0
@export_range(0.0, 1.0, 0.05) var upright_run_strength := 1.0
@export_range(0.0, 1.0, 0.05) var run_sword_arm_motion := 1.0
@export var grapple_throw_duration := 0.30
@export var roll_duration := 0.30
@export_range(1.0, 4.0, 0.1) var water_dash_animation_speed := 2.0
@export var wall_cling_entry_duration := 0.18
@export var neutral_special_duration := 1.20
@export_range(0.0, 0.3, 0.01) var swim_turn_commit_delay := 0.10
@export_range(0.0, 20.0, 0.5) var water_attack_forward_tilt_degrees := 10.0
@export_range(0.0, 1.0, 0.05) var water_attack_swim_leg_blend := 0.75
@export_range(0.0, 1.0, 0.05) var water_attack_leg_motion_strength := 0.65

@export_group("Sword Smear")
@export var sword_smear_enabled := true
@export var filled_sweep_enabled := true
@export_range(1.0, 2.0, 0.05) var spin_vfx_scale := 1.25
@export var spin_vfx_vertical_offset := -28.0

var _player: CharacterBody2D
var _viewport: SubViewport
var _model_root: Node3D
var _animation_player: AnimationPlayer
var _skeleton: Skeleton3D
var _pelvis_index := -1
var _left_upper_arm_index := -1
var _left_hand_index := -1
var _shield_plant_thrust := -1.0
var _right_upper_arm_index := -1
var _right_hand_index := -1
var _rising_slash_angle := NAN
# The sword is low behind the hips at the end of the first grounded swing.
const RISE_GUARD_TIME := 1.0
var _rise_grounded := false
var _rise_load := 0.0
var _rise_phase := -1.0
var _twin_phase := -1.0
var _sword_spike_phase := -1.0
var _spike_entry := 0.0
var _pelvis_rest_y := 0.0
var _display: Sprite2D
var _display_rest_position := Vector2.ZERO
var _land_display_offset := Vector2.ZERO
var _sole_probes: Array[Dictionary] = []
var _seat_turn := 0.0
var _door_active := false
var _door_entering := true
var _door_progress := 0.0
var _door_start_yaw := 0.0
var _camera: Camera3D
var _sword_mesh: MeshInstance3D
var _master_hand_mesh: MeshInstance3D
var equipment_visuals: PlayerEquipmentVisuals
var _sword_sweep: SwordSweepVFX
var _thread_sweep: Node2D
var _sweep_phase := -1.0
var _sweep_facing := 0
var _clips: Dictionary = {}
var _logical_animation: StringName = &""
var _current_action: StringName = &""
var _queued_action: StringName = &""
var _idle_elapsed := 0.0
var _idle_sword_clearance_weight := 0.0
var _idle_variant_index := 0
var _lower_sampler_root: Node3D
var _lower_sampler_player: AnimationPlayer
var _lower_sampler_skeleton: Skeleton3D
var _lower_sampler_action: StringName = &""
var _upper_body_overlay_active := false
var _air_slash_active := false
var _water_attack_blend := 0.0
var _action_sequence: Array[StringName] = []
var _action_sequence_name: StringName = &""
var _swim_visual_facing := 1
var _swim_turn_candidate := 0
var _swim_turn_elapsed := 0.0


func _ready() -> void:
	process_priority = 100
	# Use the local art candidate when present; public checkouts keep their bundled
	# player. The comparison flag lets reviewers run the original without edits.
	if model_scene == MODEL and not OS.get_cmdline_user_args().has("--original-player"):
		if ResourceLoader.exists(MODULAR_DOLL_PATH) and EQUIPMENT_VISUALS.default_assets_available():
			model_scene = load(MODULAR_DOLL_PATH) as PackedScene
		elif ResourceLoader.exists(DOLL_PREVIEW_PATH):
			model_scene = load(DOLL_PREVIEW_PATH) as PackedScene
		elif OS.get_cmdline_user_args().has("--doll-preview"):
			push_error("Doll preview export is missing; run tools/art/prepare_doll_game_model.py")
	_player = get_parent() as CharacterBody2D
	if not enabled or not _player:
		return
	if not Engine.is_editor_hint():
		_swim_visual_facing = int(_player.get("last_direction"))
	_build_viewport()
	if Engine.is_editor_hint():
		_hide_legacy_visuals()
		if _animation_player and _clips.has(&"idle_4"):
			_animation_player.play(_clips[&"idle_4"], 0.0)
			_animation_player.seek(0.0, true)
			_animation_player.pause()
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	_sword_sweep = SWORD_SWEEP.new()
	_sword_sweep.name = "SwordSweep"
	_sword_sweep.z_index = 15
	add_child(_sword_sweep)
	_sword_sweep.set_as_top_level(true)
	_thread_sweep = THREAD_SWEEP.new()
	_thread_sweep.name = "ThreadSwordSweep"
	add_child(_thread_sweep)
	_thread_sweep.set_as_top_level(true)
	_player.ready.connect(_connect_attack_contact, CONNECT_ONE_SHOT)
	_hide_legacy_visuals()
	play_gameplay_animation(&"Idle")


func _process(delta: float) -> void:
	if not enabled or not _display:
		return
	_hide_legacy_visuals()
	if Engine.is_editor_hint():
		return
	if _master_hand_mesh and (_door_active or _upper_body_overlay_active):
		for side: String in MASTER_WRIST_SEATS:
			var hand := _skeleton.find_bone("hand." + side)
			_skeleton.set_bone_global_pose_override(hand, Transform3D.IDENTITY, 0.0, false)
	if equipment_visuals:
		var gloves = _player.get("current_gloves")
		equipment_visuals.set_grapple_stowed(not gloves or gloves.grapple_state == BaseGloves.GrappleState.STOWED)
	if _door_active:
		if equipment_visuals and equipment_visuals.cloth_motion:
			equipment_visuals.cloth_motion.reset()
		_seat_master_wrists()
		_update_house_door_pose()
		return
	var facing := _get_visual_facing(delta)
	if _logical_animation in [&"Dash", &"Water_Dash"]:
		var wet: bool = _player.is_in_prototype_water()
		if wet != (_logical_animation == &"Water_Dash"):
			play_gameplay_animation(&"Dash")
	_display.flip_h = facing < 0
	var display_offset := _land_display_offset
	if _player.is_in_prototype_water():
		display_offset = Vector2(0, -127.5 / display_scale.y)
	elif _player.is_on_floor():
		display_offset.y += ground_contact_inset / display_scale.y
	# Sit faces across the game plane in the imported clip. Turn the
	# rendered doll toward the camera without changing gameplay facing.
	var resting := bool(_player.get("_save_point_sitting_down")) or bool(_player.get("_save_point_seated"))
	if resting or _seat_turn > 0.0:
		_seat_turn = move_toward(_seat_turn, 1.0 if resting else 0.0, delta * 3.0)
		var turn := smoothstep(0.0, 1.0, _seat_turn)
		_model_root.rotation.y = -PI * .5 * turn
		display_offset.y += 42.0 * turn / display_scale.y
	_display.offset = display_offset
	_sync_special_medium()
	if _air_slash_active and (not _player.is_attacking or not _player.current_attack_uses_air_double):
		_air_slash_active = false
		_lower_sampler_action = &""
		_skeleton.clear_bones_global_pose_override()
	_update_swim_direction(delta, facing)
	_update_idle_variation(delta)
	if _upper_body_overlay_active:
		_sync_lower_body_sampler()
		_apply_lower_body_overrides()
	elif _skeleton:
		_skeleton.clear_bones_global_pose_override()
	if _air_slash_active and _player.is_in_prototype_water() and _player.water_combo_step < 0:
		_apply_water_attack_blend(delta)
	_apply_grapple_aim_override()
	_apply_idle_sword_clearance(delta)
	_apply_run_sword_arm_motion()
	_apply_shield_plant_thrust()
	if _air_slash_active and _current_action == &"air_attack_forward" and _twin_phase < 0.0:
		# Lead with the knee on the advancing cut. Pull the shield away
		# from the mask and spread the legs to brake after extension.
		var plane := (_skeleton.global_basis.inverse() * _camera.global_basis).orthonormalized()
		var key := get_current_action_position() * 30.0
		var reach := smoothstep(1.0, 7.0, key) * (1.0 - smoothstep(9.0, 15.0, key))
		_turn_joint(&"thigh.L", plane.z, 0.44 * reach)
		_turn_joint(&"shin.L", plane.z, -0.32 * reach)
		_turn_joint(&"upper_arm.L", plane.z, -0.65 * reach)
	_apply_rising_slash_sword()
	_seat_master_wrists()
	if _skeleton and _pelvis_index >= 0:
		var pelvis_displacement := (
			_skeleton.get_bone_global_pose(_pelvis_index).origin.y - _pelvis_rest_y
		)
		if _player.is_in_prototype_water():
			# Swimming movement belongs to the CharacterBody. Cancel both positive
			# and negative authored pelvis translation so changing to an attack clip
			# cannot move the rendered character independently by several pixels.
			_model_root.position.y = -pelvis_displacement
			if _player.water_combo_step >= 0 or _is_water_special_active():
				var offset := _skeleton.get_bone_global_rest(_pelvis_index).origin - _skeleton.get_bone_global_pose(_pelvis_index).origin
				_model_root.position.x = offset.x
				_model_root.position.z = offset.z
			else:
				_model_root.position.x = 0.0
				_model_root.position.z = 0.0
		else:
			_model_root.position.x = 0.0
			_model_root.position.z = 0.0
			# On land, compensate only upward motion so attacks keep their feet planted
			# without pulling naturally crouched poses away from the floor.
			_model_root.position.y = -maxf(0.0, pelvis_displacement)
			if _player.is_on_floor() and _current_action not in [&"run_1", &"run_2", &"roll_1", &"jump_1", &"jump_2"]:
				# Crouched and planted poses need the soles, not the pelvis, aligned
				# with the floor. Preserve authored flight phases in runs/rolls/jumps.
				_model_root.position.y = -_sole_height()
	_update_sword_smears(delta)
	if equipment_visuals and equipment_visuals.cloth_motion:
		equipment_visuals.cloth_motion.advance(delta,_player.global_position,_player.velocity,float(facing))


func _sole_height() -> float:
	var height := INF
	for probe: Dictionary in _sole_probes:
		var point: Vector3 = _skeleton.get_bone_global_pose(probe.bone) * probe.point
		height = minf(height, point.y)
	return height if is_finite(height) else 0.0


func begin_house_door_transition(entering: bool) -> void:
	_door_active = true
	_door_entering = entering
	_door_progress = 0.0
	_door_start_yaw = PI if _player.last_direction < 0 else 0.0
	_play_action(&"walk_1", &"idle_4", 0.0, true)
	_update_house_door_pose()


func set_house_door_progress(progress: float) -> void:
	_door_progress = clampf(progress, 0.0, 1.0)
	_update_house_door_pose()


func _update_house_door_pose() -> void:
	var p := _door_progress
	var depth := smoothstep(0.16,0.57,p) if _door_entering else 1.0-smoothstep(0.55,0.9,p)
	if _door_entering:
		depth *= 1.0-smoothstep(0.66,1.0,p)
	var turn := smoothstep(0.0,0.25,p)*(1.0-smoothstep(0.72,1.0,p)) if _door_entering else 1.0-smoothstep(0.62,1.0,p)
	# The walk clip faces into the doorway on entry and toward the camera on
	# exit. Reusing the away-facing yaw made leaving look like walking back in.
	var door_yaw := PI*0.5 if _door_entering else -PI*0.5
	_model_root.rotation.y = lerp_angle(_door_start_yaw, door_yaw, turn)
	_model_root.position = Vector3.ZERO
	_model_root.position.y = -_sole_height()
	_display.flip_h = false
	_display.rotation = 0.0
	_display.scale = display_scale*(1.0-0.10*depth)
	_display.offset = _land_display_offset
	_display.position = _display_rest_position-Vector2(0,8.0*depth)
	# Reconcile the indoor/outdoor floor while fully behind the doorway.
	_display.modulate.a = 1.0-smoothstep(0.43,0.57,p)+smoothstep(0.66,0.9,p)


func end_house_door_transition() -> void:
	_door_active = false
	_model_root.rotation.y = 0.0
	_display.scale = display_scale
	_display.position = _display_rest_position
	_display.modulate.a = 1.0
	_display.flip_h = _player.last_direction < 0
	_logical_animation = &""
	play_gameplay_animation(&"Idle")


func _exit_tree() -> void:
	# The generated composite is a sibling, not a serialized scene node.
	if Engine.is_editor_hint() and is_instance_valid(_display):
		_display.queue_free()


func _update_swim_direction(delta: float, facing: int) -> void:
	if _player.water_combo_step >= 0:
		# Present the full grounded motion with a small lean into the strike.
		# Pivot at the swimmer's collision center, never at the planted feet.
		_display.rotation = deg_to_rad(water_attack_forward_tilt_degrees) * facing
		var center := (_player.get_node("CollisionShape2D") as CollisionShape2D).position
		_display.position = center + (_display_rest_position-center).rotated(_display.rotation)
		return
	if _is_water_special_active():
		_display.rotation = 0.0
		_display.position = _display_rest_position
		return
	var swimming: bool = _player.is_in_prototype_water() and (_logical_animation in [&"Swim", &"Water_Dash"] or _air_slash_active) and not _upper_body_overlay_active
	if not swimming:
		_display.rotation = 0.0
		_display.position = _display_rest_position
		return
	if _player.velocity.length() > 20.0:
		var direction := _player.velocity.normalized()
		# The mirrored clip points left; rotate from that axis rather than right.
		var target := direction.angle() - (PI if facing < 0 else 0.0)
		_display.rotation = lerp_angle(_display.rotation, target, 1.0-exp(-14.0*delta))
	else:
		_display.rotation = lerp_angle(_display.rotation, 0.0, 1.0-exp(-14.0*delta))
	# Rotate around the collision center rather than swinging around the feet.
	var center := (_player.get_node("CollisionShape2D") as CollisionShape2D).position
	_display.position = center + (_display_rest_position-center).rotated(_display.rotation)


func _get_visual_facing(delta: float) -> int:
	var authored_facing := int(_player.get("last_direction"))
	if _player.water_combo_step >= 0 or _is_water_special_active():
		authored_facing = -1 if _player.attack_direction.x < 0.0 else 1
		_swim_visual_facing = authored_facing
		_swim_turn_candidate = 0
		_swim_turn_elapsed = 0.0
		return authored_facing
	if not _player.is_in_prototype_water():
		_swim_visual_facing = authored_facing
		_swim_turn_candidate = 0
		_swim_turn_elapsed = 0.0
		return authored_facing
	# Input changes last_direction before swim momentum has actually reversed.
	# Hold the old presentation through the near-zero crossover. Even after the
	# velocity changes sign, require a short committed travel window before
	# mirroring: a swim frame is asymmetric, so one-frame left/right alternation
	# reads as a broken pose rather than a responsive turn.
	if absf(_player.velocity.x) <= 20.0:
		_swim_turn_candidate = 0
		_swim_turn_elapsed = 0.0
		return _swim_visual_facing
	var motion_facing := -1 if _player.velocity.x < 0.0 else 1
	if motion_facing == _swim_visual_facing:
		_swim_turn_candidate = 0
		_swim_turn_elapsed = 0.0
		return _swim_visual_facing
	if _swim_turn_candidate != motion_facing:
		_swim_turn_candidate = motion_facing
		_swim_turn_elapsed = 0.0
	else:
		_swim_turn_elapsed += delta
	if _swim_turn_elapsed >= swim_turn_commit_delay:
		_swim_visual_facing = motion_facing
		_swim_turn_candidate = 0
		_swim_turn_elapsed = 0.0
	return _swim_visual_facing


func play_gameplay_animation(logical_name: StringName) -> void:
	if not _animation_player:
		return
	if _player.current_attack_uses_air_double and logical_name in [&"Air_Double_Attack", &"Pogo_Attack"]:
		# The attack entry point owns the clip; keep the preceding swim phase
		# available for its lower-body sampler rather than flashing a placeholder.
		return
	if logical_name == &"Dash" and _player.is_in_prototype_water():
		logical_name = &"Water_Dash"
	if _upper_body_overlay_active:
		# Locomotion changes continue feeding the hidden lower-body sampler while
		# casting_2 owns the torso and arms.
		_logical_animation = logical_name
		return
	if _logical_animation == logical_name:
		return
	var was_water_dash := _logical_animation == &"Water_Dash"
	_logical_animation = logical_name
	_idle_elapsed = 0.0
	var selection := _select_action(logical_name)
	if logical_name == &"Double_Jump":
		# Reuse the takeoff, even when jump_1 is already playing mid-ascent.
		_play_action(selection.action, &"", 0.0, true, selection.speed)
		return
	if logical_name == &"Water_Dash":
		_play_action(&"swimming_1", &"", 0.0, true, water_dash_animation_speed)
		return
	if was_water_dash and logical_name == &"Swim":
		# Same clip, different rate: explicitly restore ordinary swimming speed.
		_play_action(&"swimming_1", &"", 0.0, true, 1.0)
		return
	if logical_name == &"Dash":
		var roll_speed := get_action_duration(&"roll_1") / maxf(roll_duration, 0.01)
		_play_action(&"roll_1", &"idle_4", 0.0, true, roll_speed / base_playback_speed)
		return
	if logical_name == &"Wall_Cling":
		var entry_speed := (
			get_action_duration(&"jump_into_wall_hang_1")
			/ maxf(wall_cling_entry_duration, 0.01)
		)
		_play_action(
			&"jump_into_wall_hang_1",
			&"hanging_idle_1",
			0.0,
			true,
			entry_speed / base_playback_speed
		)
		return
	if logical_name == &"Neutral_Special_Attack":
		var action: StringName = &"water_neutral_special" if _player.is_in_prototype_water() else &"power_up_1"
		var power_speed := (
			get_action_duration(action)
			/ maxf(neutral_special_duration, 0.01)
		)
		_play_action(action, &"", 0.0, true, power_speed / base_playback_speed)
		return
	if logical_name == &"Sit":
		_start_action_sequence(&"save_point_sit", [&"turn_1", &"stand_to_sit_1"])
		return
	_play_action(selection.action, selection.get("fallback", &""), selection.get("start", 0.0), false, selection.get("speed", 1.0))


func play_grapple_throw() -> void:
	if not _animation_player or _upper_body_overlay_active:
		return
	_begin_upper_body_grapple_throw()


func cancel_grapple_throw() -> bool:
	if not _upper_body_overlay_active:
		return false
	_finish_upper_body_overlay()
	return true


func play_water_entry() -> void:
	_cancel_upper_body_overlay()
	_action_sequence.clear()
	_action_sequence_name = &"water_entry"
	_current_action = &""
	_play_action(&"jumping_into_water_1", &"swimming_1", 0.0, true, 1.45)


func finish_water_entry() -> void:
	# Replacing casting_2 stops its animation_finished signal. Clear its owned
	# overlay first, or locomotion keeps updating only the hidden leg sampler.
	_cancel_upper_body_overlay()
	_action_sequence.clear()
	_action_sequence_name = &""
	_logical_animation = &""
	_current_action = &""
	_play_action(&"swimming_1" if _player.is_in_prototype_water() else &"jump_1", &"", 0.0, true)


func play_save_point_stand() -> void:
	_start_action_sequence(&"save_point_stand", [&"sit_to_stand_1", &"turn_2"])


func is_action_sequence_playing(sequence_name: StringName = &"") -> bool:
	return (
		_action_sequence_name != &""
		and (sequence_name == &"" or _action_sequence_name == sequence_name)
	)


func set_ledge_climb_progress(progress: float) -> void:
	if not _animation_player:
		return
	var clip := _clips.get(&"get_up_from_hang_1", &"") as StringName
	if clip == &"":
		return
	if _current_action != &"get_up_from_hang_1":
		_logical_animation = &"Ledge_Climb"
		_current_action = &"get_up_from_hang_1"
		_queued_action = &""
		_animation_player.play(clip, 0.05)
	var animation := _animation_player.get_animation(clip)
	_animation_player.seek(clampf(progress, 0.0, 0.999) * animation.length, true)
	_animation_player.pause()


func play_block_impact(crouched: bool) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = &"Crouch_Block" if crouched else &"Block"
	_play_action(
		&"crouch_block_2" if crouched else &"impact_1",
		&"crouch_block_idle_1" if crouched else &"block_idle_1"
	)


func play_shield_plant_pose(releasing: bool) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = &"Shield_Plant_Release" if releasing else &"Shield_Plant"
	if releasing:
		_play_action(&"crouch_block_idle_1", &"", 0.0, true, 1.0, 0.06)
		set_shield_plant_thrust(0.0)
	else:
		var enter_speed := get_action_duration(&"crouch_block_1") / (0.12 * base_playback_speed)
		_play_action(&"crouch_block_1", &"crouch_block_idle_1", 0.0, true, enter_speed, 0.04)
		set_shield_plant_thrust(-1.0)


func set_shield_plant_thrust(progress: float) -> void:
	_shield_plant_thrust = progress


func _apply_shield_plant_thrust() -> void:
	if _shield_plant_thrust < 0.0 or _left_upper_arm_index < 0 or _left_hand_index < 0:
		return
	# Wind back, drive the shield through the impact beat, then return to guard.
	# Camera right is the forward side of the rig before its 2D display is mirrored.
	var phase := _shield_plant_thrust
	var reach := -0.11 * sin(clampf(phase / 0.20, 0.0, 1.0) * PI * 0.5)
	if phase > 0.20:
		reach = lerpf(-0.11, 0.32, smoothstep(0.20, 0.35, phase))
	if phase > 0.48:
		reach = 0.32 * (1.0 - smoothstep(0.48, 1.0, phase))
	var shoulder := _skeleton.get_bone_global_pose(_left_upper_arm_index)
	var shoulder_to_hand := _skeleton.get_bone_global_pose(_left_hand_index).origin - shoulder.origin
	var forward := (_skeleton.global_basis.inverse() * _camera.global_basis.x).normalized()
	var target := shoulder_to_hand + forward * reach + Vector3.UP * maxf(reach, 0.0) * 0.24
	if shoulder_to_hand.length_squared() > 0.001 and target.length_squared() > 0.001:
		var rotation := Quaternion(shoulder_to_hand.normalized(), target.normalized())
		shoulder.basis = Basis(rotation) * shoulder.basis
		_skeleton.set_bone_global_pose_override(_left_upper_arm_index, shoulder, 1.0, true)


func play_hurt(heavy: bool, crouched: bool) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = &"Hurt"
	if crouched:
		_play_action(&"crouching_3")
	else:
		_play_action(&"impact_3" if heavy else &"impact_2")


func play_death(forward: bool) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = &"Death"
	_play_action(&"death_2" if forward else &"death_1")


func play_ground_combo_strike(strike_index: int, crouched: bool, playback_speed: float) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = StringName("Ground_Strike_%d" % strike_index)
	_idle_elapsed = 0.0
	if crouched:
		_play_action(&"slash_5", &"", 0.0, true, playback_speed)
		return
	var starts := [0.0, 1.15, 2.33]
	_play_action(
		&"slash_2",
		&"",
		starts[clampi(strike_index, 0, starts.size() - 1)],
		true,
		playback_speed
	)


func play_air_attack(playback_speed: float) -> float:
	_cancel_upper_body_overlay()
	_air_slash_active = true
	_logical_animation = &"Air_Double_Attack"
	_idle_elapsed = 0.0
	_skeleton.clear_bones_global_pose_override()
	var action: StringName = &"air_attack_forward"
	if _player.is_in_prototype_water():
		action = StringName("water_combo_%d" % (_player.water_combo_step + 1)) if _player.water_combo_step >= 0 else &"water_attack_idle"
		_water_attack_blend = clampf(_player.velocity.length() / 120.0, 0.0, 1.0)
	elif _player.attack_direction.y > 0.55:
		action = &"air_attack_down"
	elif _player.attack_direction.y < -0.55:
		action = &"air_attack_up"
	# A paused, manually sampled attack cannot advance a crossfade. Even
	# with a moving clip clock it would keep the entire outgoing idle pose.
	var blend := 0.01 if action in [&"air_attack_up", &"air_attack_down"] else 0.04
	if action == &"air_attack_forward":
		blend = 0.0
	_play_action(action, &"", 0.0, true, playback_speed / base_playback_speed, blend)
	return get_action_duration(action) / maxf(playback_speed, 0.01)


func play_rising_slash(grounded: bool) -> void:
	_cancel_upper_body_overlay()
	_logical_animation = &"Rising_Slash"
	_idle_elapsed = 0.0
	_air_slash_active = false
	_rise_grounded = grounded
	_play_action(&"slash_2" if grounded else &"jump_1", &"", 0.0, true, 1.0, 0.0)
	_rise_phase = 0.0


func sample_rising_slash(load_phase: float, flight: float, angle: float) -> void:
	_rising_slash_angle = angle
	_rise_phase = flight
	_rise_load = load_phase
	if load_phase < 1.0:
		# Keep the grounded grip intact as the knees compress. In the air
		# gather the legs instead of cutting back to a planted stance.
		if _rise_grounded:
			sample_attack_pose(RISE_GUARD_TIME)
		else:
			sample_attack_pose(0.35 - 0.12 * load_phase)
		return
	if _current_action != &"jump_1":
		_play_action(&"jump_1", &"", 0.0, true, 1.0, 0.0)
	var tuck := 0.205 * (1.0 - smoothstep(0.0, 0.34, flight)) if not _rise_grounded else 0.0
	sample_attack_pose(0.025 + 0.42 * flight + tuck)


func sample_twin_cut(phase: float) -> void:
	_twin_phase = phase
	if phase >= 0.0:
		sample_attack_pose(phase * get_action_duration(&"air_attack_forward"))


func sample_sword_spike(phase: float) -> void:
	if phase == 0.0:
		# Carry the actual pose into the overhead, including late taps
		# made just as the underhand swing starts to recover.
		_spike_entry = _twin_phase
	_sword_spike_phase = phase
	if phase >= 0.0:
		sample_twin_cut(lerpf(_spike_entry, 1.0, phase))


# A low cross-body draw, then an outside recovery beside the sword leg.
# The underhand cut feeds straight into the high guard for the spike.
func _pose_twin_cut(plane: Basis) -> void:
	var t := _twin_phase
	var draw := smoothstep(0.015, 0.32, t)
	var open := smoothstep(0.06, 0.31, t)
	var drop := smoothstep(0.32, 0.53, t)
	var lift := smoothstep(0.52, 0.79, t)
	var wind := 1.0 - draw
	var coil := drop - lift
	var spike := _sword_spike_phase
	var chop := smoothstep(0.15, 0.57, spike)
	var release := smoothstep(0.81, 1.0, t)
	if spike >= 0.0:
		release = smoothstep(0.81, 1.0, _spike_entry) * (1.0 - smoothstep(0.0, 0.15, spike))
	var high := lift - chop - release
	var follow := chop - smoothstep(0.65, 1.0, spike)
	var recover := release + smoothstep(0.65, 1.0, spike)
	var outside := draw - drop
	var lead := smoothstep(0.0, 0.23, spike) - smoothstep(0.26, 0.52, spike)
	_turn_joint(&"pelvis", plane.y, -0.48 * wind + 0.42 * outside - 0.32 * coil)
	_turn_joint(&"spine", plane.z, -0.18 * wind - 0.20 * coil + 0.54 * high + 0.15 * lead - 0.43 * follow)
	_turn_joint(&"chest", plane.y, -0.38 * wind + 0.36 * outside - 0.40 * coil - 0.18 * high)
	_turn_joint(&"head", plane.z, 0.18 * coil - 0.40 * high - 0.13 * lead + 0.18 * follow)
	_turn_joint(&"thigh.R", plane.z, 0.45 * outside + 0.72 * high + 0.26 * lead - 0.20 * coil)
	_turn_joint(&"shin.R", plane.z, -0.66 * outside - 0.85 * high - 0.24 * lead)
	_turn_joint(&"thigh.L", plane.z, 0.35 * coil - 0.30 * follow)
	_turn_joint(&"upper_arm.L", plane.z, -0.92 * (1.0 - high) - 1.10 * outside)
	var hand := 1.09 * wind - 0.54 * outside + 1.48 * coil - 1.06 * high + 1.04 * follow + 0.23 * recover
	var blade := (0.44 * (1.0 - open) - 0.55 * (open - drop) + 1.38 * coil
			- 1.99 * high - 0.50 * lead + 1.32 * follow - 0.62 * recover)
	var side := 1.02 * wind - 0.86 * outside - 0.38 * coil - 0.12
	var yaw := 2.65 * (1.0 - smoothstep(0.01, 0.22, t)) + 1.40 * sin(PI * drop)
	_pose_sword_arm(plane, hand, side, yaw, blade)
	var join := smoothstep(0.63, 0.79, t) * (1.0 - recover)
	if join > 0.0:
		_brace_sword(plane, join)


# Fold the support elbow out around the head. Solve to the sword wrist
# with the rig's own segment lengths so the buckler stays on the far arm.
func _brace_sword(plane: Basis, weight: float) -> void:
	var elbow := _skeleton.find_bone("forearm.L")
	var shoulder := _skeleton.get_bone_global_pose(_left_upper_arm_index).origin
	var joint := _skeleton.get_bone_global_pose(elbow).origin
	var wrist := _skeleton.get_bone_global_pose(_left_hand_index).origin
	var reach := _skeleton.get_bone_global_pose(_right_hand_index).origin - shoulder - plane.z * 0.095
	var upper := shoulder.distance_to(joint)
	var lower := joint.distance_to(wrist)
	var length := clampf(reach.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var axis := reach.normalized()
	var along := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var bend := (-plane.z - plane.y * 0.42).slide(axis).normalized()
	var first := axis * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
	_aim_segment(_left_upper_arm_index, elbow, first.normalized(), weight)
	_aim_segment(elbow, _left_hand_index, (axis * length - first).normalized(), weight)


func _aim_segment(index: int, child_index: int, direction: Vector3, weight: float) -> void:
	var pose := _skeleton.get_bone_global_pose(index)
	var axis := (_skeleton.get_bone_global_pose(child_index).origin - pose.origin).normalized()
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(axis, direction), weight)) * pose.basis
	_skeleton.set_bone_global_pose_override(index, pose, 1.0, true)


func set_rising_slash_angle(angle: float) -> void:
	_rising_slash_angle = angle
	if is_nan(angle):
		_rise_phase = -1.0


func _turn_joint(bone: StringName, axis: Vector3, angle: float) -> void:
	var index := _skeleton.find_bone(bone)
	if index < 0:
		return
	var pose := _skeleton.get_bone_global_pose(index)
	pose.basis = Basis(axis, angle) * pose.basis
	_skeleton.set_bone_global_pose_override(index, pose, 1.0, true)


# Lower the hips without sliding either foot. Solve each knee in its
# existing bend plane using the two original segment lengths.
func _compress_rise_guard(drop: float) -> void:
	for side in [".L", ".R"]:
		var thigh := _skeleton.find_bone("thigh" + side)
		var shin := _skeleton.find_bone("shin" + side)
		var foot := _skeleton.find_bone("foot" + side)
		if mini(thigh, mini(shin, foot)) < 0:
			continue
		var top := _skeleton.get_bone_global_pose(thigh)
		var lower := _skeleton.get_bone_global_pose(shin)
		var ankle := _skeleton.get_bone_global_pose(foot)
		var upper_leg := lower.origin - top.origin
		var lower_leg := ankle.origin - lower.origin
		var axis := (ankle.origin - top.origin).normalized()
		var bend := upper_leg.slide(axis).normalized()
		top.origin.y -= drop
		var reach := ankle.origin - top.origin
		if reach.is_zero_approx() or bend.is_zero_approx():
			continue
		var along := (upper_leg.length_squared() - lower_leg.length_squared() + reach.length_squared()) / (2.0 * reach.length())
		var height := sqrt(maxf(0.0, upper_leg.length_squared() - along * along))
		axis = reach.normalized()
		lower.origin = top.origin + along * axis + height * bend.slide(axis).normalized()
		top.basis = Basis(Quaternion(upper_leg.normalized(), (lower.origin - top.origin).normalized())) * top.basis
		lower.basis = Basis(Quaternion(lower_leg.normalized(), (ankle.origin - lower.origin).normalized())) * lower.basis
		_skeleton.set_bone_global_pose_override(thigh, top, 1.0, true)
		_skeleton.set_bone_global_pose_override(shin, lower, 1.0, true)
		_skeleton.set_bone_global_pose_override(foot, ankle, 1.0, true)
	var hips := _skeleton.get_bone_global_pose(_pelvis_index)
	hips.origin.y -= drop
	_skeleton.set_bone_global_pose_override(_pelvis_index, hips, 1.0, true)


# The shoulder leads the elbow and the point trails the fist. Rotate in
# skeleton space so the mirrored viewport and fitted gear follow the same arc.
func _apply_aerial_pose(plane: Basis) -> void:
	var hand_angle: float
	var blade_angle: float
	var yaw := 0.0
	var arm_yaw := -0.23
	if _rise_phase >= 0.0:
		if _rise_grounded and _rise_load < 1.0:
			_compress_rise_guard(0.125 * _rise_load)
			_turn_joint(&"spine", plane.z, -0.13 * _rise_load)
			_turn_joint(&"head", plane.z, 0.32 * _rise_load)
			# Start clearing the back hip before the legs extend. Otherwise
			# the fist traverses the full width of the doll on takeoff.
			var draw := smoothstep(0.42, 1.0, _rise_load)
			_turn_joint(&"chest", plane.y, 0.38 * draw)
			if draw > 0.0:
				_pose_sword_arm(plane, lerpf(1.65, 1.0, draw), -0.65,
						lerpf(3.0, 1.70, draw), 0.38)
			return
		var wind := 1.0 - smoothstep(0.0, 0.16, _rise_phase)
		var lift := smoothstep(0.0, 0.435, _rise_phase)
		var settle := smoothstep(0.52, 0.96, _rise_phase)
		# Lead with the gaze, open the chest, then level out for the aerial.
		var look := smoothstep(0.0, 0.30, _rise_phase) * (1.0 - settle)
		_turn_joint(&"spine", plane.z, 0.34 * look)
		_turn_joint(&"chest", plane.z, 0.20 * look)
		_turn_joint(&"head", plane.z, 0.40 * look + 0.10 * lift)
		_turn_joint(&"clavicle.R", plane.z, 0.24 * look)
		_turn_joint(&"upper_arm.L", plane.z, -0.95 * look - 0.28 * lift)
		hand_angle = lerpf(0.86, -1.33, lift) + 1.20 * settle
		blade_angle = _rising_slash_angle
		if _rise_grounded:
			_turn_joint(&"chest", plane.y, 0.8 * wind)
			yaw = 1.37 * wind
			arm_yaw -= 0.68 * wind
		else:
			_turn_joint(&"thigh.R", plane.z, 0.50 * wind)
			_turn_joint(&"upper_arm.L", plane.z, -0.65 * wind)
			yaw = 1.05 * wind * _rise_load
			arm_yaw -= 0.6 * wind
			hand_angle -= (1.0 - _rise_load) * 0.96
	else:
		_pose_twin_cut(plane)
		return

	_pose_sword_arm(plane, hand_angle, arm_yaw, yaw, blade_angle)


func _pose_sword_arm(plane: Basis, hand_angle: float, arm_yaw: float, yaw: float, blade_angle: float) -> void:
	var shoulder := _skeleton.get_bone_global_pose(_right_upper_arm_index).origin
	var elbow_index := _skeleton.find_bone("forearm.R")
	var elbow := _skeleton.get_bone_global_pose(elbow_index).origin
	var wrist := _skeleton.get_bone_global_pose(_right_hand_index).origin
	var bend := 0.23 + 0.22 * absf(sin(yaw))
	var reach := plane.x.rotated(plane.y, arm_yaw)
	var upper := reach * cos(hand_angle + bend) - plane.y * sin(hand_angle + bend)
	var fore := reach * cos(hand_angle - bend) - plane.y * sin(hand_angle - bend)
	var swing := Basis(Quaternion((elbow - shoulder).normalized(), upper.normalized()))
	var arm := _skeleton.get_bone_global_pose(_right_upper_arm_index)
	arm.basis = swing * arm.basis
	_skeleton.set_bone_global_pose_override(_right_upper_arm_index, arm, 1.0, true)
	var lower := _skeleton.get_bone_global_pose(elbow_index)
	lower.basis = Basis(Quaternion((swing * (wrist - elbow)).normalized(), fore.normalized())) * lower.basis
	_skeleton.set_bone_global_pose_override(elbow_index, lower, 1.0, true)
	var blade := _get_blade_model_points()
	if blade.size() == 2:
		var hand := _skeleton.get_bone_global_pose(_right_hand_index)
		var axis := (_skeleton.global_basis.inverse() * (blade[1] - blade[0])).normalized()
		var aim := plane.x.rotated(plane.y, -yaw) * cos(blade_angle) - plane.y * sin(blade_angle)
		hand.basis = Basis(Quaternion(axis, aim.normalized())) * hand.basis
		_skeleton.set_bone_global_pose_override(_right_hand_index, hand, 1.0, true)


func _apply_rising_slash_sword() -> void:
	if (is_nan(_rising_slash_angle) and _twin_phase < 0.0) or _right_upper_arm_index < 0 or _right_hand_index < 0:
		return
	var camera_plane := (_skeleton.global_basis.inverse() * _camera.global_basis).orthonormalized()
	if _rise_phase >= 0.0 or _twin_phase >= 0.0:
		_apply_aerial_pose(camera_plane)
		return
	var shoulder := _skeleton.get_bone_global_pose(_right_upper_arm_index)
	var offset := _skeleton.get_bone_global_pose(_right_hand_index).origin - shoulder.origin
	# Chamber with the hand by the knee, then let the wrist carry the blade
	# farther overhead than the arm itself at the top of the sweep.
	var hand_angle := clampf(_rising_slash_angle * 0.64 + 0.07, -1.0, 1.08)
	var reach := camera_plane.x * cos(hand_angle) - camera_plane.y * sin(hand_angle)
	var depth := camera_plane.z * offset.dot(camera_plane.z)
	var hand_target := reach * (offset - depth).length() + depth
	if offset.length_squared() < 0.001 or hand_target.length_squared() < 0.001:
		return
	shoulder.basis = Basis(Quaternion(offset.normalized(), hand_target.normalized())) * shoulder.basis
	_skeleton.set_bone_global_pose_override(_right_upper_arm_index, shoulder, 1.0, true)
	var blade := _get_blade_model_points()
	if blade.size() != 2:
		return
	var hand := _skeleton.get_bone_global_pose(_right_hand_index)
	var blade_axis := (_skeleton.global_basis.inverse() * (blade[1] - blade[0])).normalized()
	var blade_target := camera_plane.x * cos(_rising_slash_angle) - camera_plane.y * sin(_rising_slash_angle)
	hand.basis = Basis(Quaternion(blade_axis, blade_target.normalized())) * hand.basis
	_skeleton.set_bone_global_pose_override(_right_hand_index, hand, 1.0, true)


func _apply_water_attack_blend(delta: float) -> void:
	var clip := _clips.get(&"water_attack_move", &"") as StringName
	if clip == &"" or not _lower_sampler_player:
		return
	_lower_sampler_action = &"water_attack_move"
	_lower_sampler_player.play(clip, 0.0)
	_lower_sampler_player.seek(get_current_action_position(), true)
	_lower_sampler_player.pause()
	var target := clampf(_player.velocity.length() / 120.0, 0.0, 1.0)
	_water_attack_blend = move_toward(_water_attack_blend, target, delta * 8.0)
	var globals: Array[Transform3D] = []
	for index in _skeleton.get_bone_count():
		var source := _lower_sampler_skeleton.find_bone(_skeleton.get_bone_name(index))
		var pose := _skeleton.get_bone_pose(index)
		if source >= 0:
			pose = pose.interpolate_with(_lower_sampler_skeleton.get_bone_pose(source), _water_attack_blend)
		var parent := _skeleton.get_bone_parent(index)
		var global_pose := globals[parent] * pose if parent >= 0 else pose
		globals.append(global_pose)
		_skeleton.set_bone_global_pose_override(index, global_pose, 1.0, true)


func play_spin_special(duration: float) -> void:
	_cancel_upper_body_overlay()
	_air_slash_active = false
	_skeleton.clear_bones_global_pose_override()
	_logical_animation = &"Spin_Special"
	var action: StringName = &"water_spin_special" if _player.is_in_prototype_water() else &"attack_2"
	_play_action(action, &"", 0.0, true, get_action_duration(action) / maxf(duration * base_playback_speed, 0.01))

func _is_water_special_active() -> bool:
	return _player.is_attacking and _player.current_attack_is_special and _player.is_in_prototype_water()

func _sync_special_medium() -> void:
	# Choreographed sword sweeps own their pose even when flagged as specials.
	if not is_nan(_rising_slash_angle):
		return
	if not _player.is_attacking or not _player.current_attack_is_special:
		return
	# Crossing a water surface changes only presentation, not timing, AP, or hits.
	var spin: bool = _player.current_attack_is_spin
	var ground: StringName = &"attack_2" if spin else &"power_up_1"
	var water: StringName = &"water_spin_special" if spin else &"water_neutral_special"
	var action := water if _player.is_in_prototype_water() else ground
	if _current_action == action:
		return
	var position := get_current_action_position()
	var duration: float = _player.spin_special_duration if spin else neutral_special_duration
	_play_action(action, &"", position, true, get_action_duration(action) / maxf(duration * base_playback_speed, 0.01))


func get_water_eye_global_position() -> Vector2:
	if not _skeleton or not _camera or not _display or not enabled:
		return Vector2.INF
	var index := _skeleton.find_bone("head")
	if index < 0:
		return Vector2.INF
	var head := _skeleton.get_bone_global_pose(index) * Vector3(0, 0.08, 0)
	var pixel := _camera.unproject_position(_skeleton.to_global(head)) - Vector2(_viewport.size)*0.5 + _display.offset
	if _display.flip_h: pixel.x = -pixel.x
	if _display.flip_v: pixel.y = -pixel.y
	return _display.to_global(pixel)


func get_grapple_origin_player_offset() -> Vector2:
	if not _skeleton or _left_hand_index < 0 or not _camera or not _display:
		return Vector2.ZERO
	var hand_pose := _skeleton.get_bone_global_pose(_left_hand_index)
	var hand_world := _skeleton.to_global(hand_pose.origin)
	if equipment_visuals:
		var equipment_origin := equipment_visuals.get_grapple_origin()
		if equipment_origin.is_finite():
			hand_world = equipment_origin
	return _project_attachment_to_player(hand_world)


func get_shield_plant_offset() -> Vector2:
	if not _skeleton or _left_hand_index < 0 or not _camera or not _display:
		return Vector2.INF
	var hand := _skeleton.get_bone_global_pose(_left_hand_index).origin
	return _project_attachment_to_player(_skeleton.to_global(hand))


func _project_attachment_to_player(world_point: Vector3) -> Vector2:
	var viewport_point := _camera.unproject_position(world_point)
	var sprite_point := (
		viewport_point
		- Vector2(_viewport.size) * 0.5
		+ _display.offset
	)
	if _display.flip_h:
		sprite_point.x = -sprite_point.x
	if _display.flip_v:
		sprite_point.y = -sprite_point.y
	return _display.transform * sprite_point


func get_ledge_grip_player_offset(facing: int) -> Vector2:
	if not _skeleton or not _camera or not _display:
		return Vector2.ZERO
	var grip := Vector2.ZERO
	var found := false
	for bone: String in ["hand.L", "hand.R"]:
		var index := _skeleton.find_bone(bone)
		if index < 0:
			continue
		var hand_world := _skeleton.to_global(_skeleton.get_bone_global_pose(index).origin)
		var point := _camera.unproject_position(hand_world) - Vector2(_viewport.size)*0.5 + _display.offset
		point.x *= float(facing)
		var projected := _display.transform * point
		# During entry one arm can still trail behind the body. Anchor the
		# forward hand; hanging idle then brings both hands onto the same lip.
		if not found or projected.x * facing > grip.x * facing:
			grip = projected
			found = true
	return grip


func get_ground_combo_segment_duration(strike_index: int, crouched: bool) -> float:
	if crouched:
		return get_action_duration(&"slash_5")
	var boundaries := [0.0, 1.15, 2.33, get_action_duration(&"slash_2")]
	var index := clampi(strike_index, 0, 2)
	return maxf(0.0, boundaries[index + 1] - boundaries[index])


func get_action_duration(action_name: StringName) -> float:
	var clip := _clips.get(action_name, &"") as StringName
	if clip == &"":
		return 0.0
	return _animation_player.get_animation(clip).length


func get_current_action_position() -> float:
	return _animation_player.current_animation_position if _animation_player else 0.0


func sample_attack_pose(position_seconds: float) -> void:
	_animation_player.pause()
	_animation_player.seek(position_seconds, true)


func replay_attack_as_echo(poses: Vector3, windup: float, recovery: float, hit_delay: float) -> void:
	if not is_instance_valid(_display) or not _animation_player or _animation_player.current_animation == &"":
		return

	# Use the equipped model and rig in an isolated viewport. Only the replay
	# pose is animated, so movement and equipment on the live player stay independent.
	var animation_path := _viewport.get_path_to(_animation_player)
	var viewport := _viewport.duplicate(0) as SubViewport
	var replay := viewport.get_node(animation_path) as AnimationPlayer
	viewport.size = _viewport.size / 2
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	replay.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var echo := Sprite2D.new()
	echo.name = "EchoStrikeReplay"
	echo.top_level = true
	echo.z_as_relative = false
	echo.z_index = _player.z_index - 1
	echo.transform = _display.global_transform.scaled_local(Vector2(2.0, 2.0))
	echo.offset = _display.offset * 0.5
	echo.flip_h = _display.flip_h
	echo.texture_filter = _display.texture_filter
	echo.modulate = Color(0.90, 0.94, 1.0, 0.5)
	echo.hide()
	echo.add_child(viewport)
	_player.add_child(echo, true)
	echo.reset_physics_interpolation()
	echo.texture = viewport.get_texture()
	replay.play(_animation_player.current_animation, 0.0)
	replay.seek(poses.x, true)

	var playback := echo.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	playback.tween_interval(hit_delay - windup)
	playback.tween_callback(echo.show)
	playback.tween_method(func(time: float) -> void: replay.seek(time, true), poses.x, poses.y, windup)
	playback.tween_method(func(time: float) -> void: replay.seek(time, true), poses.y, poses.z, recovery)
	playback.tween_property(echo, "modulate:a", 0.0, 0.09)
	playback.tween_callback(echo.queue_free)


func get_current_action_frame_30fps() -> int:
	return floori(get_current_action_position() * 30.0)


func get_current_action_remaining_duration() -> float:
	if not _animation_player or _animation_player.current_animation == &"":
		return 0.0
	var animation := _animation_player.get_animation(_animation_player.current_animation)
	return maxf(0.0, animation.length - _animation_player.current_animation_position)


func is_playing_transition() -> bool:
	# An idle variation queues the base idle for when the player stays still.
	return (
		_queued_action != &""
		and _current_action not in IDLE_VARIATIONS
		and _animation_player
		and _animation_player.is_playing()
	)


func _select_action(logical_name: StringName) -> Dictionary:
	match logical_name:
		&"Idle":
			return {"action": &"idle_4"}
		&"Run":
			return {"action": &"run_1"}
		&"Jump_Ascent", &"Jump_Apex", &"Jump_Descent", &"Jump_Land":
			return {"action": &"jump_1"}
		&"Double_Jump":
			return {"action": &"jump_1", "speed": 1.2}
		&"Crouch_Enter":
			return {"action": &"crouch_1", "fallback": &"crouch_idle_1"}
		&"Crouch_Idle":
			return {"action": &"crouch_idle_1"}
		&"Crouch_Exit":
			return {"action": &"crouching_1", "fallback": &"idle_4"}
		&"Block_Enter":
			return {"action": &"block_1", "fallback": &"block_idle_1"}
		&"Block_Idle":
			return {"action": &"block_idle_1"}
		&"Block_Backpedal":
			return {"action": &"run_2"}
		&"Block_Forward":
			return {"action": &"run_2", "speed": -1.0}
		&"Crouch_Block_Enter":
			return {"action": &"crouch_block_1", "fallback": &"crouch_block_idle_1"}
		&"Crouch_Block_Idle":
			return {"action": &"crouch_block_idle_1"}
		&"Crouch_Block_Exit":
			return {"action": &"crouching_2", "fallback": &"crouch_idle_1"}
		&"Ground_Attack_Combo_1":
			return {"action": &"slash_5" if bool(_player.get("is_crouching")) else &"slash_1"}
		&"Ground_Attack_Combo_2":
			# Skip the duplicated first swing in the authored three-hit clip.
			return {"action": &"slash_2", "start": 1.15}
		&"Crouch_Attack":
			return {"action": &"slash_5"}
		&"Neutral_Special_Attack":
			return {"action": &"power_up_1"}
		&"Air_Double_Attack":
			return {"action": &"slash_2"}
		&"Pogo_Attack":
			return {"action": &"slash_2"}
		&"Hurt":
			return {"action": &"impact_2"}
		&"Dash":
			return {"action": &"roll_1"}
		&"Swim":
			return {"action": &"swimming_1"}
		&"Swim_Idle":
			return {"action": &"water_idle_1"}
		&"Grapple_Swing":
			return {"action": &"grapple_swinging_1"}
		&"Wall_Cling":
			return {"action": &"jump_into_wall_hang_1", "fallback": &"hanging_idle_1"}
		&"Water_Ledge_Grab":
			return {"action": &"grab_ledge_from_water_1", "fallback": &"hanging_idle_1"}
		&"Ledge_Climb":
			return {"action": &"get_up_from_hang_1"}
		_:
			return {"action": &"idle_4"}


func _play_action(
	action_name: StringName,
	fallback: StringName = &"",
	start := 0.0,
	force_restart := false,
	playback_speed := 1.0,
	blend_time := -1.0
) -> void:
	var clip := _clips.get(action_name, &"") as StringName
	if clip == &"" or not force_restart and _current_action == action_name and _animation_player.is_playing() and signf(_animation_player.speed_scale) == signf(playback_speed):
		return
	_skeleton.clear_bones_global_pose_override()
	_current_action = action_name
	_queued_action = fallback
	var animation := _animation_player.get_animation(clip)
	animation.loop_mode = (
		Animation.LOOP_LINEAR if LOOPING_ACTIONS.has(action_name) else Animation.LOOP_NONE
	)
	_animation_player.play(clip, blend_time if blend_time >= 0.0 else (0.0 if force_restart else 0.10))
	_animation_player.speed_scale = playback_speed * base_playback_speed
	if playback_speed < 0.0:
		_animation_player.seek(maxf(0.0, animation.length - 0.001), true)
	if start > 0.0 or force_restart:
		_animation_player.seek(minf(start, animation.length), true)
	# A zero-blend pose jump has no physical travel to follow. Start cloth at
	# that new pose instead of carrying a tail from the previous animation.
	if (force_restart or is_zero_approx(blend_time)) and equipment_visuals and equipment_visuals.cloth_motion:
		equipment_visuals.cloth_motion.reset()


func _on_animation_finished(animation_name: StringName) -> void:
	if _action_sequence_name != &"":
		if not _action_sequence.is_empty():
			var next_sequence_action: StringName = _action_sequence.pop_front()
			_current_action = &""
			_play_action(next_sequence_action, &"", 0.0, true)
			return
		_action_sequence_name = &""
	if _upper_body_overlay_active and animation_name == _clips.get(&"casting_2", &""):
		_finish_upper_body_overlay()
		return
	if _queued_action == &"":
		return
	var next := _queued_action
	_queued_action = &""
	_current_action = &""
	_play_action(next)


func _update_idle_variation(delta: float) -> void:
	if _logical_animation != &"Idle" or _current_action != &"idle_4":
		return
	_idle_elapsed += delta
	if _idle_elapsed < idle_variation_delay:
		return
	_idle_elapsed = 0.0
	var variants: Array[StringName] = IDLE_VARIATIONS.duplicate()
	if upright_idle_strength > 0.0:
		variants.erase(&"idle_1")
	var variant := variants[_idle_variant_index % variants.size()]
	_idle_variant_index += 1
	_play_action(variant, &"idle_4")


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "LiveCharacterViewport"
	_viewport.size = viewport_size
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_4X
	# MSAA handles geometry edges without FXAA softening fine texture details.
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(_viewport)

	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.76, 0.90)
	environment.ambient_light_energy = 0.65 * character_light_scale
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment_node.environment = environment
	_viewport.add_child(environment_node)

	_model_root = model_scene.instantiate() as Node3D
	_model_root.name = "ThreadborneLive3D"
	_viewport.add_child(_model_root)
	_animation_player = _find_first_type(_model_root, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_first_type(_model_root, "Skeleton3D") as Skeleton3D
	var hands := _model_root.find_child("Doll_Covered_Hands", true, false) as MeshInstance3D
	if _skeleton and hands and hands.mesh and hands.mesh.resource_name.ends_with(MASTER_HANDS_MESH):
		_master_hand_mesh = hands
	if model_scene.resource_path == MODULAR_DOLL_PATH:
		equipment_visuals = EQUIPMENT_VISUALS.new()
		equipment_visuals.name = "EquipmentVisuals"
		_model_root.add_child(equipment_visuals)
		if not equipment_visuals.initialize(_skeleton):
			push_error("Modular equipment could not bind to the player skeleton")
		equipment_visuals.item_changed.connect(_on_visual_equipment_changed)
	_apply_toon_materials(_model_root)
	_sword_mesh = _model_root.find_child("Threadborne_Sword", true, false) as MeshInstance3D
	if _skeleton:
		_pelvis_index = _skeleton.find_bone("pelvis")
		_left_upper_arm_index = _skeleton.find_bone("upper_arm.L")
		_left_hand_index = _skeleton.find_bone("hand.L")
		_right_upper_arm_index = _skeleton.find_bone("upper_arm.R")
		_right_hand_index = _skeleton.find_bone("hand.R")
		if _pelvis_index >= 0:
			_pelvis_rest_y = _skeleton.get_bone_global_rest(_pelvis_index).origin.y
		# Heel and toe contact points are on the model's authored ground plane.
		# Store them in bone space so crouching and toe flex keep their contact.
		for bone_name: String in ["foot.L", "toe.L", "foot.R", "toe.R"]:
			var bone := _skeleton.find_bone(bone_name)
			if bone >= 0:
				var rest := _skeleton.get_bone_global_rest(bone)
				var sole := rest.origin
				sole.y = 0.0
				_sole_probes.append({"bone":bone,"point":rest.affine_inverse() * sole})
	_install_authored_attacks(_animation_player, _skeleton)
	_install_water_combo(_animation_player, _skeleton)
	_index_clips()
	_clips.merge(_install_upright_idles(_animation_player, _skeleton), true)
	if _install_approved_idle(_animation_player):
		_clips[&"idle_4"] = APPROVED_IDLE_CLIP
		_clips[&"idle_2"] = &"approved/idle_2"
	_clips.merge(_install_upright_runs(_animation_player, _skeleton), true)
	if not Engine.is_editor_hint():
		_build_lower_body_sampler()
	if _animation_player:
		_animation_player.animation_finished.connect(_on_animation_finished)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = camera_size
	_camera.position = Vector3(-7.0, 1.15, 0)
	_viewport.add_child(_camera)
	_camera.look_at(Vector3(0, 1.15, 0), Vector3.UP)
	_camera.current = true
	# Add vertical render room without changing the character's pixel scale.
	var probe := Vector3(0, 1.15, 0)
	var pixels_before := _camera.unproject_position(probe).distance_to(_camera.unproject_position(probe + Vector3.UP))
	_viewport.size.y = ceili(viewport_size.y * 1.5)
	var pixels_after := _camera.unproject_position(probe).distance_to(_camera.unproject_position(probe + Vector3.UP))
	_camera.size *= pixels_after / maxf(pixels_before, 0.001)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.94, 0.84)
	key_light.light_energy = 1.45 * character_light_scale
	key_light.shadow_enabled = true
	_viewport.add_child(key_light)
	key_light.look_at_from_position(Vector3(-4.0, 3.2, -2.8), Vector3(0, 1.0, 0), Vector3.UP)
	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color(0.31, 0.47, 0.76)
	rim_light.light_energy = 0.65 * character_light_scale
	_viewport.add_child(rim_light)
	rim_light.look_at_from_position(Vector3(3.0, 2.4, 2.2), Vector3(0, 1.0, 0), Vector3.UP)
	var fill_light := DirectionalLight3D.new()
	fill_light.name = "SoftSkyFill"
	fill_light.light_color = Color(0.72, 0.84, 1.0)
	fill_light.light_energy = 0.65 * character_light_scale
	_viewport.add_child(fill_light)
	fill_light.look_at_from_position(Vector3(-5.0, 1.7, 3.0), Vector3(0, 1.0, 0), Vector3.UP)

	_display = Sprite2D.new()
	_display.name = "Live3DComposite"
	# World lights include lighting layer 2; the player's layer-1 soul glow
	# should illuminate nearby scenery without washing out its own model.
	_display.light_mask = 2 if receive_level_lighting else 0
	_display.texture = _viewport.get_texture()
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_display.scale = display_scale
	# Register the actual model ground plane after viewport expansion. The old
	# fixed -255 crop left even planted idle boots several world pixels high.
	_land_display_offset = Vector2(0, _viewport.size.y * 0.5 - _camera.unproject_position(Vector3.ZERO).y)
	_display.offset = _land_display_offset
	var collider := _player.get_node("CollisionShape2D") as CollisionShape2D
	_display.position = Vector2(0, collider.position.y + collider.shape.get_rect().end.y)
	_display_rest_position = _display.position
	var outline_material := ShaderMaterial.new()
	outline_material.shader = OUTLINE_SHADER
	# Color grading only; each object has its own depth-tested outline mesh.
	if _model_root.find_child("Threadborne_Doll", true, false):
		# Leave headroom for the level's additive 2D lights on pale lacquer.
		outline_material.set_shader_parameter("exposure", 0.62 if receive_level_lighting else 1.0)
	_display.material = outline_material
	_player.add_child.call_deferred(_display)


func _index_clips() -> void:
	if not _animation_player:
		return
	for animation_name in _animation_player.get_animation_list():
		var lower := String(animation_name).to_lower()
		for desired in [
			"idle_1", "idle_2", "idle_3", "idle_4", "run_1", "run_2",
			"walk_1", "walk_2", "jump_1", "jump_2", "crouch_1",
			"crouch_idle_1", "crouching_1", "crouching_2", "crouching_3",
			"block_1", "block_idle_1", "crouch_block_1", "crouch_block_2",
			"crouch_block_idle_1", "impact_1", "impact_2", "impact_3",
			"death_1", "death_2", "attack_1", "attack_2", "attack_3", "air_light_1", "slash_1", "slash_2", "slash_5",
			"casting_1", "casting_2", "power_up_1", "turn_1", "turn_2",
			"stand_to_sit_1", "sit_to_stand_1", "jumping_into_water_1",
			"grapple_swinging_1", "water_idle_1", "swimming_1",
			"grab_ledge_from_water_1", "get_up_from_hang_1", "hanging_idle_1",
			"jump_into_wall_hang_1", "roll_1",
			"air_attack_forward", "air_attack_up", "air_attack_down",
			"water_attack_idle", "water_attack_move", "water_combo_1", "water_combo_2", "water_combo_3", "water_neutral_special", "water_spin_special"
		]:
			if lower.ends_with(desired) and not _clips.has(StringName(desired)):
				_clips[StringName(desired)] = animation_name


func _hide_legacy_visuals() -> void:
	if Engine.is_editor_hint():
		# Hide only their canvas RIDs: do not serialize editor-only visibility
		# changes into the player or the user's level instances.
		for path in ["Player Animation", "GlowSprite", "EquipmentMount/BackSheathedWeaverShuttle"]:
			var legacy := _player.get_node_or_null(path) as CanvasItem
			if legacy:
				RenderingServer.canvas_item_set_visible(legacy.get_canvas_item(), false)
		return
	for path in ["Player Animation", "GlowSprite"]:
		var item := _player.get_node_or_null(path) as CanvasItem
		if item:
			item.hide()
	var equipment_mount := _player.get_node_or_null("EquipmentMount") as CanvasItem
	if equipment_mount:
		# Gameplay hitboxes and the active grapple live below this mount, so the
		# parent must stay visible even though its retired weapon art is hidden.
		equipment_mount.show()
	var sheathed_weapon := _player.get_node_or_null(
		"EquipmentMount/BackSheathedWeaverShuttle"
	) as CanvasItem
	if sheathed_weapon:
		sheathed_weapon.hide()
	var gloves = _player.get("current_gloves")
	if gloves is CanvasItem:
		# Keep the established top-level rope simulation and needle visible. Only
		# the old stowed wrist sprite is replaced by the live 3D grapple coil.
		gloves.show()
		var equipment := gloves.get_node_or_null("Equipment") as CanvasItem
		if equipment:
			equipment.show()
		var wrist_art := gloves.get_node_or_null("Equipment/RightHandAnchor") as CanvasItem
		if wrist_art:
			wrist_art.hide()
		var active_grapple := gloves.get_node_or_null("Equipment/ActiveGrappleRoot") as CanvasItem
		if active_grapple:
			# The live 3D composite is added after equipment at runtime. An absolute
			# foreground Z keeps the launched rope and needle readable above it.
			active_grapple.z_as_relative = false
			active_grapple.z_index = 20
	var pattern = _player.get("_pattern_visual")
	if pattern is CanvasItem:
		pattern.hide()


func _on_visual_equipment_changed(slot: StringName, _item: EquipmentVisualDefinition) -> void:
	if slot == &"weapon":
		_sword_mesh = _model_root.find_child("Threadborne_Sword", true, false) as MeshInstance3D
	if equipment_visuals._roots.has(slot):
		_apply_toon_materials(equipment_visuals._roots[slot])
	if _thread_sweep:
		_thread_sweep.clear_trail()
	if _sword_sweep:
		_sword_sweep.clear()


func set_cel_look(enabled: bool) -> void:
	if cel_look_enabled == enabled:
		return
	cel_look_enabled = enabled
	_refresh_look()


func toggle_cel_look() -> bool:
	set_cel_look(not cel_look_enabled)
	return cel_look_enabled


func _refresh_look() -> void:
	if not _viewport:
		return
	for node in _viewport.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance.mesh or mesh_instance.get_meta("outline_only", false):
			continue
		_apply_mesh_look(mesh_instance)


func _apply_toon_materials(root: Node, outline_pixels := -1.0) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance.mesh or mesh_instance.get_meta("outline_only", false):
			continue
		if not mesh_instance.has_meta("toon_materials"):
			var toon_materials: Array = []
			var cel_materials: Array = []
			for surface in mesh_instance.mesh.get_surface_count():
				var source := mesh_instance.get_active_material(surface)
				var stylized: Material = null
				if source is StandardMaterial3D:
					var toon := source.duplicate() as StandardMaterial3D
					# Imported character textures are opaque. A blended material does not
					# write the front depth needed to occlude its own outline shell.
					toon.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					toon.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
					toon.specular_mode = BaseMaterial3D.SPECULAR_TOON
					toon.roughness = maxf(toon.roughness, 0.62)
					if mesh_instance.name == &"Threadborne_Doll" or String(mesh_instance.name).begins_with("Doll_Covered_"):
						# Pale lacquer needs less exposure than the donor's dark costume.
						toon.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
						toon.albedo_color *= Color(0.65, 0.65, 0.65, 1.0)
						toon.metallic_specular = 0.2
					if mesh_instance.name == &"Threadborne_Sword":
						# The cloth toon pass flattened the sword's specular highlights.
						toon.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
						toon.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
						toon.roughness = 0.25
						toon.metallic = 0.35
						toon.metallic_specular = 0.9
						toon.albedo_color = Color(1.65, 1.72, 1.8, 1.0)
					toon.next_pass = null
					stylized = toon
				toon_materials.append(stylized)
				# The cel pass mirrors the current toon colors and textures.
				cel_materials.append(_cel_material(stylized if stylized else source, mesh_instance.name))
			mesh_instance.set_meta("toon_materials", toon_materials)
			mesh_instance.set_meta("cel_materials", cel_materials)
		var pixels := outline_pixels if outline_pixels >= 0 else object_outline_width / display_scale.x
		# Preserve explicit portrait styling. Outline the shield as one face,
		# not a stack of independently inked boards, straps and fasteners.
		var weapon_edge := outline_pixels < 0 and WEAPON_EDGE_PIXELS.has(mesh_instance.name)
		if weapon_edge:
			pixels = WEAPON_EDGE_PIXELS[mesh_instance.name] / display_scale.x
		_install_object_outline(mesh_instance, pixels, weapon_edge)
		_apply_mesh_look(mesh_instance)


func _apply_mesh_look(mesh_instance: MeshInstance3D) -> void:
	var materials: Array = mesh_instance.get_meta(
		"cel_materials" if cel_look_enabled else "toon_materials", [])
	for surface in materials.size():
		mesh_instance.set_surface_override_material(surface, materials[surface])
	var outline := mesh_instance.get_node_or_null("ObjectOutline") as MeshInstance3D
	if not outline:
		return
	var shell := outline.material_override as ShaderMaterial
	if not shell:
		return
	if outline.get_meta("weapon_edge", false):
		# This shell has its own width and color in both lighting modes.
		return
	if cel_look_enabled:
		var pixels := CEL_OUTLINE_PIXELS / maxf(display_scale.x, 0.001)
		var part := String(mesh_instance.name).to_lower()
		for key in CEL_SMALL_OUTLINE_PARTS:
			if key in part:
				pixels *= CEL_SMALL_OUTLINE_FACTOR
				break
		shell.set_shader_parameter("outline_source_pixels", pixels)
		shell.set_shader_parameter("outline_color", CEL_OUTLINE_COLOR)
	else:
		shell.set_shader_parameter("outline_source_pixels", float(outline.get_meta("look_outline_pixels", 0.0)))
		shell.set_shader_parameter("outline_color", outline.get_meta("look_outline_color", OUTLINE_DEFAULT_COLOR))


func _cel_material(source: Material, mesh_name: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CEL_SHADER
	var texture: Texture2D = null
	var color := Color.WHITE
	if source is BaseMaterial3D:
		texture = (source as BaseMaterial3D).albedo_texture
		color = (source as BaseMaterial3D).albedo_color
	material.set_shader_parameter("use_tex", texture != null)
	if texture:
		material.set_shader_parameter("albedo_tex", texture)
	material.set_shader_parameter("tint", color)
	# Retain the blade's bright source tint and keep it legible in shadow.
	if "sword" in mesh_name.to_lower():
		material.set_shader_parameter("shadow_gain", Vector3(0.76, 0.82, 0.94))
	return material


func _install_object_outline(source: MeshInstance3D, pixels: float, weapon_edge := false) -> void:
	if pixels <= 0.0:
		return
	var outline := source.get_node_or_null("ObjectOutline") as MeshInstance3D
	if not outline:
		outline = MeshInstance3D.new()
		outline.name = "ObjectOutline"
		outline.set_meta("outline_only", true)
		outline.mesh = _outline_mesh(source.mesh)
		outline.skin = source.skin
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.add_child(outline)
		var skeleton_node := source.get_node_or_null(source.skeleton)
		if skeleton_node and source.skin:
			outline.skeleton = outline.get_path_to(skeleton_node)
	var shell := ShaderMaterial.new()
	shell.shader = MESH_OUTLINE_SHADER
	# Fingers, straps and other small hardware need finer ink than the main silhouette.
	var part := String(source.name)
	if source == _master_hand_mesh or part.begins_with("Shared_Wooden_Hands"):
		pixels *= .22
	elif "Grapple" in part or part.begins_with("Shield_wrist_") or part.begins_with("Shield_elbow_"):
		pixels *= .35
	shell.set_shader_parameter("outline_source_pixels", pixels)
	shell.set_shader_parameter("fine_hat_detail", part.begins_with("blue_HeadChest"))
	var color := _material_outline_color(source.name) if material_colored_outline else OUTLINE_DEFAULT_COLOR
	if weapon_edge:
		color = WEAPON_INK
	outline.set_meta("weapon_edge", weapon_edge)
	shell.set_shader_parameter("outline_color", color)
	# Remember the current-look values so the cel toggle can restore them.
	outline.set_meta("look_outline_pixels", pixels)
	outline.set_meta("look_outline_color", color)
	outline.material_override = shell


func _material_outline_color(mesh_name: String) -> Color:
	# Match the cloth, wood, leather and metal inks from the Woven World trial.
	var part := mesh_name.to_lower()
	if "sword" in part or "grapple" in part or "metal" in part:
		return Color("394650")
	if "doll" in part or "hand" in part or "wood" in part:
		return Color("4b3928")
	if "boot" in part or "glove" in part or "shield" in part or "leather" in part:
		return Color("483727")
	return Color("303c49")


static func _outline_mesh(source: Mesh) -> ArrayMesh:
	# Retain the immutable source with its outline. ResourceLoader can then reuse
	# it on a later swap instead of leaving a new cached hull for every reload.
	if _outline_mesh_cache.has(source):
		return _outline_mesh_cache[source]
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var sums := {}
		var keys: Array[String] = []
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		for i in vertices.size():
			var p := vertices[i].snapped(Vector3.ONE * .00001)
			var key := str(p)
			# Adjacent articulated pieces can share positions but have different skins.
			if not bones.is_empty():
				key += ":" + str(bones.slice(i*4, i*4+4))
			keys.append(key)
			sums[key] = sums.get(key, Vector3.ZERO) + normals[i]
		for i in normals.size():
			var sum: Vector3 = sums[keys[i]]
			if sum.length_squared() > .00001:
				normals[i] = sum.normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_outline_mesh_cache[source] = result
	return result


func _apply_grapple_aim_override() -> void:
	if not _skeleton or _left_upper_arm_index < 0:
		return
	if _current_action != &"casting_2":
		return
	var gloves = _player.get("current_gloves")
	if not gloves or not gloves.has_method("get_active_grapple_direction"):
		return
	var direction: Vector2 = gloves.call("get_active_grapple_direction")
	if direction.length_squared() <= 0.001:
		return
	var facing := float(_player.get("last_direction"))
	var local_direction := Vector2(direction.x * facing, direction.y).normalized()
	var aim_angle := clampf(local_direction.angle(), deg_to_rad(-75.0), deg_to_rad(75.0))
	var pose := _skeleton.get_bone_global_pose_no_override(_left_upper_arm_index)
	# The orthographic camera looks down model X, so rotating about X aims the
	# shield/grapple arm within the 2D gameplay plane while preserving the cast.
	pose.basis = Basis(Vector3.RIGHT, aim_angle) * pose.basis
	_skeleton.set_bone_global_pose_override(_left_upper_arm_index, pose, 0.82, true)


func _connect_attack_contact() -> void:
	_player.attack_hitbox.hit_landed.connect(_on_sword_contact)


func _on_sword_contact(hurtbox: HurtboxComponent, _damage: DamageData) -> void:
	if not sword_smear_enabled or not filled_sweep_enabled or not is_instance_valid(hurtbox):
		return
	# Hit confirmation comes from the existing hitbox. Place the burst on the
	# target's nearest collision bounds, rather than on a staged swing frame.
	var added_reach: float = _player.get_sword_sweep_state().get("added_reach", 0.0)
	var blade := _get_blade_world_points(added_reach)
	var point := hurtbox.global_position
	if blade.size() == 2:
		for shape: CollisionShape2D in hurtbox.find_children("*","CollisionShape2D",true,false):
			if shape.disabled or not shape.shape: continue
			var bounds := shape.global_transform * shape.shape.get_rect()
			point = blade[1].clamp(bounds.position,bounds.end)
			break
	var direction := Vector2(float(_player.last_direction), 0.0)
	_thread_sweep.impact(point, Vector2.DOWN if _sword_spike_phase >= 0.0 else direction)


func _update_sword_smears(delta: float) -> void:
	if not _sword_sweep:
		return
	var data: Dictionary = _player.get_sword_sweep_state()
	var filled := sword_smear_enabled and filled_sweep_enabled and not data.is_empty() and int(data.style) != 3
	var phase := float(data.get("phase",-1.0))
	var facing := int(_player.last_direction)
	if phase < _sweep_phase or facing != _sweep_facing or not sword_smear_enabled:
		_thread_sweep.clear_trail()
	_sweep_phase = phase
	_sweep_facing = facing
	var blade := _get_blade_world_points(float(data.get("added_reach", 0.0)))
	_thread_sweep.advance(delta,filled and phase >= 0.0 and phase <= 1.0,blade,int(data.get("style",0)),phase)
	if not sword_smear_enabled or data.is_empty():
		_sword_sweep.clear()
		return
	var channels: Array[Color] = []
	var aura = _player.get("flow_state_aura")
	if aura and aura.has_method("get_attack_identity_channels"):
		channels = aura.get_attack_identity_channels()
	var sweep_pose: Transform2D = data.pose
	var sweep_radius: float = data.radius
	if data.style == 3:
		sweep_pose.origin.y += spin_vfx_vertical_offset
		sweep_radius *= spin_vfx_scale
	_sword_sweep.set_sweep(data.phase, sweep_radius, data.arc,
		sweep_pose, channels, data.reverse,
		blade, data.style)
	if filled:
		_sword_sweep.hide()
	if data.style == 2 and _player.is_on_floor():
		var collider := _player.get_node("CollisionShape2D") as CollisionShape2D
		var feet := collider.to_global(Vector2(0, collider.shape.get_rect().end.y))
		_sword_sweep.align_ground(feet.y)


func _get_blade_world_points(added_reach := 0.0) -> PackedVector2Array:
	if not _sword_mesh or not _skeleton:
		return PackedVector2Array()
	var points := PackedVector2Array()
	for point in _get_blade_model_points():
		var pixel := _camera.unproject_position(point) - Vector2(_viewport.size) * 0.5 + _display.offset
		if _display.flip_h:
			pixel.x = -pixel.x
		points.append(_display.to_global(pixel))
	if points.size() == 2 and added_reach > 0.0:
		points[1] += points[0].direction_to(points[1]) * added_reach
	return points


func _get_blade_model_points() -> PackedVector3Array:
	if equipment_visuals:
		return equipment_visuals.get_blade_points()
	# BoneAttachment updates after animation. Reconstruct its transform from the
	# current skeleton pose so aiming and smears never consume last frame's sword.
	var node: Node = _sword_mesh
	var relative := Transform3D.IDENTITY
	while node is Node3D and not node is BoneAttachment3D:
		relative = (node as Node3D).transform * relative
		node = node.get_parent()
	if not node is BoneAttachment3D:
		return PackedVector3Array()
	var attachment := node as BoneAttachment3D
	var bone_pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(attachment.bone_idx)
	var sword_pose := bone_pose * relative
	# Mesh-local blade centerline measured from the actual sword vertices.
	# A bounding-box corner sits off the blade and made stab silhouettes drift.
	var blade_base := Vector3(0.0004, 0.20, 0.3145)
	var blade_tip := Vector3(0.0003, -0.49, 0.3144)
	return PackedVector3Array([sword_pose * blade_base, sword_pose * blade_tip])


func _build_lower_body_sampler() -> void:
	_lower_sampler_root = model_scene.instantiate() as Node3D
	_lower_sampler_root.name = "LowerBodyAnimationSampler"
	_lower_sampler_root.visible = false
	_viewport.add_child(_lower_sampler_root)
	# Imported meshes and skins share their resources with the visible model.
	# Hiding the sampler prevents any second draw while retaining valid skin
	# bindings for the animation-only skeleton.
	_lower_sampler_player = _find_first_type(_lower_sampler_root, "AnimationPlayer") as AnimationPlayer
	_lower_sampler_skeleton = _find_first_type(_lower_sampler_root, "Skeleton3D") as Skeleton3D
	_install_authored_attacks(_lower_sampler_player, _lower_sampler_skeleton)
	_install_upright_idles(_lower_sampler_player, _lower_sampler_skeleton)
	_install_approved_idle(_lower_sampler_player)
	_install_upright_runs(_lower_sampler_player, _lower_sampler_skeleton)


func _install_approved_idle(target: AnimationPlayer) -> bool:
	if not target or model_scene.resource_path != MODULAR_DOLL_PATH:
		return false
	var library := AnimationLibrary.new()
	library.add_animation(&"idle_4", APPROVED_IDLE)
	library.add_animation(&"idle_2", APPROVED_IDLE_VARIATION)
	return target.add_animation_library(&"approved", library) == OK


func _install_upright_runs(target: AnimationPlayer, skeleton: Skeleton3D) -> Dictionary:
	# Keep the original stride, foot contacts and timing. Sword-arm presentation
	# is applied in the camera plane after this clip's normal pose is sampled.
	var installed := {}
	if upright_run_strength <= 0.0 or not target or not skeleton:
		return installed
	var weights := {&"spine":0.38, &"chest":0.28, &"neck":0.30, &"head":0.18}
	var library := AnimationLibrary.new()
	for action: StringName in [&"run_1", &"run_2"]:
		var source: Animation
		for clip in target.get_animation_list():
			if String(clip).get_file() == String(action):
				source = target.get_animation(clip)
				break
		if not source:
			continue
		var animation := source.duplicate(true) as Animation
		for track in animation.get_track_count():
			var path := animation.track_get_path(track)
			if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D or path.get_subname_count() != 1:
				continue
			var bone := path.get_subname(0)
			var index := skeleton.find_bone(bone)
			if index < 0 or not weights.has(bone):
				continue
			var rest := skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
			for key in animation.track_get_key_count(track):
				var original: Quaternion = animation.track_get_key_value(track,key)
				animation.track_set_key_value(track,key,original.slerp(rest,float(weights[bone])*upright_run_strength).normalized())
		library.add_animation(action,animation)
		installed[action] = StringName("upright_run/"+String(action))
	target.add_animation_library(&"upright_run",library)
	return installed


func _install_upright_idles(target: AnimationPlayer, skeleton: Skeleton3D) -> Dictionary:
	# Per-instance animation copies retain breathing/guard motion and existing
	# crossfades. The source rig, equipment and every non-idle clip stay intact.
	var installed := {}
	if upright_idle_strength <= 0.0 or not target or not skeleton:
		return installed
	var weights := {&"thigh.L":0.45, &"thigh.R":0.45, &"shin.L":0.55, &"shin.R":0.55,
		&"foot.L":0.35, &"foot.R":0.35, &"toe.L":0.25, &"toe.R":0.25,
		&"spine":0.30, &"chest":0.22, &"neck":0.25, &"head":0.18}
	var library := AnimationLibrary.new()
	for action: StringName in [&"idle_1", &"idle_2", &"idle_3", &"idle_4"]:
		var source: Animation
		for clip in target.get_animation_list():
			if String(clip).get_file() == String(action):
				source = target.get_animation(clip)
				break
		if not source:
			continue
		var animation := source.duplicate(true) as Animation
		for track in animation.get_track_count():
			if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var path := animation.track_get_path(track)
			if path.get_subname_count() != 1:
				continue
			var bone := path.get_subname(0)
			var index := skeleton.find_bone(bone)
			if index < 0 or not weights.has(bone) and bone != &"pelvis":
				continue
			var rest_rotation := skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
			for key in animation.track_get_key_count(track):
				var original: Quaternion = animation.track_get_key_value(track,key)
				var corrected: Quaternion
				if bone == &"pelvis":
					# Keep the authored facing; reduce only the constant lean/roll.
					var euler := original.get_euler()
					var upright := Quaternion.from_euler(Vector3(euler.x*0.55,euler.y,euler.z*0.55))
					corrected = original.slerp(upright,upright_idle_strength)
				else:
					corrected = original.slerp(rest_rotation,float(weights[bone])*upright_idle_strength)
				animation.track_set_key_value(track,key,corrected.normalized())
		library.add_animation(action,animation)
		installed[action] = StringName("upright_idle/"+String(action))
	target.add_animation_library(&"upright_idle",library)
	return installed


func _start_action_sequence(sequence_name: StringName, actions: Array[StringName]) -> void:
	_cancel_upper_body_overlay()
	_action_sequence = actions.duplicate()
	_action_sequence_name = sequence_name
	if _action_sequence.is_empty():
		_action_sequence_name = &""
		return
	var first_action: StringName = _action_sequence.pop_front()
	_current_action = &""
	_queued_action = &""
	_play_action(first_action, &"", 0.0, true)


func _begin_upper_body_grapple_throw() -> void:
	_upper_body_overlay_active = true
	_logical_animation = &"Neutral_Special_Attack"
	_idle_elapsed = 0.0
	_sync_lower_body_sampler(true)
	var throw_speed := get_action_duration(&"casting_2") / maxf(grapple_throw_duration, 0.01)
	_play_action(&"casting_2", &"", 0.0, true, throw_speed / base_playback_speed)


func _finish_upper_body_overlay() -> void:
	var resume_action := _select_lower_body_action()
	var resume_position := 0.0
	if _lower_sampler_player and _lower_sampler_player.current_animation != &"":
		resume_position = _lower_sampler_player.current_animation_position
	_cancel_upper_body_overlay()
	_logical_animation = &""
	_current_action = &""
	_play_action(resume_action, &"", resume_position, true)


func _cancel_upper_body_overlay() -> void:
	if not _upper_body_overlay_active:
		return
	_upper_body_overlay_active = false
	_lower_sampler_action = &""
	if _lower_sampler_player:
		_lower_sampler_player.stop()
	if _skeleton:
		_skeleton.clear_bones_global_pose_override()


func _select_lower_body_action() -> StringName:
	if _player.has_method("is_in_prototype_water") and _player.call("is_in_prototype_water"):
		return &"swimming_1" if _player.velocity.length() > 20.0 else &"water_idle_1"
	if not _player.is_on_floor():
		var gloves = _player.get("current_gloves")
		if gloves and gloves.has_method("is_grapple_attached") and gloves.call("is_grapple_attached"):
			return &"grapple_swinging_1"
		return &"jump_1"
	if bool(_player.get("is_crouching")):
		return &"crouch_idle_1"
	if absf(_player.velocity.x) > 20.0:
		return &"run_1"
	return &"idle_4"


func _sync_lower_body_sampler(force_restart := false) -> void:
	if not _lower_sampler_player:
		return
	var action := _select_lower_body_action()
	var clip := _clips.get(action, &"") as StringName
	if clip == &"" or not force_restart and action == _lower_sampler_action:
		return
	_lower_sampler_action = action
	var animation := _lower_sampler_player.get_animation(clip)
	animation.loop_mode = Animation.LOOP_LINEAR if LOOPING_ACTIONS.has(action) else Animation.LOOP_NONE
	_lower_sampler_player.play(clip, 0.08)
	_lower_sampler_player.speed_scale = base_playback_speed


func _apply_lower_body_overrides() -> void:
	if not _skeleton or not _lower_sampler_skeleton:
		return
	for bone_name in LOWER_BODY_BONES:
		var target_index := _skeleton.find_bone(bone_name)
		var source_index := _lower_sampler_skeleton.find_bone(bone_name)
		if target_index < 0 or source_index < 0:
			continue
		var pose := _lower_sampler_skeleton.get_bone_global_pose(source_index)
		_skeleton.set_bone_global_pose_override(target_index, pose, 1.0, true)


func _find_first_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_first_type(child, type_name)
		if found:
			return found
	return null


func _install_authored_attacks(target: AnimationPlayer, skeleton: Skeleton3D) -> void:
	var donor := AUTHORED_ATTACKS.instantiate()
	var animations := _find_first_type(donor, "AnimationPlayer") as AnimationPlayer
	var donor_skeleton := _find_first_type(donor, "Skeleton3D") as Skeleton3D
	var library := AnimationLibrary.new()
	var skeleton_path := target.get_node(target.root_node).get_path_to(skeleton)
	for clip in animations.get_animation_list():
		if clip == &"RESET":
			continue
		var animation := animations.get_animation(clip).duplicate(true) as Animation
		for track in range(animation.get_track_count()-1, -1, -1):
			var path := animation.track_get_path(track)
			if path.get_subname_count() != 1 or skeleton.find_bone(path.get_subname(0)) < 0:
				animation.remove_track(track)
				continue
			animation.track_set_path(track, NodePath(String(skeleton_path)+":"+String(path.get_subname(0))))
			# Fitted character rigs retain bone bases but have different rest origins.
			# glTF position tracks contain the rest offset as well as motion; rebase
			# that offset so imported attack clips cannot pull joints back to the donor.
			if model_scene != MODEL and animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
				var bone_name := path.get_subname(0)
				var source_index := donor_skeleton.find_bone(bone_name)
				var target_index := skeleton.find_bone(bone_name)
				if source_index >= 0:
					var offset := skeleton.get_bone_rest(target_index).origin - donor_skeleton.get_bone_rest(source_index).origin
					for key in animation.track_get_key_count(track):
						animation.track_set_key_value(track, key, animation.track_get_key_value(track, key) + offset)
			if model_scene.resource_path == DOLL_PREVIEW_PATH and animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				var parts := String(path.get_subname(0)).split(".")
				if parts.size() == 3 and parts[0] in ["index", "middle", "ring", "pinky"]:
					# Match the grip fitted into the doll's exported source clips.
					var curl := {"01": -8.0, "02": -22.0, "03": -28.0}
					var correction := Quaternion(Vector3.RIGHT, deg_to_rad(curl.get(parts[1], 0.0)))
					for key in animation.track_get_key_count(track):
						var rotation: Quaternion = animation.track_get_key_value(track, key)
						animation.track_set_key_value(track, key, (rotation * correction).normalized())
		if String(clip) in ["air_attack_up", "air_attack_down"]:
			# Map the baked poses to quick extension, held contact, quick withdrawal.
			var old_times := [0.0, 4.0/30.0, 7.0/30.0, 9.0/30.0, 11.0/30.0, 17.0/30.0, 0.8]
			var new_times := [0.0, 0.017, 1.0/30.0, 0.17, 0.19, 0.27, 0.32]
			for track in animation.get_track_count():
				for key in animation.track_get_key_count(track):
					var time := animation.track_get_key_time(track, key)
					for segment in range(old_times.size()-1):
						if time <= old_times[segment+1] + 0.00001:
							var weight := inverse_lerp(old_times[segment], old_times[segment+1], time)
							animation.track_set_key_time(track, key, lerpf(new_times[segment], new_times[segment+1], weight))
							break
			animation.length = 0.32
		if String(clip) == "air_attack_forward":
			# Preserve windup/contact; compress only the recovery after frame 12.
			var recovery_start := 11.0/30.0
			for track in animation.get_track_count():
				for key in animation.track_get_key_count(track):
					var time := animation.track_get_key_time(track, key)
					if time > recovery_start:
						animation.track_set_key_time(track, key, recovery_start + (time-recovery_start)*0.35)
			animation.length = recovery_start + (animation.length-recovery_start)*0.35
		library.add_animation(clip, animation)
	target.add_animation_library(&"authored", library)
	donor.free()


func _install_water_combo(target: AnimationPlayer, skeleton: Skeleton3D) -> void:
	# Keep the grounded pelvis/upper body/flip. Leg joints use a swim-idle base
	# with authored attack articulation layered over it, not a frozen replacement.
	# Root compensation still lets physics own travel; source assets stay intact.
	var ground: Animation
	var idle: Animation
	var neutral: Animation
	var spin: Animation
	for clip in target.get_animation_list():
		if String(clip).to_lower().ends_with("slash_2"):
			ground = target.get_animation(clip)
		if String(clip).to_lower().ends_with("water_idle_1"):
			idle = target.get_animation(clip)
		if String(clip).to_lower().ends_with("power_up_1"):
			neutral = target.get_animation(clip)
		if String(clip).to_lower().ends_with("attack_2"):
			spin = target.get_animation(clip)
	if not ground or not idle:
		push_error("Swimming combo requires grounded slash_2 and water_idle_1")
		return
	var library := AnimationLibrary.new()
	var path := target.get_node(target.root_node).get_path_to(skeleton)
	var starts := [0.0, 1.15, 2.33, ground.length]
	var definitions: Array[Dictionary] = []
	for step in range(3):
		definitions.append({"name": StringName("water_combo_%d" % (step + 1)), "source": ground, "start": starts[step], "end": starts[step + 1], "special": false})
	if neutral:
		definitions.append({"name": &"water_neutral_special", "source": neutral, "start": 0.0, "end": neutral.length, "special": true})
	if spin:
		definitions.append({"name": &"water_spin_special", "source": spin, "start": 0.0, "end": spin.length, "special": true})
	for definition in definitions:
		var authored: Animation = definition.source
		var start: float = definition.start
		var animation := Animation.new()
		animation.length = definition.end - start
		animation.step = 1.0 / 30.0
		for track in authored.get_track_count():
			var bone_path := authored.track_get_path(track)
			var type := authored.track_get_type(track)
			if bone_path.get_subname_count() != 1 or type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
				continue
			var bone := StringName(bone_path.get_subname(0))
			if skeleton.find_bone(bone) < 0:
				continue
			var idle_track := -1
			for candidate in idle.get_track_count():
				var candidate_path := idle.track_get_path(candidate)
				if idle.track_get_type(candidate) == type and candidate_path.get_subname_count() == 1 and candidate_path.get_subname(0) == bone:
					idle_track = candidate
					break
			var destination := animation.add_track(type)
			animation.track_set_path(destination, NodePath(String(path) + ":" + String(bone)))
			for frame in range(ceili(animation.length * 30.0) + 1):
				var time := minf(float(frame) / 30.0, animation.length)
				var sample_time: float = start + time
				var source := authored
				var source_track := track
				if definition.special and idle_track >= 0 and (bone in LOWER_BODY_BONES or bone == &"root"):
					source = idle
					source_track = idle_track
					# Keep the pelvis anchored; swimming translation is owned by physics.
					sample_time = 0.0 if bone in [&"pelvis", &"root"] else fmod(start + time, idle.length)
				var value: Variant
				match type:
					Animation.TYPE_POSITION_3D: value = source.position_track_interpolate(source_track, sample_time)
					Animation.TYPE_ROTATION_3D: value = source.rotation_track_interpolate(source_track, sample_time)
					Animation.TYPE_SCALE_3D: value = source.scale_track_interpolate(source_track, sample_time)
				if definition.special and idle_track >= 0 and bone in [&"pelvis", &"root"] and type == Animation.TYPE_ROTATION_3D:
					# Retain the authored spin/body lean as a delta from swim idle,
					# while root translation remains physics-owned.
					value = authored.rotation_track_interpolate(track, start + time) * authored.rotation_track_interpolate(track, start).inverse() * idle.rotation_track_interpolate(idle_track, 0.0)
				elif not definition.special and idle_track >= 0 and bone in LOWER_BODY_BONES and bone != &"pelvis" and type == Animation.TYPE_ROTATION_3D:
					# A shared whole-combo reference and swim phase preserve handoffs.
					# Keep attack flexion relative to its initial leg pose, recentered
					# on swimming legs. The pelvis rotation still carries the full flip.
					var attack_pose: Quaternion = value
					var reference := authored.rotation_track_interpolate(track, 0.0)
					var swim_pose := idle.rotation_track_interpolate(idle_track, fmod(start + time, idle.length))
					var motion := Quaternion.IDENTITY.slerp(reference.inverse() * attack_pose, water_attack_leg_motion_strength)
					value = attack_pose.slerp(swim_pose * motion, water_attack_swim_leg_blend).normalized()
				animation.track_insert_key(destination, time, value)
		library.add_animation(definition.name, animation)
	target.add_animation_library(&"water_combo", library)


func _apply_run_sword_arm_motion() -> void:
	if _current_action != &"run_1" or _upper_body_overlay_active or run_sword_arm_motion <= 0.0:
		return
	var cycle := TAU*get_current_action_position()/maxf(get_action_duration(&"run_1"),0.01)
	# Skeleton-global X is the side camera's depth axis. Local arm axes mostly
	# twist the held guard in depth and do not create readable screen motion.
	for bone: StringName in [&"upper_arm.R",&"forearm.R",&"hand.R"]:
		var index := _skeleton.find_bone(bone)
		if index < 0: continue
		var pose := _skeleton.get_bone_global_pose(index)
		var angle := -0.30*sin(cycle)
		if bone == &"forearm.R": angle = 0.06*sin(cycle+0.35)
		if bone == &"hand.R": angle = deg_to_rad(8.0)+0.025*sin(cycle-0.3)
		pose.basis = Basis(Vector3.RIGHT,angle*run_sword_arm_motion)*pose.basis
		_skeleton.set_bone_global_pose_override(index,pose,1.0,true)
		_skeleton.force_update_all_bone_transforms()


func _seat_master_wrists() -> void:
	if not _master_hand_mesh or not _master_hand_mesh.visible:
		return
	for side: String in MASTER_WRIST_SEATS:
		var hand := _skeleton.find_bone("hand." + side)
		var forearm := _skeleton.find_bone("forearm." + side)
		var resting: Array = MASTER_WRIST_SEATS[side]
		var pose := _skeleton.get_bone_global_pose(hand)
		var center: Vector3 = _skeleton.get_bone_global_pose(forearm) * resting[1]
		# Move the joint center and carry the existing grip rotation with it.
		pose.origin = center - pose.basis * resting[0]
		_skeleton.set_bone_global_pose_override(hand, pose, 1.0, true)


func _apply_idle_sword_clearance(delta: float) -> void:
	if _logical_animation != &"Idle" or _air_slash_active or not _skeleton:
		_idle_sword_clearance_weight = 0.0
		return
	var use_clearance: bool = _current_action == &"idle_4" and _clips.get(&"idle_4") != APPROVED_IDLE_CLIP
	var target := 1.0 if use_clearance else 0.0
	_idle_sword_clearance_weight = move_toward(_idle_sword_clearance_weight, target, delta / 0.15)
	if _idle_sword_clearance_weight <= 0.0:
		return
	apply_idle_sword_clearance_pose(_skeleton, _idle_sword_clearance_weight)


static func apply_idle_sword_clearance_pose(skeleton: Skeleton3D, weight: float) -> void:
	var hand := skeleton.find_bone("hand.R")
	if hand < 0:
		return
	# Separate the blade tip from the face in the gameplay camera projection.
	# The composite outline cannot distinguish two opaque overlapping surfaces.
	var pose := skeleton.get_bone_global_pose(hand)
	pose.basis = Basis(Vector3.RIGHT, deg_to_rad(14.0) * weight) * pose.basis
	skeleton.set_bone_global_pose_override(hand, pose, 1.0, true)
