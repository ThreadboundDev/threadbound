extends "res://Src/Characters/Player/player.gd"

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const RunPoison := preload("res://Src/Tests/Roguelite/run_poison.gd")
const RUN_INVENTORY := preload("res://Src/Tests/Roguelite/run_inventory.tscn")
const EMPOWERED_HIT := &"blue_shore_woven_momentum"
const BASE_CRIT_CHANCE := 0.05
const BASE_CRIT_DAMAGE := 1.5
const MIN_GROUND_COMBO_SEGMENT_TIME := 0.25
const FALLBACK_ATTACK_SPEED_CAP := 1.5
const MIN_ATTACK_HIT_TIME := 0.05
const MIN_FINISHER_QUEUE_TIME := 0.17
const ATTACK_SOURCE_FPS := 30.0
const CHAMBER_AIR_RATE := 1.5
const CHAMBER_GROUND_RATE := 2.5 * 1.25  # Scene playback x live rig rate.
# Inclusive source frames with the edge in front of the doll. The phase
# budgets below are lead, contact and recovery in seconds at 1x speed.
const GROUND_CONTACTS := [Vector2i(22, 24), Vector2i(38, 41), Vector2i(75, 77)]
const GROUND_PHASES := [
	Vector3(0.115, 0.064, 0.095),
	Vector3(0.052, 0.068, 0.182),
	Vector3(0.078, 0.086, 0.211)
]
const FORWARD_AIR_CONTACT := Vector2i(7, 9)
const FORWARD_AIR_PHASES := Vector3(0.115, 0.078, 0.157)
const GROUND_COMBO_FINISHER_DAMAGE := 30.0
const BASE_ROLL_COOLDOWN := 1.0
const GROUND_ROLL_DURATION := 0.46
const GROUND_ROLL_SPEED := 690.0
const ROLL_EXIT_STEP := 12
const ROLL_EXIT_RANGE := 180
const MOMENTUM_LOSS_REFERENCE_DAMAGE := 25.0
const MOMENTUM_LOSS_FRACTION_CAP := 0.60
const SHIELD_PLANT_WINDOW := 2.0
const SHIELD_PLANT_IMPACT := 0.14
const SHIELD_PLANT_ARMOR_END := 0.19
const SHIELD_PLANT_RELEASE_END := 0.40
const HorizonCut := preload("res://Src/VFX/horizon_cut.gd")
const FINISHER_ACTION := &"MomentumFinisher"
const FINISHER_COST := 75.0
const COMBO_WINDOW := 1.15
const RISING_SLASH_HEIGHT := 1.5
const RISING_SLASH_LOAD := 0.067
# The aerial gather skips the first two planted ticks of the load.
const RISING_SLASH_AIR_OFFSET := 2.0 / 60.0
const RISING_SLASH_CONTACT_START := 0.078
const RISING_SLASH_CONTACT_END := 0.218
const RISING_SLASH_DURATION := 0.41
enum TwinFollowup { NONE, RELAUNCH, OVERHEAD, SPIKING }
const SPIKE_WINDOW := Vector2(0.385, 0.585)
const SPIKE_DURATION := 17.0 / 60.0
const TWIN_DURATION := 24.0 / 60.0
const TWIN_ARC := 54.0
const TWIN_BOTH_HITS := 0b11
const TWIN_WINDOWS := [Vector2(0.115, 0.24), Vector2(0.60, 0.78)]
const RISING_SLASH_REACH := 232.0
const UP_AIR_SECTOR := 66.0
const RISING_SLASH_ARC := 70.0

enum BreakthroughState { INACTIVE, PAID_ROLL, FOLLOWUP }
enum ShieldPlantPhase { INACTIVE, BRACING, CHARGED, RELEASING }

class BleedStack:
	var next_tick: float
	var ticks_left: int

class BleedTarget:
	var hurtbox: HurtboxComponent
	var stacks: Array[BleedStack] = []
	var last_attack := -1
	var tick_clock := 0.0
	var pending_ticks := 0
	var damage_units := 0

var weave_ranks: Dictionary[StringName, int] = {}
var weave_empowerment_left := 0.0
var weave_cooldown_left := 0.0
var gathering_tempo_left := 0.0
var guarded_step_left := 0.0
var mending_cooldown_left := 0.0
var mending_attacks := 0
var _bob_and_weave_left := 0.0
var _slipstream_warmup := 0.0
var _slipstream_left := 0.0
var _thread_the_needle_left := 0.0
var _needle_enemy_cooldowns: Dictionary[int, float] = {}
var _regrowth_wait_left := 0.0
var _regrowth_partial_hp := 0.0
var _second_breath_cooldown_left := 0.0
var _last_thread_cooldown_left := 0.0
var _breakthrough_state := BreakthroughState.INACTIVE
var _breakthrough_time_since_roll := 0.0
var _roll_needs_overlap_check := false
var _roll_last_clear_position := Vector2.INF
var _weave_base_health := 0
var _resolving_grapple_hit := false
var _crit_rng := RandomNumberGenerator.new()
var _bleed_rng := RandomNumberGenerator.new()
var _bleed_targets: Dictionary[int, BleedTarget] = {}
var _shortest_ground_segment := INF
var _run_generation := 0
var _attack_sequence := 0
var _last_mending_attack := -1
var _follow_through_hits := 0
var _last_follow_through_attack := -1
var _last_echo_attack := -1
var _echo_clip_range := Vector2.ZERO
var _skill_cast_sequence := -1
var _skill_armor_spent_sequence := -1
var _shield_plant_phase := ShieldPlantPhase.INACTIVE
var _shield_plant_left := 0.0
var _shield_plant_facing := 1
var _shield_plant_charge := 0
var _shield_plant_capacity := 1
var _shield_plant_glow: Line2D
var combo_hits := 0
var _combo_left := 0.0
var _combo_move := &""
var _combo_sequence := -1
var _cut: HorizonCut
var _cut_targets: Array[HurtboxComponent] = []
var _cut_damage := 0
var _cut_elapsed := 0.0
var _cut_blocked := false
var _rising_slash_active := false
var _rise_from_air := false
var _rise_follow_sequence := -1
var _rising_slash_used := false
var _aerial_buffer := Vector2.ZERO
var _twin_cut := false
var _twin_hits := 0  # Contact mask, one bit per swing.
var _twin_followup := TwinFollowup.NONE
var _rise_speed := 0.0
var _rising_slash_ascent := false
var _base_swing_reach := 1.0
var _tip_swing_open := false
var _tip_swing_landed := false
var _tip_chain := 0
var _blade_wave_armed := false
var _blade_wave_targets: Dictionary[int, bool] = {}
var _skill_first_target_id := 0
var _set_stitch_ready := false
var _set_stitch_attack := -1
var _follow_the_thread_ready := false
var _follow_the_thread_bonus := 0.0
var _running_stitch_step := -1
var _running_stitch_left := 0.0
var _running_stitch_cast := false
var _backstitch_target: HurtboxComponent
var _backstitch_damage := 0
var _backstitch_mark: Line2D
var _last_overrun_cast := -1
var _cross_stitch_left := 0.0
var _cross_stitch_mark: Polygon2D
var _base_ap_capacity := 6
var _ap_refund_quarters := 0
var open_spool_left := 0.0
var _open_spool_cooldown := 0.0
var _certain_cut_bonus := 0.0
var steady_guard_left := 0.0
var _staying_power_left := 0.0
var iron_brace_left := 0.0
var _iron_weave_cooldown := 0.0
var second_wind_left := 0.0
var _second_wind_loss := 0.0
var _second_wind_cooldown_left := 0.0
var _ground_swing_landed := false
var _consecutive_combo_hits := 0
# Start of clip segment, start of contact, end of contact, and end of segment.
var _attack_pose_bounds := Vector4.ZERO
var _attack_phase_times := Vector3.ZERO
@onready var _roll_hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _poison := RunPoison.new(self, weave_ranks)


func _ready() -> void:
	super._ready()
	# This action belongs to the playable demo. Respect a future project binding.
	if not InputMap.has_action(FINISHER_ACTION):
		InputMap.add_action(FINISHER_ACTION)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_X
		InputMap.action_add_event(FINISHER_ACTION, key)
		var stick := InputEventJoypadButton.new()
		stick.button_index = JOY_BUTTON_LEFT_STICK
		InputMap.action_add_event(FINISHER_ACTION, stick)
	_base_ap_capacity = max_action_points
	health_component.damaged.connect(_resolve_life_weaves_on_hit)
	if live_3d_visual:
		for strike in 3:
			var duration := live_3d_visual.get_ground_combo_segment_duration(strike, false)
			if duration > 0.0:
				_shortest_ground_segment = minf(_shortest_ground_segment, duration)


func _physics_process(delta: float) -> void:
	second_wind_left = maxf(0.0, second_wind_left - delta)
	_second_wind_cooldown_left = maxf(0.0, _second_wind_cooldown_left - delta)
	steady_guard_left = maxf(0.0, steady_guard_left - delta)
	_staying_power_left = maxf(0.0, _staying_power_left - delta)
	iron_brace_left = maxf(0.0, iron_brace_left - delta)
	_iron_weave_cooldown = maxf(0.0, _iron_weave_cooldown - delta)
	open_spool_left = maxf(0.0, open_spool_left - delta)
	_open_spool_cooldown = maxf(0.0, _open_spool_cooldown - delta)
	weave_empowerment_left = maxf(0.0, weave_empowerment_left - delta)
	weave_cooldown_left = maxf(0.0, weave_cooldown_left - delta)
	gathering_tempo_left = maxf(0.0, gathering_tempo_left - delta)
	guarded_step_left = maxf(0.0, guarded_step_left - delta)
	mending_cooldown_left = maxf(0.0, mending_cooldown_left - delta)
	_bob_and_weave_left = maxf(0.0, _bob_and_weave_left - delta)
	_slipstream_left = maxf(0.0, _slipstream_left - delta)
	_thread_the_needle_left = maxf(0.0, _thread_the_needle_left - delta)
	if _cross_stitch_left > 0.0:
		_cross_stitch_left = maxf(0.0, _cross_stitch_left - delta)
		if _cross_stitch_left == 0.0:
			_clear_cross_stitch_mark()
	if _breakthrough_state != BreakthroughState.INACTIVE and not is_dash_active():
		_breakthrough_time_since_roll += delta
		if _breakthrough_time_since_roll >= Weaves.BREAKTHROUGH_FOLLOWUP_WINDOW:
			_breakthrough_state = BreakthroughState.INACTIVE
	for enemy_id: int in _needle_enemy_cooldowns.keys():
		var remaining := _needle_enemy_cooldowns[enemy_id] - delta
		if remaining <= 0.0:
			_needle_enemy_cooldowns.erase(enemy_id)
		else:
			_needle_enemy_cooldowns[enemy_id] = remaining
	if _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			_drop_chain()
	var previous_position := global_position
	if _cut and (save_point_interaction_active or is_instance_valid(house_door_transition_owner) or is_dead):
		_end_cut()
	if Input.is_action_just_pressed(FINISHER_ACTION):
		_try_horizon_cut()
	if _cut:
		_process_momentum(delta)
		_process_action_point_recharge(delta)
		_update_cut(delta)
	else:
		super._physics_process(delta)
	_update_running_stitch(delta)
	_update_backstitch_mark()
	if is_on_floor() and velocity.y >= 0.0 and not _rising_slash_active:
		_rising_slash_used = false
	if velocity.y >= 0.0 or is_in_prototype_water():
		_rising_slash_ascent = false
	if is_instance_valid(_shield_plant_glow) and live_3d_visual:
		var hand := live_3d_visual.get_shield_plant_offset()
		if hand.is_finite():
			_shield_plant_glow.position = hand + Vector2(3.0 * last_direction, 0.0)
			_shield_plant_glow.scale.x = last_direction
	if _roll_needs_overlap_check:
		_update_roll_overlap()
	_update_life_weaves(delta)
	if not _bleed_targets.is_empty():
		_update_bleed(delta)
	if is_dead:
		_poison.clear()
	elif weave_ranks.has(Weaves.VENOM_THREAD):
		_poison.advance(delta, _weave_bonus(Weaves.CREEPING_VENOM))
	if not is_dead and (weave_ranks.has(Weaves.SLIPSTREAM) or weave_ranks.has(Weaves.THREAD_THE_NEEDLE)):
		_update_move_speed_weaves(previous_position, delta)


func add_run_weave(id: StringName) -> void:
	var current_rank: int = weave_ranks.get(id, 0)
	if not Weaves.can_rank_up(id, current_rank):
		return
	weave_ranks[id] = current_rank + 1
	if id == Weaves.VITAL_THREAD:
		if _weave_base_health == 0:
			_weave_base_health = health_component.max_health
		_set_run_max_health(roundi(_weave_base_health * (1.0 + _weave_bonus(id))))
	elif id == Weaves.SPARE_STEP:
		restore_air_jump()
	elif id == Weaves.DEEP_RESERVE:
		set_action_points(current_action_points + 1, max_action_points + 1)


func reset_run_weaves() -> void:
	if _twin_cut:
		_finish_cancelled_attack()
	_end_cut()
	_drop_chain()
	_combo_sequence = -1
	_run_generation += 1
	_tip_swing_open = false
	_tip_chain = 0
	_blade_wave_armed = false
	_blade_wave_targets.clear()
	_clear_rising_slash()
	_rising_slash_used = false
	_rising_slash_ascent = false
	_clear_shield_plant()
	for blast in find_children("ShieldPlantBlast*", "Polygon2D", false, false):
		blast.hide()
		blast.queue_free()
	weave_ranks.clear()
	_bleed_targets.clear()
	_poison.clear()
	set_action_points(mini(current_action_points, _base_ap_capacity), _base_ap_capacity)
	_ap_refund_quarters = 0
	open_spool_left = 0.0
	_open_spool_cooldown = 0.0
	_certain_cut_bonus = 0.0
	steady_guard_left = 0.0
	_staying_power_left = 0.0
	iron_brace_left = 0.0
	_iron_weave_cooldown = 0.0
	second_wind_left = 0.0
	_second_wind_loss = 0.0
	_second_wind_cooldown_left = 0.0
	air_jump_available = true
	weave_empowerment_left = 0.0
	weave_cooldown_left = 0.0
	gathering_tempo_left = 0.0
	guarded_step_left = 0.0
	mending_cooldown_left = 0.0
	mending_attacks = 0
	_bob_and_weave_left = 0.0
	_slipstream_warmup = 0.0
	_slipstream_left = 0.0
	_thread_the_needle_left = 0.0
	_needle_enemy_cooldowns.clear()
	_regrowth_wait_left = 0.0
	_regrowth_partial_hp = 0.0
	_second_breath_cooldown_left = 0.0
	_last_thread_cooldown_left = 0.0
	_breakthrough_state = BreakthroughState.INACTIVE
	_breakthrough_time_since_roll = 0.0
	if current_chest is BaseChest:
		current_chest.stop_dash_on_enemy_contact()
		current_chest.dash_cooldown_timer = 0.0
	_attack_sequence = 0
	_rise_follow_sequence = -1
	_last_mending_attack = -1
	_follow_through_hits = 0
	_last_follow_through_attack = -1
	_last_echo_attack = -1
	_clear_echo_strikes()
	_skill_cast_sequence = -1
	_skill_armor_spent_sequence = -1
	_skill_first_target_id = 0
	_last_overrun_cast = -1
	_clear_cross_stitch_mark()
	_reset_skill_combo_weaves()
	_ground_swing_landed = false
	_consecutive_combo_hits = 0
	_attack_phase_times = Vector3.ZERO
	if _weave_base_health > 0:
		_set_run_max_health(_weave_base_health)
		_weave_base_health = 0


func get_run_inventory_scene() -> PackedScene:
	return RUN_INVENTORY


func get_run_inventory_snapshot() -> Dictionary:
	# Attack profiles have their own base damage. Report the stat that scales them.
	var base_attack_damage := float(player_stats.attack_damage) * get_momentum_attack_damage_multiplier()
	base_attack_damage *= 1.0 + _weave_bonus(Weaves.REINFORCED_THREAD)
	var ap_recharge := player_stats.action_point_recharge_multiplier * get_pattern_action_point_recharge_multiplier()
	ap_recharge *= get_momentum_action_point_recharge_multiplier()
	if is_meditating:
		ap_recharge *= meditation_ap_recharge_multiplier
	return {
		"ranks": weave_ranks.duplicate(),
		"current_health": health_component.current_health,
		"max_health": health_component.max_health,
		"base_attack_damage": base_attack_damage,
		"base_attack_reach": _base_attack_reach_multiplier(),
		"tip_damage_bonus": _tip_damage_bonus(),
		"tip_chain": _tip_chain,
		"attack_speed": get_momentum_attack_speed_multiplier(),
		"attack_speed_bonus": _attack_speed_weave_bonus(),
		"attack_speed_capped": _uncapped_attack_speed() > _attack_speed_cap(),
		"move_speed": speed * get_momentum_move_speed_multiplier(),
		"swim_speed": get_swim_cruise_speed(),
		"move_speed_bonus": _move_speed_weave_bonus(),
		"crit_chance": _crit_chance(),
		"crit_chance_bonus": _crit_chance() - BASE_CRIT_CHANCE,
		"crit_damage": _crit_damage_multiplier(),
		"skill_damage": player_stats.skill_damage_multiplier * (1.0 + _weave_bonus(Weaves.CHARGED_THREAD)),
		"resistance": get_effective_resistance(),
		"mitigation": get_effective_resistance_mitigation(),
		"guarded_step_bonus": _guarded_step_bonus(),
		"guarded_step_left": guarded_step_left,
		"mending_heal": _mending_heal_amount(),
		"mending_attacks": mending_attacks,
		"mending_cooldown_left": mending_cooldown_left,
		"regrowth_wait_left": _regrowth_wait_left,
		"second_breath_cooldown_left": _second_breath_cooldown_left,
		"last_thread_cooldown_left": _last_thread_cooldown_left,
		"ap": Vector2i(current_action_points, max_action_points),
		"ap_recharge": ap_recharge,
		"momentum_gain": player_stats.momentum_generation_multiplier * get_pattern_momentum_generation_multiplier() * (1.0 + _weave_bonus(Weaves.RISING_THREAD)),
		"empowered": weave_empowerment_left > 0.0,
	}


func _set_run_max_health(new_max: int) -> void:
	var previous_health := health_component.current_health
	var health_ratio := float(previous_health) / float(health_component.max_health)
	max_health = new_max
	health_component.max_health = new_max
	var minimum := 1 if previous_health > 0 else 0
	health_component.current_health = clampi(roundi(new_max * health_ratio), minimum, new_max)
	health_component.health_changed.emit(health_component.current_health, new_max)


func _weave_bonus(id: StringName) -> float:
	return Weaves.bonus(id, weave_ranks.get(id, 0))


func get_ground_jump_height_multiplier() -> float:
	return 1.0 + _weave_bonus(Weaves.HIGH_STITCH)


func get_ground_jump_grace_time() -> float:
	return super.get_ground_jump_grace_time() + _weave_bonus(Weaves.LATE_LIFT)


func get_air_jump_capacity() -> int:
	return super.get_air_jump_capacity() + roundi(_weave_bonus(Weaves.SPARE_STEP))


func get_action_point_capacity_limit() -> int:
	return super.get_action_point_capacity_limit() + int(weave_ranks.get(Weaves.DEEP_RESERVE, 0))


func get_reserve_action_points() -> Vector2i:
	var reserve := Vector2i(0, max_action_points - _base_ap_capacity)
	for index in range(_base_ap_capacity, _action_point_recharge_timers.size()):
		if _action_point_recharge_timers[index] <= 0.0:
			reserve.x += 1
	return reserve


func get_momentum_action_point_recharge_multiplier() -> float:
	return super.get_momentum_action_point_recharge_multiplier() * (1.0 + _weave_bonus(Weaves.STEADY_CURRENT))


func spend_action_points(amount: int) -> bool:
	if amount <= 0 or open_spool_left > 0.0:
		return true
	if not super.spend_action_points(amount):
		if not weave_ranks.has(Weaves.OPEN_SPOOL) or _open_spool_cooldown > 0.0:
			return false
		open_spool_left = Weaves.OPEN_SPOOL_DURATION
		_open_spool_cooldown = Weaves.OPEN_SPOOL_COOLDOWN
		return true
	_ap_refund_quarters += mini(amount * 4, int(weave_ranks.get(Weaves.EFFICIENT_STITCH, 0)))
	if _ap_refund_quarters >= 4:
		restore_action_points(floori(float(_ap_refund_quarters) / 4.0))
		_ap_refund_quarters %= 4
	return true


func get_roll_cooldown() -> float:
	return BASE_ROLL_COOLDOWN - _weave_bonus(Weaves.QUICK_RESET)


func can_start_dash() -> bool:
	# Jump runs before dash input, while the body still has its last floor contact.
	var leaving_floor := Input.is_action_just_pressed(&"Jump") and not is_zero_approx(velocity.y)
	return not _rising_slash_active and _shield_plant_phase == ShieldPlantPhase.INACTIVE \
		and (is_in_prototype_water() or (is_on_floor() and not leaving_floor)) and super.can_start_dash()


func get_dash_duration(default_duration: float) -> float:
	return GROUND_ROLL_DURATION if is_on_floor() and not is_in_prototype_water() else default_duration


func get_dash_travel_speed(default_speed: float) -> float:
	return GROUND_ROLL_SPEED if is_on_floor() and not is_in_prototype_water() else default_speed


func _get_momentum_gain_curve_multiplier() -> float:
	return 0.80 * super._get_momentum_gain_curve_multiplier() * (1.0 + _weave_bonus(Weaves.RISING_THREAD))


func get_momentum_damage_loss_multiplier() -> float:
	return 1.0 - _weave_bonus(Weaves.STEADFAST)


func _lose_momentum_from_damage(damage: DamageData) -> void:
	if damage.amount <= 0 or momentum <= 0.0:
		return
	var before := momentum
	var fullness := minf(before / 100.0, 1.0)
	var fraction := lerpf(0.15, 0.50, fullness) * damage.amount / MOMENTUM_LOSS_REFERENCE_DAMAGE
	var loss := before * minf(fraction, MOMENTUM_LOSS_FRACTION_CAP) * get_momentum_damage_loss_multiplier()
	_change_momentum(-loss)
	if _flow_state_active and _second_wind_cooldown_left <= 0.0 and weave_ranks.has(Weaves.SECOND_WIND):
		_second_wind_loss = before - momentum
		second_wind_left = Weaves.SECOND_WIND_WINDOW


func get_second_wind_recovery() -> float:
	return _second_wind_loss * _weave_bonus(Weaves.SECOND_WIND) if second_wind_left > 0.0 else 0.0


func _recover_second_wind() -> void:
	var recovery := get_second_wind_recovery()
	if recovery <= 0.0:
		return
	second_wind_left = 0.0
	_second_wind_loss = 0.0
	_second_wind_cooldown_left = Weaves.SECOND_WIND_COOLDOWN
	_change_momentum(recovery)


func _get_momentum_capacity() -> float:
	return 100.0 + _weave_bonus(Weaves.OVERFLOW) if _flow_state_active else 100.0


func is_overflow_active() -> bool:
	return _flow_state_active and momentum > 100.0 and weave_ranks.has(Weaves.OVERFLOW)


func _get_momentum_multiplier(low_value: float, mid_value: float, high_value: float, flow_value: float) -> float:
	if is_overflow_active():
		return 1.0 + (flow_value - 1.0) * (1.0 + Weaves.OVERFLOW_BONUS_STRENGTH)
	return super._get_momentum_multiplier(low_value, mid_value, high_value, flow_value)


func _enter_flow_state() -> void:
	if _flow_state_active:
		return
	super._enter_flow_state()
	_change_momentum(_weave_bonus(Weaves.OVERFLOW))


func _exit_flow_state() -> void:
	super._exit_flow_state()
	second_wind_left = 0.0
	_second_wind_loss = 0.0
	if momentum > 100.0:
		momentum = 100.0


func get_momentum_dash_speed_multiplier() -> float:
	return super.get_momentum_dash_speed_multiplier() * (1.0 + _weave_bonus(Weaves.LONG_STEP))


func start_dash_iframe(duration: float, direction := Vector2.ZERO) -> void:
	super.start_dash_iframe(duration, direction)
	_dash_iframe_timer = maxf(_dash_iframe_timer, _dash_contact_phase_timer + _weave_bonus(Weaves.EVASIVE_STITCH))


func stop_dash_on_enemy_contact(_enemy_position_x: float) -> void:
	# Blue Shore rolls travel through enemies while protected.
	pass


func _cancel_dash_iframe() -> void:
	super._cancel_dash_iframe()
	_roll_needs_overlap_check = false
	_roll_last_clear_position = Vector2.INF


func on_roll_started(free_followup: bool) -> void:
	_roll_needs_overlap_check = true
	if live_3d_visual and current_chest is BaseChest:
		live_3d_visual.roll_duration = current_chest.dash_timer
	_breakthrough_time_since_roll = 0.0
	_breakthrough_state = BreakthroughState.INACTIVE
	if not free_followup and weave_ranks.has(Weaves.BREAKTHROUGH):
		_breakthrough_state = BreakthroughState.PAID_ROLL


func _roll_contact_at(at: Vector2) -> EnemyBase:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _roll_hurt_shape.shape
	query.transform = _roll_hurt_shape.global_transform.translated(at - global_position)
	query.collision_mask = hurtbox.collision_mask
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var closest: EnemyBase
	var closest_distance := INF
	for overlap in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var area := overlap.collider as Area2D
		if not area or area.name != &"ContactHitbox" or not area.monitoring:
			continue
		var enemy := area.get_parent() as EnemyBase
		if not enemy or enemy.is_dead:
			continue
		var distance := enemy.global_position.distance_squared_to(at)
		if distance < closest_distance:
			closest = enemy
			closest_distance = distance
	return closest


func _update_roll_overlap() -> void:
	if is_dead:
		_roll_needs_overlap_check = false
		return
	var enemy := _roll_contact_at(global_position)
	if _dash_iframe_timer > 0.0 or is_dash_active():
		if not enemy:
			_roll_last_clear_position = global_position
		return

	_roll_needs_overlap_check = false
	if not enemy:
		_roll_last_clear_position = Vector2.INF
		return
	var direction := signf(global_position.x - enemy.global_position.x)
	if is_zero_approx(direction):
		direction = float(last_direction)
	var exit_position := _find_roll_exit(direction)
	_roll_last_clear_position = Vector2.INF
	# Resolve one normal contact while the hitboxes are still overlapping.
	enemy._try_contact_hurtbox(hurtbox)
	if exit_position.is_finite():
		var exit_direction := signf(exit_position.x - global_position.x)
		global_position = exit_position
		velocity.x = absf(velocity.x) * exit_direction
		reset_physics_interpolation()


func _find_roll_exit(direction: float) -> Vector2:
	for distance in range(ROLL_EXIT_STEP, ROLL_EXIT_RANGE + 1, ROLL_EXIT_STEP):
		for side: float in [direction, -direction]:
			var offset := Vector2(side * distance, 0.0)
			var candidate := global_position + offset
			if not _roll_contact_at(candidate) and not test_move(global_transform, offset):
				return candidate
	if _roll_last_clear_position.is_finite():
		var offset := _roll_last_clear_position - global_position
		if not _roll_contact_at(_roll_last_clear_position) and not test_move(global_transform, offset):
			return _roll_last_clear_position
	return Vector2.INF


func get_breakthrough_followup_time() -> float:
	if _breakthrough_state == BreakthroughState.FOLLOWUP:
		return maxf(0.0, Weaves.BREAKTHROUGH_FOLLOWUP_WINDOW - _breakthrough_time_since_roll)
	return 0.0


func can_use_free_roll() -> bool:
	return not is_dash_active() and get_breakthrough_followup_time() > 0.0


func receive_ignored_health_hit(damage: DamageData) -> void:
	if _cut:
		return
	if (
		_breakthrough_state == BreakthroughState.PAID_ROLL and _dash_iframe_timer > 0.0
		and not god_mode_enabled and damage.amount > 0
		and is_instance_valid(damage.source) and damage.source.is_in_group(&"enemies")
	):
		_breakthrough_state = BreakthroughState.FOLLOWUP
	super.receive_ignored_health_hit(damage)


func _update_life_weaves(delta: float) -> void:
	_second_breath_cooldown_left = maxf(0.0, _second_breath_cooldown_left - delta)
	_last_thread_cooldown_left = maxf(0.0, _last_thread_cooldown_left - delta)
	var healing_time := maxf(0.0, delta - _regrowth_wait_left)
	_regrowth_wait_left = maxf(0.0, _regrowth_wait_left - delta)
	if is_dead or health_component.is_dead or not weave_ranks.has(Weaves.REGROWTH):
		return
	if health_component.current_health >= health_component.max_health:
		_regrowth_partial_hp = 0.0
		return
	_regrowth_partial_hp += health_component.max_health * _weave_bonus(Weaves.REGROWTH) * healing_time
	var whole_hp := floori(_regrowth_partial_hp)
	if whole_hp > 0:
		_regrowth_partial_hp -= whole_hp
		health_component.heal(whole_hp)


func _resolve_life_weaves_on_hit(damage: DamageData) -> void:
	if weave_ranks.has(Weaves.STAYING_POWER):
		_staying_power_left = Weaves.STAYING_POWER_DURATION
	_regrowth_wait_left = Weaves.REGROWTH_DELAY
	_regrowth_partial_hp = 0.0
	# HealthComponent emits damaged before publishing the new HP or checking for death.
	var hp := health_component.current_health
	var maximum := health_component.max_health
	if hp == 0:
		if (
			_last_thread_cooldown_left <= 0.0 and weave_ranks.has(Weaves.THE_LAST_THREAD)
			and is_instance_valid(damage.source) and damage.source.is_in_group(&"enemies")
		):
			_last_thread_cooldown_left = Weaves.THE_LAST_THREAD_COOLDOWN
			health_component.current_health = maxi(1, roundi(maximum * _weave_bonus(Weaves.THE_LAST_THREAD)))
		return
	if _second_breath_cooldown_left > 0.0 or not weave_ranks.has(Weaves.SECOND_BREATH):
		return
	var threshold := maximum * Weaves.SECOND_BREATH_THRESHOLD
	if hp < threshold and hp + damage.amount >= threshold:
		_second_breath_cooldown_left = Weaves.SECOND_BREATH_COOLDOWN
		health_component.current_health = mini(maximum, hp + roundi(maximum * _weave_bonus(Weaves.SECOND_BREATH)))


func get_momentum_move_speed_multiplier() -> float:
	var steering := 0.46 if _rising_slash_active else 1.0
	# Holding forward selects the follow-up. Leave space for the sword
	# until it extends, without braking retreat or an unassisted aerial.
	if is_attacking and Input.get_axis("move_left", "move_right") * last_direction > 0.0:
		if _rising_slash_active and _combo_sequence == _attack_sequence \
				and _aerial_buffer.x * last_direction > 0.55 and absf(_aerial_buffer.y) <= 0.55:
			steering = 0.16
		elif _rise_follow_sequence == _attack_sequence and _is_forward_air():
			steering = lerpf(0.16, 1.0, smoothstep(_attack_phase_times.x, _attack_phase_times.y, attack_timer))
	return super.get_momentum_move_speed_multiplier() * (1.0 + _move_speed_weave_bonus()) * steering


func get_swim_cruise_speed() -> float:
	return super.get_swim_cruise_speed() * (1.0 + _move_speed_weave_bonus())


func _move_speed_weave_bonus() -> float:
	var bonus := _weave_bonus(Weaves.SILKEN_STEP)
	if _bob_and_weave_left > 0.0:
		bonus += _weave_bonus(Weaves.BOB_AND_WEAVE)
	if _slipstream_left > 0.0:
		bonus += _weave_bonus(Weaves.SLIPSTREAM)
	if _thread_the_needle_left > 0.0:
		bonus += _weave_bonus(Weaves.THREAD_THE_NEEDLE)
	return bonus


func _update_move_speed_weaves(previous_position: Vector2, delta: float) -> void:
	var horizontal := Input.get_axis(&"move_left", &"move_right")
	var direction := _get_swim_input_direction(horizontal) if is_in_prototype_water() else Vector2(horizontal, 0.0)
	var moving := not is_hurt and not is_dash_active() and direction.dot(global_position - previous_position) > 0.01
	if weave_ranks.has(Weaves.SLIPSTREAM):
		if moving:
			_slipstream_warmup = minf(_slipstream_warmup + delta, Weaves.SLIPSTREAM_WARMUP)
			if _slipstream_warmup >= Weaves.SLIPSTREAM_WARMUP or _slipstream_left > 0.0:
				_slipstream_left = Weaves.SLIPSTREAM_STOP_GRACE
		else:
			_slipstream_warmup = 0.0
	if moving and weave_ranks.has(Weaves.THREAD_THE_NEEDLE):
		_check_needle_pass(previous_position)


func _check_needle_pass(previous_position: Vector2) -> void:
	var radius_squared := Weaves.THREAD_THE_NEEDLE_RANGE * Weaves.THREAD_THE_NEEDLE_RANGE
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node2D
		if not enemy or _needle_enemy_cooldowns.has(enemy.get_instance_id()):
			continue
		var enemy_health := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if not enemy_health or enemy_health.is_dead:
			continue
		var point := enemy.global_position
		if previous_position.distance_squared_to(point) <= radius_squared:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(point, previous_position, global_position)
		if closest.distance_squared_to(point) <= radius_squared:
			_thread_the_needle_left = Weaves.THREAD_THE_NEEDLE_DURATION
			_needle_enemy_cooldowns[enemy.get_instance_id()] = Weaves.THREAD_THE_NEEDLE_ENEMY_COOLDOWN


func get_effective_resistance() -> int:
	var staying := _weave_bonus(Weaves.STAYING_POWER) if _staying_power_left > 0.0 else 0.0
	return maxi(0, super.get_effective_resistance() + roundi(_weave_bonus(Weaves.TIGHT_WEAVE) + staying) + _guarded_step_bonus())


func modify_accepted_incoming_health_hit(damage: DamageData) -> DamageData:
	if _cut:
		var ignored := damage.duplicate_for_hit(damage.source, damage.hit_position)
		ignored.amount = 0
		return ignored
	if steady_guard_left <= 0.0 and weave_ranks.has(Weaves.STEADY_GUARD):
		steady_guard_left = _weave_bonus(Weaves.STEADY_GUARD)
		var absorbed := damage.duplicate_for_hit(damage.source, damage.hit_position)
		absorbed.amount = 0
		return absorbed
	if weave_ranks.has(Weaves.IRON_WEAVE) and _iron_weave_cooldown <= 0.0:
		_iron_weave_cooldown = Weaves.IRON_WEAVE_COOLDOWN
		iron_brace_left = Weaves.IRON_WEAVE_DURATION
	if iron_brace_left > 0.0 and weave_ranks.has(Weaves.IRON_WEAVE):
		var braced := damage.duplicate_for_hit(damage.source, damage.hit_position)
		braced.amount = maxi(1, roundi(damage.amount * (1.0 - get_effective_resistance_mitigation())))
		damage = braced
	return _try_shield_plant_block(damage)


func _guarded_step_bonus() -> int:
	return roundi(_weave_bonus(Weaves.GUARDED_STEP)) if guarded_step_left > 0.0 else 0


func _mending_heal_amount() -> int:
	return roundi(health_component.max_health * _weave_bonus(Weaves.MENDING_STITCH))


func start_attack(is_special := false) -> void:
	if _shield_plant_phase != ShieldPlantPhase.INACTIVE:
		return
	if is_special and Input.is_action_pressed(&"move_down") and not is_in_prototype_water():
		if can_start_attack(true) and spend_action_points(neutral_special_action_point_cost):
			_begin_shield_plant()
		return
	# Only a fresh press branches out of Twin Cut. The last request wins
	# until both sword contacts are confirmed and the return window closes.
	if _twin_cut:
		if _twin_followup != TwinFollowup.SPIKING and not is_on_floor():
			if not is_special:
				_twin_followup = TwinFollowup.OVERHEAD
			elif Input.is_action_pressed(&"move_up"):
				_twin_followup = TwinFollowup.RELAUNCH
		return
	if _rising_slash_active and not is_special and attack_timer >= RISING_SLASH_CONTACT_END:
		_aerial_buffer = _get_attack_input_direction()
		return
	if is_special and Input.is_action_pressed(&"move_up") and not is_in_prototype_water():
		var cancel := current_attack_uses_ground_combo and ground_combo_step < 2 and _ground_swing_landed \
				and not is_dead and not is_hurt and not is_blocking and not is_dash_active()
		if not _rising_slash_used and (cancel or can_start_attack()) and spend_action_points(neutral_special_action_point_cost):
			if cancel:
				_finish_cancelled_attack()
			_begin_rising_slash()
		return
	var was_attacking := is_attacking
	var sequence := _attack_sequence
	super.start_attack(is_special)
	if not was_attacking and is_attacking:
		if sequence == _attack_sequence:
			_attack_sequence += 1
		if is_special:
			_begin_skill_combo_weave_cast()


func should_ignore_health_damage(damage: DamageData) -> bool:
	return _cut != null or super.should_ignore_health_damage(damage)


func should_ignore_enemy_contact(enemy: Node = null) -> bool:
	# An interrupted target cannot trade passive body damage during the juggle.
	if enemy is EnemyBase and enemy.state_machine and enemy.state_machine.current_state_name == &"Hurt":
		return true
	return _cut != null or super.should_ignore_enemy_contact(enemy)


func _try_horizon_cut() -> void:
	if _cut or momentum < FINISHER_COST or is_dead or is_hurt or is_meditating \
			or is_ledge_hanging or is_ledge_climbing or is_in_prototype_water() or bank_dive_active \
			or save_point_interaction_active or is_instance_valid(house_door_transition_owner) \
			or _shield_plant_phase != ShieldPlantPhase.INACTIVE or _is_grapple_restricting() \
			or _is_menu_close_input_guard_active() or is_dash_active() or is_blocking:
		return
	# Allow a confirmed basic to cancel into the finisher, never a whiff.
	if is_attacking:
		if _combo_sequence != _attack_sequence or combo_hits == 0 or current_attack_is_special \
				or current_attack_uses_grapple_strike:
			return
		_finish_cancelled_attack()
	elif not can_start_attack() and combo_hits == 0:
		return
	var direction := Input.get_axis("move_left", "move_right")
	if absf(direction) > 0.25:
		last_direction = int(signf(direction))
	if current_gloves and current_gloves.has_method("cancel_for_committed_attack"):
		current_gloves.call("cancel_for_committed_attack")
	# Snapshot damage before the meter spend changes Flow and damage scaling.
	current_attack_is_special = true
	_cut_damage = roundi(5.0 * player_stats.attack_damage * player_stats.skill_damage_multiplier
			* get_momentum_attack_damage_multiplier() * _run_damage_multiplier(false))
	set_momentum(momentum - FINISHER_COST)
	_drop_chain()
	_cut_elapsed = 0.0
	_cut_blocked = false
	_cut = HorizonCut.new()
	_cut.name = "HorizonCut"
	add_child(_cut)
	_cut.begin($CollisionShape2D.global_position - Vector2(0, 30), last_direction)
	is_attacking = true
	is_wall_clinging = false
	velocity = Vector2.ZERO
	if live_3d_visual:
		live_3d_visual.play_ground_combo_strike(0, false, 1.0)
	AudioManager.play_sfx(&"player_smash_swing", -6.0, 0.03)


func _update_cut(delta: float) -> void:
	var previous := _cut_elapsed
	_cut_elapsed += delta
	var windup := smoothstep(0.0, HorizonCut.START, _cut_elapsed)
	var dash := smoothstep(HorizonCut.START, HorizonCut.STOP, _cut_elapsed)
	var release := smoothstep(HorizonCut.IMPACT, HorizonCut.END, _cut_elapsed)
	if live_3d_visual:
		live_3d_visual.sample_attack_pose(0.12 + 0.35 * windup + 0.32 * dash + 0.30 * release)
		live_3d_visual.set_rising_slash_angle(lerpf(-0.85, -2.85, windup) + 2.95 * dash - 0.65 * release)
	if previous < HorizonCut.START and _cut_elapsed >= HorizonCut.START:
		_mark_cut_targets()
		AudioManager.play_sfx(&"player_attack", -2.0, 0.03)
	var step := dash - smoothstep(HorizonCut.START, HorizonCut.STOP, previous)
	if step > 0.0 and not _cut_blocked:
		# Sweep the real body so walls, solid ledges and closed doors stop the dash.
		_cut_blocked = move_and_collide(Vector2.RIGHT * last_direction * step * _cut.travel) != null
	if previous < HorizonCut.IMPACT and _cut_elapsed >= HorizonCut.IMPACT:
		_resolve_cut()
	_cut.advance(_cut_elapsed, $CollisionShape2D.global_position - Vector2(0, 30))
	if _cut_elapsed >= HorizonCut.END:
		_end_cut()


func _mark_cut_targets() -> void:
	# Snapshot active hurtboxes at the flash. Camera motion cannot add victims.
	var viewport := get_viewport()
	var rect := viewport.get_visible_rect()
	var inverse := viewport.get_canvas_transform().affine_inverse()
	var box := RectangleShape2D.new()
	box.size = inverse.basis_xform(rect.size).abs()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform.origin = inverse * rect.get_center()
	query.collision_mask = attack_hitbox.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var seen := {}
	for result in get_world_2d().direct_space_state.intersect_shape(query, 256):
		var hurtbox := result.collider as HurtboxComponent
		if not hurtbox or not hurtbox.monitorable or not is_instance_valid(hurtbox.hurtbox_owner):
			continue
		var enemy := hurtbox.hurtbox_owner as Node2D
		if not enemy or not enemy.is_in_group(&"enemies") or seen.has(enemy) \
				or not enemy.is_visible_in_tree() or enemy.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if not hurtbox.health_component or hurtbox.health_component.is_dead:
			continue
		seen[enemy] = true
		_cut_targets.append(hurtbox)
		_cut.marks.append(_get_hurtbox_feedback_position(hurtbox))


func _resolve_cut() -> void:
	for hurtbox in _cut_targets:
		if not is_instance_valid(hurtbox) or not hurtbox.is_inside_tree() or not hurtbox.monitorable:
			continue
		var enemy := hurtbox.hurtbox_owner as Node2D
		if not is_instance_valid(enemy) or not enemy.is_visible_in_tree() or enemy.is_queued_for_deletion() \
				or enemy.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var hit := DamageData.new()
		hit.source = self
		hit.amount = _cut_damage
		hit.hit_position = _get_hurtbox_feedback_position(hurtbox)
		hit.is_secondary = true
		hit.hit_pause = 0.0
		hit.use_receiver_screen_shake_fallback = false
		hit.suppress_knockback = enemy is ProtoWeaver or enemy.is_in_group(&"bosses")
		hit.knockback = Vector2(410.0 * last_direction, -320.0)
		hit.hitstun = 0.40
		hurtbox.receive_hit(hit)
	_cut_targets.clear()
	AudioManager.play_sfx(&"player_smash_impact", -3.0, 0.03)
	CombatFeedback.screen_shake(self, 4.0, 0.13)


func _end_cut() -> void:
	if not _cut:
		return
	_cut.queue_free()
	_cut = null
	_cut_targets.clear()
	velocity = Vector2.ZERO
	if live_3d_visual:
		live_3d_visual.set_rising_slash_angle(NAN)
	_finish_cancelled_attack()
	attack_cooldown_timer = 0.0
	current_body_anim = ""


func _begin_rising_slash() -> void:
	_aerial_buffer = Vector2.ZERO
	_begin_skill_combo_weave_cast()
	if current_gloves and current_gloves.has_method("cancel_for_committed_attack"):
		current_gloves.call("cancel_for_committed_attack")
	var base_jump_speed := prototype_swim_exit_jump_speed
	if current_boots is BaseBoots:
		base_jump_speed = current_boots.base_jump_force
	_rise_speed = base_jump_speed * sqrt(RISING_SLASH_HEIGHT)
	velocity.y = 0.0
	velocity.x *= 0.46
	coyote_timer = 0.0
	is_wall_clinging = false
	wall_cling_timer = 0.0
	landing_animation_timer = 0.0
	_rise_from_air = not is_on_floor()
	_rising_slash_active = true
	_rising_slash_used = true
	_rising_slash_ascent = false
	_attack_sequence += 1
	is_attacking = true
	current_attack_is_special = true
	attack_timer = RISING_SLASH_AIR_OFFSET if _rise_from_air else 0.0
	attack_cooldown_timer = player_stats.attack_cooldown
	attack_active_started = false
	attack_active_finished = false
	_stance_transition_anim = &""
	current_body_anim = "Rising_Slash"
	# A cancelled swing queues a deferred polygon reset. Queue this shape
	# after it, before the first active frame, including on a relaunch.
	attack_collision_polygon.set_deferred("polygon", _build_attack_sector_polygon(RISING_SLASH_ARC, RISING_SLASH_REACH))
	var strike := DamageData.new()
	strike.amount = maxi(1, roundi(player_stats.attack_damage * player_stats.skill_damage_multiplier * get_momentum_attack_damage_multiplier()))
	strike.knockback = Vector2(65.0 * last_direction, -185.0)
	strike.hitstun = 0.15
	strike.hit_pause = 0.022
	strike.is_melee = true
	strike.use_receiver_screen_shake_fallback = false
	attack_hitbox.damage = strike
	update_equipment_facing()
	if live_3d_visual:
		live_3d_visual.play_rising_slash(not _rise_from_air)
		live_3d_visual.sample_rising_slash(0.0, 0.0, 0.50)
	elif player_animation.sprite_frames.has_animation(&"Air_Double_Attack"):
		player_animation.play(&"Air_Double_Attack")


func _update_rising_slash(delta: float) -> void:
	var previous := attack_timer
	attack_timer += delta
	if previous < RISING_SLASH_LOAD and attack_timer >= RISING_SLASH_LOAD:
		velocity.y = -_rise_speed
		_rising_slash_ascent = true
		AudioManager.play_sfx(&"player_jump", -6.0, 0.05)
	attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	var progress := clampf(inverse_lerp(RISING_SLASH_CONTACT_START, RISING_SLASH_CONTACT_END, attack_timer), 0.0, 1.0)
	var load_phase := smoothstep(0.0, RISING_SLASH_LOAD, attack_timer)
	var flight := clampf(inverse_lerp(RISING_SLASH_LOAD, RISING_SLASH_DURATION, attack_timer), 0.0, 1.0)
	var recovery := smoothstep(RISING_SLASH_CONTACT_END, RISING_SLASH_DURATION, attack_timer)
	# The wrist and contact fan travel together from low in front to the crown.
	# The hand leads the tip slightly through the middle of the arc.
	var arc := smoothstep(0.0, 1.0, progress)
	var radians := deg_to_rad(lerpf(27.0, -92.0, arc) + 67.0 * recovery)
	if live_3d_visual:
		var blade := lerpf(45.0, -103.0, arc) + 79.0 * recovery
		live_3d_visual.sample_rising_slash(load_phase, flight, deg_to_rad(blade))
	var direction := Vector2(cos(radians) * last_direction, sin(radians))
	attack_hitbox.global_transform = Transform2D(direction.angle(), $CollisionShape2D.global_position + Vector2(14 * last_direction, -14))
	if not attack_active_started and attack_timer >= RISING_SLASH_CONTACT_START:
		attack_active_started = true
		attack_hitbox.enable()
		AudioManager.play_sfx(&"player_smash_swing", -6.0, 0.04)
	if not attack_active_finished and attack_timer >= RISING_SLASH_CONTACT_END:
		attack_active_finished = true
		attack_hitbox.disable()
	_retry_active_attack_overlaps()
	if attack_timer >= RISING_SLASH_DURATION:
		var follow := _aerial_buffer
		_finish_cancelled_attack()
		if not follow.is_zero_approx() and not is_on_floor() and not is_in_prototype_water() and not is_hurt:
			attack_cooldown_timer = 0.0
			var caught := _combo_sequence == _attack_sequence
			_begin_air_double_attack(follow)
			if caught and _is_forward_air():
				_rise_follow_sequence = _attack_sequence
			attack_collision_polygon.set_deferred("polygon", attack_collision_polygon.polygon)


func _finish_cancelled_attack() -> void:
	_finish_tip_swing()
	_clear_rising_slash()
	super._finish_cancelled_attack()


func _clear_rising_slash() -> void:
	if not _rising_slash_active:
		return
	_rising_slash_active = false
	_aerial_buffer = Vector2.ZERO
	if live_3d_visual:
		live_3d_visual.set_rising_slash_angle(NAN)


func _get_current_gravity() -> float:
	if _twin_followup == TwinFollowup.SPIKING:
		return 0.0 if attack_timer < air_attack_duration * SPIKE_WINDOW.y else super._get_current_gravity()
	if (_twin_cut and _twin_hits > 0) or (_rising_slash_active and attack_timer < RISING_SLASH_LOAD):
		return 0.0
	if _rising_slash_ascent and velocity.y < 0.0 and not is_in_prototype_water():
		return gravity
	return super._get_current_gravity()


func consume_air_jump() -> void:
	_rising_slash_ascent = false
	super.consume_air_jump()


func handle_wall_cling(delta: float) -> void:
	if not _rising_slash_ascent:
		super.handle_wall_cling(delta)


func _is_attack_movement_committed() -> bool:
	return not _rising_slash_active and super._is_attack_movement_committed()


func _can_process_jump_input(attack_requested_this_frame: bool) -> bool:
	return not _rising_slash_active and super._can_process_jump_input(attack_requested_this_frame)


func get_sword_sweep_state() -> Dictionary:
	if _twin_cut:
		var time := attack_timer / air_attack_duration
		var spike := _twin_followup == TwinFollowup.SPIKING
		var second := time >= 0.43
		var window: Vector2 = SPIKE_WINDOW if spike else TWIN_WINDOWS[int(second)]
		var lead := 0.025 if second and not spike else 0.07
		var phase := inverse_lerp(window.x - lead, window.y, time)
		return {"phase": phase, "radius": air_attack_hitbox_radius * _base_swing_reach, "arc": TWIN_ARC,
			"pose": attack_hitbox.global_transform, "reverse": (last_direction < 0) != spike,
			"added_reach": air_attack_hitbox_radius * (_base_swing_reach - 1.0), "style": 2 if spike else int(second)}
	if not _rising_slash_active:
		var sweep := super.get_sword_sweep_state()
		if not sweep.is_empty() and not current_attack_is_special:
			# The legacy smear used separate third-hit and air timings.
			# Lead by two source frames to include the approach to contact.
			if _is_forward_air() or (current_attack_uses_ground_combo and not current_attack_started_crouched):
				var frames: Vector2i = FORWARD_AIR_CONTACT if _is_forward_air() else GROUND_CONTACTS[ground_combo_step]
				var source := live_3d_visual.get_current_action_position() * ATTACK_SOURCE_FPS
				sweep.phase = inverse_lerp(float(frames.x - 2), float(frames.y + 1), source)
			if _is_overhead_sweep():
				sweep.style = 0
				sweep.arc = UP_AIR_SECTOR
			sweep["added_reach"] = sweep.radius * (_base_swing_reach - 1.0)
			sweep.radius *= _base_swing_reach
		return sweep
	var phase := inverse_lerp(RISING_SLASH_CONTACT_START, RISING_SLASH_CONTACT_END, attack_timer)
	return {"phase": phase, "radius": RISING_SLASH_REACH, "arc": RISING_SLASH_ARC,
		"pose": attack_hitbox.global_transform, "reverse": last_direction < 0, "style": 0}


func _process_one_way_drop_input(delta: float) -> void:
	if Input.is_action_pressed(&"move_down") and Input.is_action_just_pressed(&"SpecialAttack") \
			and not is_in_prototype_water():
		_one_way_down_tap_timer = 0.0
		return
	super._process_one_way_drop_input(delta)


func _begin_shield_plant() -> void:
	_begin_skill_combo_weave_cast()
	if current_gloves and current_gloves.has_method("cancel_for_committed_attack"):
		current_gloves.call("cancel_for_committed_attack")
	_shield_plant_facing = last_direction
	_shield_plant_left = SHIELD_PLANT_WINDOW
	_shield_plant_capacity = maxi(1, roundi(player_stats.attack_damage * (1.0 + _weave_bonus(Weaves.REINFORCED_THREAD))))
	_shield_plant_phase = ShieldPlantPhase.BRACING
	attack_cooldown_timer = player_stats.attack_cooldown / maxf(0.1, get_momentum_attack_speed_multiplier())
	_set_shield_plant_pose(&"Shield_Plant", false)
	_shield_plant_glow = Line2D.new()
	_shield_plant_glow.name = "ShieldPlantCharge"
	_shield_plant_glow.z_index = 2
	_shield_plant_glow.position = Vector2(30.0 * _shield_plant_facing, -46.0)
	_shield_plant_glow.scale.x = _shield_plant_facing
	_shield_plant_glow.points = PackedVector2Array([Vector2(0, -22), Vector2(12, -17), Vector2(17, -7), Vector2(17, 7), Vector2(12, 17), Vector2(0, 22)])
	_shield_plant_glow.width = 3.0
	_shield_plant_glow.antialiased = true
	_shield_plant_glow.default_color = Color(1.0, 0.83, 0.46, 0.68)
	add_child(_shield_plant_glow)


func _try_shield_plant_block(damage: DamageData) -> DamageData:
	if _shield_plant_phase != ShieldPlantPhase.BRACING or damage.amount <= 0 or damage.is_damage_over_time():
		return damage
	var from_x := damage.hit_position.x - global_position.x
	if damage.is_melee and is_instance_valid(damage.source) and damage.source is Node2D:
		from_x = damage.source.global_position.x - global_position.x
	elif not damage.is_melee and absf(damage.knockback.x) > 1.0:
		# Crossing projectiles use their travel direction, even after the shooter moves.
		from_x = -damage.knockback.x
	if from_x * _shield_plant_facing <= 0.0:
		return damage
	var blocked := damage.duplicate_for_hit(damage.source, damage.hit_position)
	blocked.amount = 0
	_shield_plant_charge = mini(damage.amount, _shield_plant_capacity)
	if _shield_plant_charge == _shield_plant_capacity:
		_release_shield_plant()
	else:
		_shield_plant_phase = ShieldPlantPhase.CHARGED
		is_attacking = false
		attack_active_finished = true
		_shield_plant_glow.width = 4.0
		_shield_plant_glow.default_color = Color("ffcf73")
	AudioManager.play_sfx(&"player_smash_impact", -10.0, 0.05)
	CombatFeedback.hit_pause(self, 0.025)
	return blocked


func _release_shield_plant() -> void:
	_shield_plant_phase = ShieldPlantPhase.RELEASING
	_attack_sequence += 1
	if is_instance_valid(_shield_plant_glow):
		_shield_plant_glow.width = 5.0
		_shield_plant_glow.default_color = Color("ffe8b1")
	_set_shield_plant_pose(&"Shield_Plant_Release", true)
	AudioManager.play_sfx(&"player_smash_swing", -5.0, 0.04)


func _set_shield_plant_pose(pose: StringName, releasing: bool) -> void:
	last_direction = _shield_plant_facing
	velocity.x = 0.0
	is_attacking = true
	current_attack_is_special = releasing
	current_attack_is_spin = false
	attack_timer = 0.0
	attack_active_started = false
	attack_active_finished = false
	_stance_transition_anim = &""
	if player_animation.sprite_frames.has_animation(&"Crouch_Block_Idle"):
		player_animation.play(&"Crouch_Block_Idle")
	current_body_anim = String(pose)
	update_equipment_facing()
	if live_3d_visual:
		live_3d_visual.play_shield_plant_pose(releasing)


func update_animations(dir: float) -> void:
	if _rising_slash_active or _shield_plant_phase == ShieldPlantPhase.BRACING or _shield_plant_phase == ShieldPlantPhase.RELEASING:
		return
	super.update_animations(dir)


func update_combat_timers(delta: float) -> void:
	if _rising_slash_active:
		_update_rising_slash(delta)
		return
	if _shield_plant_phase == ShieldPlantPhase.INACTIVE:
		super.update_combat_timers(delta)
		return
	if _shield_plant_phase == ShieldPlantPhase.CHARGED:
		super.update_combat_timers(delta)
	if _shield_plant_phase != ShieldPlantPhase.RELEASING:
		_shield_plant_left -= delta
		if _shield_plant_left <= 0.0:
			if _shield_plant_charge > 0:
				_release_shield_plant()
			else:
				_clear_shield_plant()
		return
	attack_timer += delta
	if live_3d_visual:
		live_3d_visual.set_shield_plant_thrust(attack_timer / SHIELD_PLANT_RELEASE_END)
	if not attack_active_started and attack_timer >= SHIELD_PLANT_IMPACT:
		attack_active_started = true
		_emit_shield_plant_blast()
	attack_active_finished = attack_timer >= SHIELD_PLANT_ARMOR_END
	if attack_timer >= SHIELD_PLANT_RELEASE_END:
		_clear_shield_plant()


func _clear_shield_plant() -> void:
	if _shield_plant_phase == ShieldPlantPhase.BRACING or _shield_plant_phase == ShieldPlantPhase.RELEASING:
		is_attacking = false
		current_attack_is_special = false
	if is_instance_valid(_shield_plant_glow):
		_shield_plant_glow.queue_free()
	_shield_plant_glow = null
	if live_3d_visual:
		live_3d_visual.set_shield_plant_thrust(-1.0)
	_shield_plant_phase = ShieldPlantPhase.INACTIVE
	_shield_plant_charge = 0
	_shield_plant_left = 0.0


func _emit_shield_plant_blast() -> void:
	var strength := float(_shield_plant_charge) / _shield_plant_capacity
	var reach := lerpf(105.0, 225.0, strength)
	var half_width := lerpf(40.0, 94.0, strength)
	var origin := global_position + Vector2(20.0 * _shield_plant_facing, -50.0)
	var points := PackedVector2Array([
		Vector2(0.0, -26.0), Vector2(reach * 0.73, -half_width), Vector2(reach, -half_width * 0.58),
		Vector2(reach, half_width * 0.58), Vector2(reach * 0.73, half_width), Vector2(0.0, 26.0),
	])
	var blast_transform := Transform2D(Vector2(_shield_plant_facing, 0.0), Vector2.DOWN, origin)
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = blast_transform
	query.collision_mask = attack_hitbox.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var struck := {}
	for result in get_world_2d().direct_space_state.intersect_shape(query, 128):
		var hurtbox := result.collider as HurtboxComponent
		if not hurtbox or not is_instance_valid(hurtbox.hurtbox_owner):
			continue
		var enemy := hurtbox.hurtbox_owner
		if not enemy.is_in_group(&"enemies") or struck.has(enemy):
			continue
		struck[enemy] = true
		var damage := DamageData.new()
		damage.source = self
		damage.hit_position = _get_hurtbox_feedback_position(hurtbox)
		damage.amount = _shield_plant_charge
		damage.is_secondary = true
		damage.set_meta(&"shield_plant_skill", true)
		damage.hit_pause = 0.0
		damage.use_receiver_screen_shake_fallback = false
		damage.suppress_knockback = enemy is ProtoWeaver or enemy.is_in_group(&"bosses")
		if not damage.suppress_knockback:
			damage.knockback = Vector2(510.0 * _shield_plant_facing, -105.0)
			damage.hitstun = 0.24
		hurtbox.receive_hit(damage)
	_show_shield_plant_blast(blast_transform, points)
	AudioManager.play_sfx(&"player_smash_impact", -6.0, 0.08)
	CombatFeedback.screen_shake(self, lerpf(1.0, 2.8, strength), 0.10)


func _show_shield_plant_blast(pose: Transform2D, points: PackedVector2Array) -> void:
	if is_instance_valid(_shield_plant_glow):
		_shield_plant_glow.hide()
	var blast := Polygon2D.new()
	blast.name = "ShieldPlantBlast"
	blast.top_level = true
	blast.z_index = 3
	blast.transform = pose
	blast.polygon = points
	blast.color = Color(1.0, 0.69, 0.29, 0.24)
	add_child(blast, true)
	blast.reset_physics_interpolation()
	var wave := Line2D.new()
	wave.points = points.slice(1, 5)
	wave.width = 7.0
	wave.antialiased = true
	wave.default_color = Color("ffe6a6")
	wave.scale.x = 0.18
	blast.add_child(wave)
	var fade := blast.create_tween().set_parallel(true)
	fade.tween_property(wave, "scale:x", 1.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_property(blast, "modulate:a", 0.0, 0.28)
	fade.chain().tween_callback(blast.queue_free)


func _on_damaged(damage: DamageData) -> void:
	if not _last_incoming_hit_blocked and damage.amount > 0:
		_drop_chain()
	if not is_attacking or not current_attack_is_special or attack_active_finished \
			or _skill_armor_spent_sequence == _attack_sequence or _last_incoming_hit_blocked \
			or health_component.current_health <= 0:
		_finish_tip_swing()
		_clear_rising_slash()
		_rising_slash_ascent = false
		if _shield_plant_phase in [ShieldPlantPhase.BRACING, ShieldPlantPhase.RELEASING]:
			_clear_shield_plant()
		super._on_damaged(damage)
		if is_hurt:
			_clear_running_stitch()
		return
	_skill_armor_spent_sequence = _attack_sequence
	_lose_momentum_from_damage(damage)
	AudioManager.play_sfx(&"player_damage")
	if hit_flash:
		hit_flash.flash(Color(1.0, 0.35, 0.35, 1.0), 0.08)
	CombatFeedback.hit_pause(self, minf(damage.hit_pause, 0.035))


func _on_died(damage: DamageData) -> void:
	_end_cut()
	_drop_chain()
	_finish_tip_swing()
	_clear_rising_slash()
	_rising_slash_ascent = false
	_clear_shield_plant()
	_clear_echo_strikes()
	_reset_skill_combo_weaves()
	super._on_died(damage)


func _get_current_attack_profile() -> Dictionary:
	var profile := super._get_current_attack_profile()
	if not current_attack_uses_ground_combo:
		return profile
	profile = profile.duplicate()
	profile[&"damage"] = GROUND_COMBO_FINISHER_DAMAGE if ground_combo_step == 2 else ATTACK_PROFILE_BASE_DAMAGE
	return profile


func _begin_ground_combo_attack(family: StringName, visual_mode_override: StringName = &"") -> void:
	if _running_stitch_cast and _running_stitch_step >= 0:
		ground_combo_step = _running_stitch_step
		ground_combo_family = family
		ground_combo_reset_timer = ground_combo_reset_window
	_clear_running_stitch()
	_begin_tip_swing()
	_attack_sequence += 1
	var previous_swing_landed := _ground_swing_landed
	_ground_swing_landed = false
	_attack_phase_times = Vector3.ZERO
	super._begin_ground_combo_attack(family, visual_mode_override)
	_apply_base_swing_reach()
	if live_3d_visual:
		var clip_start := live_3d_visual.get_current_action_position()
		var clip_length := live_3d_visual.get_ground_combo_segment_duration(ground_combo_step, current_attack_started_crouched)
		_echo_clip_range = Vector2(clip_start, clip_start + clip_length)
	if ground_combo_step == 0 or current_attack_started_crouched:
		_consecutive_combo_hits = 0
	elif previous_swing_landed and _consecutive_combo_hits == ground_combo_step - 1:
		_consecutive_combo_hits += 1
	else:
		_consecutive_combo_hits = 0
	var acceleration := _weave_bonus(Weaves.ACCELERANDO) * _consecutive_combo_hits
	if not live_3d_visual or (current_attack_started_crouched and is_zero_approx(acceleration) and not weave_ranks.has(Weaves.SWIFT_FORM)):
		return
	var source_length := live_3d_visual.get_ground_combo_segment_duration(ground_combo_step, current_attack_started_crouched)
	var source_rate := _uncapped_attack_speed() * (1.0 + acceleration)
	source_rate *= ground_combo_playback_speed * live_3d_visual.base_playback_speed
	ground_combo_attack_duration = _set_attack_phases(
		_get_ground_combo_strike_frames(), source_length, source_rate,
		MIN_GROUND_COMBO_SEGMENT_TIME, ground_combo_attack_duration,
		Vector3.ZERO if current_attack_started_crouched else GROUND_PHASES[ground_combo_step]
	)


func _begin_air_double_attack(direction: Vector2, water_step := 0) -> void:
	_begin_tip_swing()
	_attack_sequence += 1
	_attack_phase_times = Vector3.ZERO
	if direction.y < -0.55 and not is_in_prototype_water():
		direction = Vector2.UP
	# Horizontal aim with the movement stick released is neutral. Steering
	# keeps the existing advancing cut, and vertical aim keeps up air / pogo.
	_twin_cut = live_3d_visual != null and not is_in_prototype_water() and absf(direction.y) <= 0.55 \
			and absf(Input.get_axis("move_left", "move_right")) < 0.25
	_twin_hits = 0
	_twin_followup = TwinFollowup.NONE
	super._begin_air_double_attack(direction, water_step)
	if _twin_cut:
		attack_collision_polygon.polygon = _build_attack_sector_polygon(TWIN_ARC, air_attack_hitbox_radius)
		air_attack_duration = maxf(0.28, TWIN_DURATION * (1.0 - _weave_bonus(Weaves.SWIFT_FORM))
				/ maxf(0.1, get_momentum_attack_speed_multiplier()))
		live_3d_visual.sample_twin_cut(0.0)
	if _is_overhead_sweep():
		attack_collision_polygon.polygon = _build_attack_sector_polygon(UP_AIR_SECTOR, air_attack_hitbox_radius)
		_point_overhead_sweep()
	_apply_base_swing_reach()
	if live_3d_visual:
		var clip_start := live_3d_visual.get_current_action_position()
		_echo_clip_range = Vector2(clip_start, clip_start + live_3d_visual.get_current_action_remaining_duration())
	if _twin_cut or not live_3d_visual or air_attack_duration <= 0.0:
		return
	var forward_air := _is_forward_air()
	if not forward_air and not weave_ranks.has(Weaves.SWIFT_FORM):
		return
	var source_length := live_3d_visual.get_current_action_remaining_duration()
	air_attack_duration = _set_attack_phases(
		[_get_air_attack_active_frames()], source_length, source_length / air_attack_duration, 0.0, air_attack_duration,
		FORWARD_AIR_PHASES if forward_air else Vector3.ZERO
	)


func _base_attack_reach_multiplier() -> float:
	return 1.0 + _weave_bonus(Weaves.LONG_EDGE)


func _apply_base_swing_reach() -> void:
	# Snapshot the range for the whole swing, including its trail and any Echo Strike.
	_base_swing_reach = _base_attack_reach_multiplier()
	if _base_swing_reach > 1.0:
		var stretch := Transform2D.IDENTITY.scaled(Vector2.ONE * _base_swing_reach)
		attack_collision_polygon.polygon = stretch * attack_collision_polygon.polygon


func _set_attack_phases(
	hit_windows: Array[Vector2i], source_length: float, requested_rate: float,
	minimum_duration: float, default_duration: float, budget: Vector3
) -> float:
	var start := live_3d_visual.get_current_action_position()
	var end := start + source_length
	var hit_start := end
	var hit_end := start
	for window in hit_windows:
		if window.x >= 0:
			hit_start = minf(hit_start, maxf(start, window.x / ATTACK_SOURCE_FPS))
			hit_end = maxf(hit_end, minf(end, (window.y + 1) / ATTACK_SOURCE_FPS))
	if hit_end <= hit_start:
		return default_duration
	_attack_pose_bounds = Vector4(start, hit_start, hit_end, end)
	var times := Vector3(hit_start - start, hit_end - hit_start, end - hit_end)
	if budget != Vector3.ZERO:
		# Preserve the scene's playback tuning and attack-speed weaves. Slow
		# across contact and compress the long turns between the authored cuts.
		var base_rate := CHAMBER_AIR_RATE if current_attack_uses_air_double else CHAMBER_GROUND_RATE
		times = budget * base_rate
	var scale := 1.0 - _weave_bonus(Weaves.SWIFT_FORM)
	times *= Vector3(scale, 1.0, scale)
	var rate := minf(requested_rate, times.y / MIN_ATTACK_HIT_TIME)
	if minimum_duration > 0.0:
		rate = minf(rate, (times.x + times.y + times.z) / minimum_duration)
	times /= maxf(rate, 0.01)
	_attack_phase_times = Vector3(times.x, times.x + times.y, times.x + times.y + times.z)
	live_3d_visual.sample_attack_pose(start)
	return _attack_phase_times.z


func _sample_attack_phases() -> void:
	var times := _attack_phase_times
	if times.z <= 0.0:
		return
	var bounds := _attack_pose_bounds
	var position: float
	if attack_timer < times.x:
		position = remap(attack_timer, 0.0, times.x, bounds.x, bounds.y)
	elif attack_timer < times.y:
		position = remap(attack_timer, times.x, times.y, bounds.y, bounds.z)
	elif attack_timer < times.z:
		position = remap(attack_timer, times.y, times.z, bounds.z, bounds.w)
	else:
		position = bounds.w
	live_3d_visual.sample_attack_pose(position)


func _get_ground_combo_strike_frames() -> Array[Vector2i]:
	if live_3d_visual and current_attack_uses_ground_combo and not current_attack_started_crouched:
		return [GROUND_CONTACTS[ground_combo_step], Vector2i(-1, -1)]
	return super._get_ground_combo_strike_frames()


func _update_ground_combo_attack() -> void:
	_sample_attack_phases()
	if (weave_ranks.has(Weaves.UNBROKEN_CHAIN) and ground_combo_step == 2 and _ground_swing_landed
		and ground_combo_queued and ground_combo_queued_family != &"" and not current_attack_started_crouched
		and is_on_floor() and not is_dead and not is_hurt and attack_timer >= MIN_FINISHER_QUEUE_TIME
		and _has_passed_attack_strike_frames(_get_ground_combo_strike_frames())):
		var family := ground_combo_queued_family
		var mode := ground_attack_visual_mode
		_finish_ground_combo_attack()
		attack_cooldown_timer = 0.0
		_begin_ground_combo_attack(family, mode)
		return
	super._update_ground_combo_attack()
	if current_attack_uses_ground_combo and ground_combo_step == 2 and weave_ranks.has(Weaves.BLADE_WAVE):
		if _blade_wave_armed and not attack_hitbox.active:
			_release_blade_wave()
			_finish_tip_swing()
		elif attack_hitbox.active:
			_blade_wave_armed = true


func _finish_ground_combo_attack() -> void:
	var step := ground_combo_step
	var can_save := weave_ranks.has(Weaves.RUNNING_STITCH) and step in [0, 1] \
		and _ground_swing_landed and not current_attack_started_crouched
	_release_blade_wave()
	_finish_tip_swing()
	super._finish_ground_combo_attack()
	if can_save and not is_attacking:
		_running_stitch_step = step
		_running_stitch_left = maxf(0.0, attack_cooldown_timer) + ground_combo_reset_window
		_running_stitch_cast = false


func _begin_skill_combo_weave_cast() -> void:
	_follow_the_thread_bonus = _weave_bonus(Weaves.FOLLOW_THE_THREAD) if _follow_the_thread_ready else 0.0
	_follow_the_thread_ready = false
	if _running_stitch_cast:
		_clear_running_stitch()
	elif _running_stitch_step >= 0:
		_running_stitch_cast = true
		_running_stitch_left = Weaves.RUNNING_STITCH_WINDOW


func _update_running_stitch(delta: float) -> void:
	if _running_stitch_step < 0:
		return
	if _running_stitch_cast and ((is_attacking and current_attack_is_special)
			or _shield_plant_phase != ShieldPlantPhase.INACTIVE):
		return
	_running_stitch_left -= delta
	if _running_stitch_left <= 0.0:
		_clear_running_stitch()


func _clear_running_stitch() -> void:
	_running_stitch_step = -1
	_running_stitch_left = 0.0
	_running_stitch_cast = false


func _reset_skill_combo_weaves() -> void:
	_set_stitch_ready = false
	_set_stitch_attack = -1
	_follow_the_thread_ready = false
	_follow_the_thread_bonus = 0.0
	_clear_running_stitch()
	_clear_backstitch_mark()


func _is_overhead_sweep() -> bool:
	return current_attack_uses_air_double and attack_direction.y < -0.55 and water_combo_step < 0 and live_3d_visual != null


func _is_attack_in_dash_cancel_window() -> bool:
	# The inherited single-window check reads forward air's source frames.
	if _twin_cut:
		return air_attack_active_strike < 0
	return super._is_attack_in_dash_cancel_window()


func _is_forward_air() -> bool:
	return current_attack_uses_air_double and not _twin_cut and water_combo_step < 0 \
			and absf(attack_direction.y) <= 0.55 and live_3d_visual != null


func _get_air_attack_active_frames() -> Vector2i:
	if _is_forward_air():
		return FORWARD_AIR_CONTACT
	if _is_overhead_sweep():
		return Vector2i(1, 7)
	return super._get_air_attack_active_frames()


func _point_overhead_sweep() -> void:
	# Sweep from the front shoulder to the back. Only the band around the blade
	# deals damage. A single activation prevents multiple hits at the apex.
	var phase := clampf((live_3d_visual.get_current_action_position() * 30.0 - 1.0) / 6.0, 0.0, 1.0)
	live_3d_visual.set_rising_slash_angle(-PI * phase)
	var arc := PI - deg_to_rad(UP_AIR_SECTOR)
	attack_hitbox.global_rotation = -PI * 0.5 + last_direction * (0.5 - phase) * arc


func _update_twin_cut() -> void:
	if is_in_prototype_water() or is_on_floor():
		_finish_air_double_attack()
		return
	var phase := clampf(attack_timer / air_attack_duration, 0.0, 1.0)
	if _twin_followup == TwinFollowup.SPIKING:
		_update_sword_spike(phase)
		return
	live_3d_visual.sample_twin_cut(phase)
	var strike := -1
	for i in TWIN_WINDOWS.size():
		var window: Vector2 = TWIN_WINDOWS[i]
		if phase >= window.x and phase < window.y:
			strike = i
	if strike != air_attack_active_strike:
		attack_hitbox.disable()
		air_attack_active_strike = strike
		if strike >= 0:
			var hit := _build_attack_damage()
			hit.amount = maxi(1, roundi(hit.amount * 0.62))
			hit.hit_pause = 0.018
			attack_hitbox.damage = hit
			attack_hitbox.enable()
			_play_double_attack_strike_audio(strike)
			_play_flow_vfx_attack_swing(attack_direction, TWIN_ARC, strike)
	_retry_active_attack_overlaps()
	# Wait until after the return cut. Do not spend or start a skill in
	# the physics overlap callback, or if the return cut missed.
	if _twin_hits == TWIN_BOTH_HITS and phase >= TWIN_WINDOWS[1].y and not is_hurt and not is_dead:
		if _twin_followup == TwinFollowup.OVERHEAD:
			_begin_sword_spike()
			return
		if _twin_followup == TwinFollowup.RELAUNCH and spend_action_points(neutral_special_action_point_cost):
			_finish_cancelled_attack()
			_begin_rising_slash()
			return
	# Only a confirmed pair needs the extra three ticks of overhead hold
	# to choose a follow-up. Retain the original recovery on a miss.
	if phase >= 1.0 or (_twin_hits != TWIN_BOTH_HITS and phase >= 21.0 / 24.0):
		_finish_air_double_attack()


func _begin_sword_spike() -> void:
	_twin_followup = TwinFollowup.SPIKING
	attack_timer = 0.0
	air_attack_duration = SPIKE_DURATION * air_attack_duration / TWIN_DURATION
	live_3d_visual.sample_sword_spike(0.0)
	AudioManager.play_sfx(&"player_smash_swing", -7.0, 0.04)


func _sync_attack_hitbox_to_anchor() -> void:
	super._sync_attack_hitbox_to_anchor()
	if not _twin_cut or air_attack_duration <= 0.0:
		return
	# Follow the extended blade from the shoulder. The two rises and
	# descending cut have different paths, mirrored about the facing.
	var time := attack_timer / air_attack_duration
	var angle := lerpf(0.40, -1.25, smoothstep(0.055, 0.30, time))
	if _twin_followup == TwinFollowup.SPIKING:
		angle = lerpf(-1.65, 1.00, smoothstep(0.18, 0.68, time))
	elif time >= 0.43:
		angle = lerpf(1.38, -1.47, smoothstep(0.55, 0.80, time))
	attack_hitbox.global_position = global_position + Vector2.UP * 58.0
	attack_hitbox.global_rotation = attack_direction.angle() + last_direction * angle


func _update_sword_spike(phase: float) -> void:
	live_3d_visual.sample_sword_spike(phase)
	if phase >= SPIKE_WINDOW.x and phase < SPIKE_WINDOW.y:
		if air_attack_active_strike < 0:
			air_attack_active_strike = 2
			var hit := _build_attack_damage()
			hit.hit_pause = 0.05
			hit.screen_shake_strength = 3.0
			attack_hitbox.damage = hit
			attack_hitbox.enable()
			_play_flow_vfx_attack_swing(attack_direction, TWIN_ARC, air_attack_active_strike)
		_retry_active_attack_overlaps()
	elif air_attack_active_strike >= 0:
		attack_hitbox.disable()
		air_attack_active_strike = -1
	if phase >= 1.0:
		_finish_air_double_attack()


func _clear_twin_cut() -> void:
	if _twin_cut:
		_twin_cut = false
		_twin_hits = 0
		_twin_followup = TwinFollowup.NONE
		live_3d_visual.sample_sword_spike(-1.0)
		live_3d_visual.sample_twin_cut(-1.0)


func _update_air_double_attack() -> void:
	if _twin_cut:
		_update_twin_cut()
		return
	_sample_attack_phases()
	if _is_overhead_sweep():
		_point_overhead_sweep()
	super._update_air_double_attack()


func _cancel_air_double_attack() -> void:
	_clear_twin_cut()
	if _is_overhead_sweep():
		live_3d_visual.set_rising_slash_angle(NAN)
	super._cancel_air_double_attack()


func _finish_air_double_attack() -> void:
	_clear_twin_cut()
	if _is_overhead_sweep():
		live_3d_visual.set_rising_slash_angle(NAN)
	_finish_tip_swing()
	super._finish_air_double_attack()


func _begin_tip_swing() -> void:
	_finish_tip_swing()
	_tip_swing_open = weave_ranks.has(Weaves.TIPPER) or weave_ranks.has(Weaves.DRAWN_EDGE) or weave_ranks.has(Weaves.BLADE_WAVE)
	_tip_swing_landed = false


func _finish_tip_swing() -> void:
	if not _tip_swing_open:
		return
	_tip_swing_open = false
	if weave_ranks.has(Weaves.DRAWN_EDGE) and _tip_swing_landed:
		_tip_chain = mini(_tip_chain + 1, Weaves.DRAWN_EDGE_MAX_STACKS)
	else:
		_tip_chain = 0
	_blade_wave_armed = false
	_blade_wave_targets.clear()


func _tip_damage_bonus() -> float:
	return _weave_bonus(Weaves.TIPPER) + _tip_chain * _weave_bonus(Weaves.DRAWN_EDGE)


func _apply_tip_damage(damage: DamageData) -> DamageData:
	var tipped := damage.duplicate_for_hit(damage.source, damage.hit_position)
	tipped.amount = roundi(damage.amount * (1.0 + _tip_damage_bonus()))
	return tipped


func _release_blade_wave() -> void:
	if not _blade_wave_armed:
		return
	_blade_wave_armed = false
	var facing := Vector2(float(last_direction), 0.0)
	var origin := global_position + facing * ground_combo_forward_hitbox_radius * _base_swing_reach + Vector2(0, -45)
	const WAVE_TRAVEL := 185.0
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -45), origin + facing * WAVE_TRAVEL, collision_mask, [get_rid()])
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	var travel := WAVE_TRAVEL
	if not wall.is_empty():
		travel = clampf((Vector2(wall.position) - origin).dot(facing), 0.0, travel)
	if travel <= 1.0:
		return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(travel, 82.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, origin + facing * travel * 0.5)
	query.collision_mask = attack_hitbox.collision_mask
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var targets: Array[Dictionary] = []
	for result in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var hurtbox := result.collider as HurtboxComponent
		if not hurtbox or not is_instance_valid(hurtbox.hurtbox_owner):
			continue
		var owner := hurtbox.hurtbox_owner
		if not owner.is_in_group(&"enemies") or _blade_wave_targets.has(owner.get_instance_id()):
			continue
		var point := _get_hurtbox_feedback_position(hurtbox)
		targets.append({"hurtbox": hurtbox, "point": point, "distance": clampf((point - origin).dot(facing), 0.0, travel)})
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	for target in targets:
		var hit := DamageData.new()
		hit.source = self
		hit.hit_position = target.point
		hit.amount = maxi(1, roundi(attack_hitbox.damage.amount * (1.0 + _weave_bonus(Weaves.REINFORCED_THREAD)) * _weave_bonus(Weaves.BLADE_WAVE)))
		hit.is_secondary = true
		hit.hit_pause = 0.0
		hit.use_receiver_screen_shake_fallback = false
		var tip: bool = target.distance >= WAVE_TRAVEL * Weaves.TIP_START
		if tip:
			hit = _apply_tip_damage(hit)
		if _roll_crit_effect(minf(1.0, _crit_chance())):
			hit.is_critical = true
			hit.amount = roundi(hit.amount * _crit_damage_multiplier())
		if target.hurtbox.receive_hit(hit):
			_tip_swing_landed = _tip_swing_landed or tip
			travel = target.distance
			break
	_show_blade_wave(origin, facing * travel)


func _show_blade_wave(origin: Vector2, travel: Vector2) -> void:
	var wave := Line2D.new()
	wave.name = "BladeWave"
	wave.top_level = true
	wave.z_index = 25
	wave.position = origin
	wave.width = 5.0
	wave.default_color = Color("ffe5ae")
	wave.antialiased = true
	var facing := float(last_direction)
	wave.points = PackedVector2Array([Vector2(-12 * facing, -35), Vector2(6 * facing, -20), Vector2(13 * facing, 0), Vector2(6 * facing, 20), Vector2(-12 * facing, 35)])
	add_child(wave, true)
	wave.reset_physics_interpolation()
	var flight := wave.create_tween().set_parallel(true)
	flight.tween_property(wave, "global_position", origin + travel, 0.12)
	flight.tween_property(wave, "modulate:a", 0.0, 0.18)
	flight.chain().tween_callback(wave.queue_free)


func _record_mending_attack(damage: DamageData) -> void:
	if not weave_ranks.has(Weaves.MENDING_STITCH) or is_dead or not is_attacking:
		return
	if (not damage.is_melee and not _resolving_grapple_hit) or _attack_sequence == _last_mending_attack:
		return
	_last_mending_attack = _attack_sequence
	if mending_cooldown_left > 0.0:
		return
	mending_attacks += 1
	if mending_attacks == Weaves.MENDING_ATTACKS:
		mending_attacks = 0
		mending_cooldown_left = Weaves.MENDING_COOLDOWN
		health_component.heal(_mending_heal_amount())


func get_momentum_attack_speed_multiplier() -> float:
	return minf(_uncapped_attack_speed(), _attack_speed_cap())


func _uncapped_attack_speed() -> float:
	return super.get_momentum_attack_speed_multiplier() * (1.0 + _attack_speed_weave_bonus())


func _attack_speed_weave_bonus() -> float:
	var bonus := _weave_bonus(Weaves.QUICK_STITCH)
	if gathering_tempo_left > 0.0:
		bonus += _weave_bonus(Weaves.GATHERING_TEMPO)
	return bonus


func _attack_speed_cap() -> float:
	if not live_3d_visual or is_inf(_shortest_ground_segment):
		return FALLBACK_ATTACK_SPEED_CAP
	# Follow-up presses must arrive before each standing combo segment ends.
	var base_rate := ground_combo_playback_speed * live_3d_visual.base_playback_speed
	return maxf(1.0, _shortest_ground_segment / (base_rate * MIN_GROUND_COMBO_SEGMENT_TIME))


func _crit_chance() -> float:
	var chance := BASE_CRIT_CHANCE + _weave_bonus(Weaves.KEEN_STITCH) + _weave_bonus(Weaves.PERFECT_SEVERANCE)
	if chance < 1.0:
		return minf(1.0, chance + _certain_cut_bonus)
	return minf(chance, 2.0 if weave_ranks.has(Weaves.PERFECT_SEVERANCE) else 1.0)


func _crit_damage_multiplier() -> float:
	return minf(BASE_CRIT_DAMAGE + _weave_bonus(Weaves.SEVERING_EDGE), Weaves.CRIT_DAMAGE_CAP)


func modify_accepted_health_hit(damage: DamageData, receiver: Node) -> DamageData:
	if not receiver or not receiver.is_in_group(&"enemies"):
		return damage
	if weave_ranks.has(Weaves.OPEN_SKY) and not is_dead and not is_on_floor() and not is_in_prototype_water():
		restore_air_jump()
	if damage.is_secondary:
		if damage.has_meta(&"shield_plant_skill"):
			return _apply_shield_combo_weave_hit(damage, receiver)
		return damage
	if weave_ranks.has(Weaves.BOB_AND_WEAVE):
		_bob_and_weave_left = Weaves.BOB_AND_WEAVE_DURATION
	_record_mending_attack(damage)
	var hit := damage
	var skill_hit := is_attacking and current_attack_is_special and damage.is_melee
	var first_skill_hit := skill_hit and _register_skill_first_hit(receiver)
	if skill_hit:
		hit = _apply_skill_weave_damage(damage, receiver.get_instance_id())
	var base_hit := is_attacking and not current_attack_is_special and (damage.is_melee or _resolving_grapple_hit)
	var finisher_hit := base_hit and current_attack_uses_ground_combo and ground_combo_step == 2 \
		and not current_attack_started_crouched and attack_hitbox.active and damage.is_melee
	if base_hit:
		if current_attack_uses_ground_combo and attack_hitbox.active:
			_ground_swing_landed = true
		hit = _apply_base_attack_weaves(damage, receiver)
		if _tip_swing_open and damage.is_melee and attack_hitbox.active and not _resolving_grapple_hit:
			_blade_wave_targets[receiver.get_instance_id()] = true
			var outer_reach := attack_collision_polygon.polygon[1].length()
			if attack_hitbox.global_position.distance_to(hit.hit_position) >= outer_reach * Weaves.TIP_START:
				_tip_swing_landed = true
				hit = _apply_tip_damage(hit)
	hit = _apply_crit_weaves(hit, receiver)
	if first_skill_hit:
		_mark_backstitch_target(receiver, hit.amount)
	if skill_hit:
		_apply_skill_followups(hit, receiver, first_skill_hit)
	if finisher_hit:
		_follow_the_thread_ready = weave_ranks.has(Weaves.FOLLOW_THE_THREAD)
		hit = _consume_backstitch(hit, receiver)
	if weave_ranks.has(Weaves.DRAW_BLOOD):
		_record_bleed_attack(receiver)
	if weave_ranks.has(Weaves.VENOM_THREAD) and not is_dead:
		_poison.try_apply(_get_living_skill_target(receiver), _weave_bonus(Weaves.VENOM_THREAD))
	return hit


func _record_bleed_attack(receiver: Node) -> void:
	var id := receiver.get_instance_id()
	var target: BleedTarget = _bleed_targets.get(id)
	if not target:
		var hurtbox := _get_living_skill_target(receiver)
		if not hurtbox:
			return
		target = BleedTarget.new()
		target.hurtbox = hurtbox
		_bleed_targets[id] = target
	if target.last_attack == _attack_sequence:
		return
	target.last_attack = _attack_sequence
	var chance := _weave_bonus(Weaves.DRAW_BLOOD)
	if chance < 1.0 and _bleed_rng.randf() >= chance:
		return

	var stack := BleedStack.new()
	stack.next_tick = target.tick_clock + 1.0
	stack.ticks_left = Weaves.BLEED_BASE_TICKS + int(_weave_bonus(Weaves.LINGERING_CUT))
	target.stacks.append(stack)
	target.pending_ticks += stack.ticks_left


func _update_bleed(delta: float) -> void:
	if is_dead:
		_bleed_targets.clear()
		return
	var open_wound := _weave_bonus(Weaves.OPEN_WOUND)
	var can_execute := weave_ranks.has(Weaves.BLOOD_DEBT)
	for id: int in _bleed_targets.keys():
		var target := _bleed_targets[id]
		if not is_instance_valid(target.hurtbox) or not target.hurtbox.is_inside_tree():
			_bleed_targets.erase(id)
			continue
		var health := target.hurtbox.health_component
		if not is_instance_valid(health) or health.is_dead:
			_bleed_targets.erase(id)
			continue
		if target.pending_ticks == 0:
			continue

		var hp_units := Weaves.BLEED_DAMAGE_UNITS_PER_HP
		@warning_ignore("integer_division")
		var units_per_tick := maxi(health.max_health, hp_units / Weaves.BLEED_BASE_TICKS)
		var pending_damage := target.pending_ticks * units_per_tick + target.damage_units
		if can_execute and pending_damage >= health.current_health * hp_units:
			_bleed_targets.erase(id)
			_deal_bleed_damage(target.hurtbox, health.current_health)
			continue

		@warning_ignore("integer_division")
		var tier := target.stacks.size() / Weaves.OPEN_WOUND_STACKS_PER_TIER
		var ticks := _advance_bleed_ticks(target, delta * (1.0 + tier * open_wound))
		target.damage_units += ticks * units_per_tick
		@warning_ignore("integer_division")
		var amount := target.damage_units / hp_units
		if amount > 0:
			target.damage_units %= hp_units
			_deal_bleed_damage(target.hurtbox, amount)


func _advance_bleed_ticks(target: BleedTarget, elapsed: float) -> int:
	target.tick_clock += elapsed
	var ticks := 0
	for index in range(target.stacks.size() - 1, -1, -1):
		var stack := target.stacks[index]
		var due := mini(stack.ticks_left, floori(target.tick_clock - stack.next_tick + 0.000001) + 1)
		if due <= 0:
			continue
		ticks += due
		stack.ticks_left -= due
		stack.next_tick += due
		if stack.ticks_left == 0:
			target.stacks.remove_at(index)
	target.pending_ticks -= ticks
	return ticks


func _deal_bleed_damage(hurtbox: HurtboxComponent, amount: int) -> void:
	var hit := DamageData.new()
	hit.source = self
	hit.amount = amount
	hit.hit_position = _get_hurtbox_feedback_position(hurtbox)
	hit.hit_pause = 0.0
	hit.use_receiver_screen_shake_fallback = false
	hit.is_secondary = true
	hit.is_bleed = true
	hurtbox.health_component.apply_damage(hit)


func _apply_crit_weaves(hit: DamageData, receiver: Node) -> DamageData:
	var chance := _crit_chance()
	if not _roll_crit_effect(chance):
		_certain_cut_bonus += (1.0 - chance) * _weave_bonus(Weaves.CERTAIN_CUT)
		return hit
	_certain_cut_bonus = 0.0
	var critical := hit.duplicate_for_hit(hit.source, hit.hit_position)
	critical.is_critical = true
	critical.is_perfect_critical = _roll_crit_effect(chance - 1.0)
	var multiplier := _crit_damage_multiplier()
	if critical.is_perfect_critical:
		multiplier += Weaves.OVERCRIT_DAMAGE_BONUS
	critical.amount = roundi(hit.amount * multiplier)
	var tempo_rank: int = weave_ranks.get(Weaves.GATHERING_TEMPO, 0)
	if tempo_rank > 0:
		gathering_tempo_left = Weaves.tempo_duration(tempo_rank)
	if _roll_crit_effect(_weave_bonus(Weaves.UNRAVELING)):
		var rank: int = weave_ranks[Weaves.UNRAVELING]
		var burst_damage := roundi(hit.amount * Weaves.unraveling_damage_multiplier(rank))
		# Apply the original target's share with the crit so it takes one hit and dies at most once.
		critical.amount += burst_damage
		var center: Vector2 = receiver.global_position if receiver is Node2D else hit.hit_position
		_apply_unraveling_to_neighbors.call_deferred(
			center, receiver.get_instance_id(), burst_damage, Weaves.unraveling_radius(rank), _run_generation
		)
	return critical


func _register_skill_first_hit(receiver: Node) -> bool:
	if _skill_cast_sequence == _attack_sequence:
		return false
	_skill_cast_sequence = _attack_sequence
	_skill_first_target_id = receiver.get_instance_id()
	_set_stitch_ready = weave_ranks.has(Weaves.SET_STITCH)
	return true


func _apply_shield_combo_weave_hit(damage: DamageData, receiver: Node) -> DamageData:
	if _follow_the_thread_bonus <= 0.0 and not weave_ranks.has(Weaves.SET_STITCH) and not weave_ranks.has(Weaves.BACKSTITCH):
		return damage
	var first_hit := _register_skill_first_hit(receiver)
	if _follow_the_thread_bonus > 0.0:
		damage.amount = roundi(damage.amount * (1.0 + _follow_the_thread_bonus))
	if first_hit:
		_mark_backstitch_target(receiver, damage.amount)
	return damage


func _mark_backstitch_target(receiver: Node, damage_amount: int) -> void:
	if not weave_ranks.has(Weaves.BACKSTITCH):
		return
	_clear_backstitch_mark()
	var target := _get_living_skill_target(receiver)
	if not target or target.health_component.current_health <= damage_amount:
		return
	_backstitch_target = target
	_backstitch_damage = maxi(1, roundi(damage_amount * _weave_bonus(Weaves.BACKSTITCH)))
	_backstitch_mark = Line2D.new()
	_backstitch_mark.name = &"BackstitchMark"
	_backstitch_mark.top_level = true
	_backstitch_mark.z_index = 25
	_backstitch_mark.width = 2.5
	_backstitch_mark.antialiased = true
	_backstitch_mark.default_color = Color("ffcf73")
	_backstitch_mark.points = PackedVector2Array([
		Vector2(-9, 0), Vector2(0, -9), Vector2(9, 0), Vector2(0, 9),
		Vector2(-9, 0), Vector2(9, 0)
	])
	add_child(_backstitch_mark, true)
	_update_backstitch_mark()
	_backstitch_mark.reset_physics_interpolation()


func _update_backstitch_mark() -> void:
	if not is_instance_valid(_backstitch_mark):
		return
	if not is_instance_valid(_backstitch_target) or _backstitch_target.health_component.is_dead:
		_clear_backstitch_mark()
		return
	_backstitch_mark.global_position = _get_hurtbox_feedback_position(_backstitch_target) + Vector2(0, -34)


func _clear_backstitch_mark() -> void:
	if is_instance_valid(_backstitch_mark):
		_backstitch_mark.hide()
		_backstitch_mark.queue_free()
	_backstitch_mark = null
	_backstitch_target = null
	_backstitch_damage = 0


func _consume_backstitch(hit: DamageData, receiver: Node) -> DamageData:
	if not is_instance_valid(_backstitch_target) or _backstitch_target.hurtbox_owner != receiver:
		return hit
	# Resolve the burst with the finisher so enemy hit immunity cannot swallow it.
	var burst := hit.duplicate_for_hit(hit.source, hit.hit_position)
	burst.is_critical = hit.is_critical
	burst.is_perfect_critical = hit.is_perfect_critical
	burst.amount += _backstitch_damage
	var sparks := _backstitch_mark
	_backstitch_mark = null
	_clear_backstitch_mark()
	if is_instance_valid(sparks):
		sparks.global_position = hit.hit_position
		var tween := sparks.create_tween().set_parallel(true)
		tween.tween_property(sparks, "scale", Vector2.ONE * 2.4, 0.19)
		tween.tween_property(sparks, "modulate:a", 0.0, 0.19)
		tween.chain().tween_callback(sparks.queue_free)
	return burst


func _apply_skill_weave_damage(damage: DamageData, target_id: int) -> DamageData:
	var bonus := _weave_bonus(Weaves.CHARGED_THREAD) + _follow_the_thread_bonus
	if target_id != _skill_first_target_id:
		bonus += _weave_bonus(Weaves.WIDE_WEAVE)
	if is_zero_approx(bonus):
		return damage
	var boosted := damage.duplicate_for_hit(damage.source, damage.hit_position)
	boosted.amount = roundi(damage.amount * (1.0 + bonus))
	return boosted


func _apply_skill_followups(hit: DamageData, receiver: Node, first_hit: bool) -> void:
	if first_hit and weave_ranks.has(Weaves.CROSS_STITCH):
		var hurtbox := _get_living_skill_target(receiver)
		var point := _get_hurtbox_feedback_position(hurtbox) if hurtbox else hit.hit_position
		if is_instance_valid(_cross_stitch_mark):
			var amount := roundi(hit.amount * _weave_bonus(Weaves.CROSS_STITCH))
			_apply_cross_stitch(_cross_stitch_mark.global_position, point, amount, _run_generation)
		_clear_cross_stitch_mark()
		_place_cross_stitch_mark(point)
	if not weave_ranks.has(Weaves.OVERRUN) or _last_overrun_cast == _attack_sequence:
		return
	var target_health := receiver.get_node_or_null("HealthComponent") as HealthComponent
	if not target_health or hit.amount <= target_health.current_health:
		return
	var excess := mini(hit.amount - target_health.current_health, roundi(hit.amount * _weave_bonus(Weaves.OVERRUN)))
	_last_overrun_cast = _attack_sequence
	_apply_overrun(hit.hit_position, receiver.get_instance_id(), excess, _run_generation)


func _apply_overrun(point: Vector2, original_id: int, amount: int, generation: int) -> void:
	await get_tree().create_timer(Weaves.OVERRUN_DELAY, false, true).timeout
	if generation != _run_generation or is_dead:
		return
	var nearest: HurtboxComponent
	var nearest_distance := Weaves.OVERRUN_RADIUS * Weaves.OVERRUN_RADIUS
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node.get_instance_id() == original_id:
			continue
		var hurtbox := _get_living_skill_target(node)
		if not hurtbox:
			continue
		var distance := point.distance_squared_to(_get_hurtbox_feedback_position(hurtbox))
		if distance <= nearest_distance:
			nearest = hurtbox
			nearest_distance = distance
	if nearest:
		_damage_skill_followup(nearest, amount)


func _apply_cross_stitch(from: Vector2, to: Vector2, amount: int, generation: int) -> void:
	var line := Line2D.new()
	line.name = "CrossStitchThread"
	line.top_level = true
	line.z_as_relative = false
	line.z_index = 25
	line.position = from
	line.points = PackedVector2Array([Vector2.ZERO, to - from])
	line.width = 5.0
	line.default_color = Color("fef1bb")
	line.antialiased = true
	add_child(line, true)
	line.global_position = from
	line.reset_physics_interpolation()
	var fade := line.create_tween()
	fade.tween_property(line, "modulate:a", 0.0, 0.42)
	fade.tween_callback(line.queue_free)
	await get_tree().create_timer(Weaves.CROSS_STITCH_DELAY, false, true).timeout
	if generation != _run_generation or is_dead:
		return
	var radius_squared := Weaves.CROSS_STITCH_HALF_WIDTH * Weaves.CROSS_STITCH_HALF_WIDTH
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var hurtbox := _get_living_skill_target(node)
		if not hurtbox:
			continue
		var point := _get_hurtbox_feedback_position(hurtbox)
		var nearest := Geometry2D.get_closest_point_to_segment(point, from, to)
		if point.distance_squared_to(nearest) <= radius_squared:
			_damage_skill_followup(hurtbox, amount)


func _place_cross_stitch_mark(point: Vector2) -> void:
	_cross_stitch_left = Weaves.CROSS_STITCH_MARK_DURATION
	_cross_stitch_mark = Polygon2D.new()
	_cross_stitch_mark.name = "CrossStitchMark"
	_cross_stitch_mark.top_level = true
	_cross_stitch_mark.z_as_relative = false
	_cross_stitch_mark.z_index = 25
	_cross_stitch_mark.polygon = PackedVector2Array([Vector2(0, -10), Vector2(7, 0), Vector2(0, 10), Vector2(-7, 0)])
	_cross_stitch_mark.color = Color("f4ce79")
	_cross_stitch_mark.position = point
	add_child(_cross_stitch_mark, true)
	_cross_stitch_mark.global_position = point
	_cross_stitch_mark.reset_physics_interpolation()


func _clear_cross_stitch_mark() -> void:
	_cross_stitch_left = 0.0
	if is_instance_valid(_cross_stitch_mark):
		_cross_stitch_mark.queue_free()
	_cross_stitch_mark = null


func _get_living_skill_target(enemy: Node) -> HurtboxComponent:
	var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
	if hurtbox and hurtbox.health_component and not hurtbox.health_component.is_dead:
		return hurtbox
	return null


func _damage_skill_followup(hurtbox: HurtboxComponent, amount: int) -> void:
	var hit := DamageData.new()
	hit.amount = amount
	hit.source = self
	hit.hit_position = _get_hurtbox_feedback_position(hurtbox)
	hit.hit_pause = 0.0
	hit.use_receiver_screen_shake_fallback = false
	hit.is_secondary = true
	hurtbox.receive_hit(hit)


func _apply_base_attack_weaves(damage: DamageData, receiver: Node) -> DamageData:
	var bonus := _follow_through_bonus()
	if _set_stitch_ready and _set_stitch_attack != _attack_sequence:
		_set_stitch_ready = false
		_set_stitch_attack = _attack_sequence
	if _set_stitch_attack == _attack_sequence:
		bonus += _weave_bonus(Weaves.SET_STITCH)
	if weave_ranks.has(Weaves.FIRST_AND_FINAL_CUT):
		var enemy_health := receiver.get_node_or_null("HealthComponent") as HealthComponent
		if enemy_health:
			var health_ratio := float(enemy_health.current_health) / enemy_health.max_health
			if health_ratio >= Weaves.FIRST_CUT_HEALTH or health_ratio <= Weaves.FINAL_CUT_HEALTH:
				bonus += _weave_bonus(Weaves.FIRST_AND_FINAL_CUT)
	if weave_ranks.has(Weaves.ECHO_STRIKE) and not _resolving_grapple_hit and attack_hitbox.active:
		_queue_echo_strike()
	if is_zero_approx(bonus):
		return damage
	var boosted := damage.duplicate_for_hit(damage.source, damage.hit_position)
	boosted.amount = roundi(damage.amount * (1.0 + bonus))
	return boosted


func _follow_through_bonus() -> float:
	if not weave_ranks.has(Weaves.FOLLOW_THROUGH):
		return 0.0
	if _last_follow_through_attack != _attack_sequence:
		_last_follow_through_attack = _attack_sequence
		_follow_through_hits = (_follow_through_hits + 1) % Weaves.FOLLOW_THROUGH_ATTACKS
	return _weave_bonus(Weaves.FOLLOW_THROUGH) if _follow_through_hits == 0 else 0.0


func _queue_echo_strike() -> void:
	if _last_echo_attack == _attack_sequence or not attack_hitbox.damage:
		return
	_last_echo_attack = _attack_sequence
	var pose := attack_collision_polygon.global_transform
	var points := attack_collision_polygon.polygon
	var base_damage := attack_hitbox.damage.amount * (1.0 + _weave_bonus(Weaves.REINFORCED_THREAD))
	var amount := roundi(base_damage * _weave_bonus(Weaves.ECHO_STRIKE))
	if live_3d_visual and (current_attack_uses_ground_combo or current_attack_uses_air_double):
		var contact := clampf(live_3d_visual.get_current_action_position(), _echo_clip_range.x, _echo_clip_range.y)
		var poses := Vector3(_echo_clip_range.x, contact, _echo_clip_range.y)
		var duration := ground_combo_attack_duration if current_attack_uses_ground_combo else air_attack_duration
		var windup := clampf(attack_timer, 0.05, Weaves.ECHO_STRIKE_DELAY)
		var recovery := clampf(duration - attack_timer, 0.08, 0.28)
		live_3d_visual.replay_attack_as_echo(poses, windup, recovery, Weaves.ECHO_STRIKE_DELAY)
	var generation := _run_generation
	await get_tree().create_timer(Weaves.ECHO_STRIKE_DELAY, false, true).timeout
	if generation == _run_generation and not is_dead:
		_apply_echo_strike(pose, points, amount)


func _apply_echo_strike(pose: Transform2D, points: PackedVector2Array, amount: int) -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.transform = pose
	query.collision_mask = attack_hitbox.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit_hurtboxes: Dictionary[HurtboxComponent, bool] = {}
	for convex in Geometry2D.decompose_polygon_in_convex(points):
		var shape := ConvexPolygonShape2D.new()
		shape.points = convex
		query.shape = shape
		for overlap in get_world_2d().direct_space_state.intersect_shape(query, 64):
			var hurtbox := overlap.collider as HurtboxComponent
			if not is_instance_valid(hurtbox) or not is_instance_valid(hurtbox.hurtbox_owner):
				continue
			if not hurtbox.hurtbox_owner.is_in_group(&"enemies") or hit_hurtboxes.has(hurtbox):
				continue
			hit_hurtboxes[hurtbox] = true
			var echo := DamageData.new()
			echo.amount = amount
			echo.source = self
			echo.hit_position = _get_hurtbox_feedback_position(hurtbox)
			echo.hit_pause = 0.0
			echo.use_receiver_screen_shake_fallback = false
			echo.is_secondary = true
			hurtbox.receive_hit(echo)


func _clear_echo_strikes() -> void:
	for echo in find_children("EchoStrikeReplay*", "Sprite2D", false, false):
		echo.hide()
		echo.queue_free()


func _roll_crit_effect(chance: float) -> bool:
	return chance >= 1.0 or (chance > 0.0 and _crit_rng.randf() < chance)


func _apply_unraveling_to_neighbors(center: Vector2, original_id: int, amount: int, radius: float, generation: int) -> void:
	if generation != _run_generation or is_dead:
		return
	var radius_squared := radius * radius
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy is Node2D or enemy.get_instance_id() == original_id or enemy.is_queued_for_deletion():
			continue
		if center.distance_squared_to(enemy.global_position) > radius_squared:
			continue
		var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
		if not hurtbox:
			continue
		var burst := DamageData.new()
		burst.amount = amount
		burst.source = self
		burst.hit_position = hurtbox.global_position
		burst.hitstun = 0.0
		burst.hit_pause = 0.0
		burst.use_receiver_screen_shake_fallback = false
		burst.is_secondary = true
		hurtbox.receive_hit(burst)


func _run_damage_multiplier(empowered: bool) -> float:
	var bonus := _weave_bonus(Weaves.REINFORCED_THREAD) if not current_attack_is_special else 0.0
	if not is_on_floor() and not is_in_prototype_water():
		bonus += _weave_bonus(Weaves.WEIGHTLESS_EDGE)
	if empowered:
		bonus += _weave_bonus(Weaves.WOVEN_MOMENTUM)
	return 1.0 + bonus


func _tune_launch(hit: DamageData, enemy: Node) -> void:
	if not enemy is EnemyBase or enemy.is_in_group(&"bosses") or enemy is ProtoWeaver:
		return
	var heavy: bool = enemy is Tensioner or enemy.get_parent().name == &"Generals"
	if _is_forward_air():
		# Carrying forward momentum into a suspended foe can leave the two
		# bodies overlapping as hurt expires. Send light targets clear of
		# the follow-through while preserving armor and normal ground hits.
		if not heavy and not enemy.is_on_floor() and not (enemy is Snagback and enemy.is_charge_armored()):
			var push := clampf(velocity.x * last_direction + 425.0, 550.0, 950.0)
			hit.knockback.x = last_direction * maxf(absf(hit.knockback.x), push)
			hit.hitstun = maxf(hit.hitstun, 0.27)
		return
	if not _rising_slash_active and not _is_overhead_sweep() and not _twin_cut:
		return
	if _twin_followup == TwinFollowup.SPIKING:
		if not heavy and not (enemy is Snagback and enemy.is_charge_armored()):
			hit.knockback = Vector2(last_direction * 190.0, 1550.0) / maxf(0.1, enemy.stats.incoming_knockback_multiplier)
			hit.hitstun = 0.42
		return
	if heavy:
		hit.knockback = Vector2(80.0 * last_direction, -285.0)
		hit.hitstun = 0.18
		return
	if enemy is Snagback and enemy.is_charge_armored():
		return
	# Let Hurt motion and the existing solid-world collision solve the flight.
	# Grounded enemies need a stronger initial impulse than floating ones.
	var multiplier := maxf(0.1, enemy.stats.incoming_knockback_multiplier)
	if _twin_cut:
		var pop := 150.0 if air_attack_active_strike == 0 else 245.0
		# Fliers coast through hitstun without gravity. Give them a small
		# check instead of sending the return hit above the shield.
		if enemy is Threadling:
			pop = 60.0
		hit.knockback = Vector2(last_direction * 22.0, -pop) / multiplier
		hit.hitstun = 0.34
		return
	var lift := 1350.0 if _rising_slash_active else 625.0
	if enemy is Threadling:
		lift = 1090.0 if _rising_slash_active else 375.0
	elif _rising_slash_active and _rise_from_air:
		# Relaunching a suspended target starts above the original scoop.
		# Keep the body level with the next crosscut without snapping it.
		lift -= 115.0
	var lateral := 22.0 * last_direction
	if _rising_slash_active:
		var offset: float = enemy.global_position.x - global_position.x
		lateral = clampf((85.0 * last_direction - offset) * 3.5, -350.0, 350.0)
	hit.knockback = Vector2(lateral, -lift) / multiplier
	hit.hitstun = 0.64 if _rising_slash_active else 0.38


func modify_outgoing_hit_damage(damage: DamageData, target_hurtbox: HurtboxComponent) -> DamageData:
	var modified := damage
	if _rising_slash_active and target_hurtbox:
		modified.hit_position = _get_hurtbox_feedback_position(target_hurtbox)
	else:
		modified = super.modify_outgoing_hit_damage(damage, target_hurtbox)
	if not target_hurtbox or not is_instance_valid(target_hurtbox.hurtbox_owner):
		return modified
	if target_hurtbox.hurtbox_owner.is_in_group("enemies"):
		_tune_launch(modified, target_hurtbox.hurtbox_owner)
		var empowered := weave_empowerment_left > 0.0
		modified.amount = roundi(modified.amount * _run_damage_multiplier(empowered))
		if empowered:
			modified.set_meta(EMPOWERED_HIT, true)
	return modified


func _drop_chain() -> void:
	combo_hits = 0
	_combo_left = 0.0
	_combo_move = &""


func _chain_move() -> StringName:
	if _twin_cut:
		return &"neutral"
	if _rising_slash_active:
		return &"rise"
	if current_attack_uses_air_double:
		if attack_direction.y < -0.55:
			return &"up"
		return &"pogo" if attack_direction.y > 0.55 else &"forward"
	if current_attack_uses_ground_combo:
		return &"finish" if ground_combo_step == 2 else &"ground"
	return &"special" if current_attack_is_special else &"grapple"


func _credit_chain(move: StringName) -> void:
	combo_hits += 1
	_combo_left = COMBO_WINDOW
	if combo_hits > 1:
		var gain := 2.0 + minf(combo_hits - 1, 6) * 1.3
		if move == _combo_move:
			gain *= 0.45
		_change_momentum(gain * _get_momentum_gain_curve_multiplier()
				* player_stats.momentum_generation_multiplier * get_pattern_momentum_generation_multiplier())
	_combo_move = move


func _on_attack_hit_landed(hurtbox: HurtboxComponent, damage: DamageData) -> void:
	if damage.has_meta(EMPOWERED_HIT):
		_consume_weave_empowerment()
	# Credit one contact per swing. Traversal targets still support a pogo.
	if damage.is_secondary:
		return
	if not is_instance_valid(hurtbox.hurtbox_owner) or not hurtbox.hurtbox_owner.is_in_group(&"enemies"):
		super._on_attack_hit_landed(hurtbox, damage)
		return
	if _twin_cut and air_attack_active_strike >= 0:
		var contact := 1 << air_attack_active_strike
		if _twin_hits & contact:
			return
		_twin_hits |= contact
		velocity.y = 0.0
		_rising_slash_ascent = false
		var spiking := _twin_followup == TwinFollowup.SPIKING
		if spiking:
			velocity.y = -145.0
			AudioManager.play_sfx(&"player_smash_impact", -6.0, 0.04)
		# One chain credit per contact window, one sequence for Weaves.
		if _combo_sequence == _attack_sequence:
			_credit_chain(&"sword_spike" if spiking else &"neutral")
			return
	if _combo_sequence == _attack_sequence:
		return
	_combo_sequence = _attack_sequence
	var move := _chain_move()
	# The base game penalizes a second Attack even if it lands. Confirmed hits
	# keep their base gain here and repeated moves get less chain bonus instead.
	_momentum_staleness.erase(MOMENTUM_CATEGORY_ATTACK)
	super._on_attack_hit_landed(hurtbox, damage)
	_credit_chain(move)
	_recover_second_wind()


func _try_resolve_current_grapple_strike() -> void:
	# The existing grapple strike applies damage directly and returns whether it landed.
	var already_landed := current_grapple_strike_landed
	_resolving_grapple_hit = true
	super._try_resolve_current_grapple_strike()
	_resolving_grapple_hit = false
	if not already_landed and current_grapple_strike_landed:
		if _combo_sequence != _attack_sequence:
			_combo_sequence = _attack_sequence
			_credit_chain(&"grapple")
		_consume_weave_empowerment()
		_recover_second_wind()


func get_momentum_attack_damage_multiplier() -> float:
	var multiplier := super.get_momentum_attack_damage_multiplier()
	if _resolving_grapple_hit:
		multiplier *= _run_damage_multiplier(weave_empowerment_left > 0.0)
	return multiplier


func report_momentum_action(category: StringName, strength: float = 1.0) -> void:
	super.report_momentum_action(category, strength)
	if strength > 0.0 and category == MOMENTUM_CATEGORY_DASH and weave_ranks.has(Weaves.GUARDED_STEP):
		guarded_step_left = Weaves.guarded_step_duration(weave_ranks[Weaves.GUARDED_STEP])
	if strength <= 0.0 or weave_cooldown_left > 0.0 or not weave_ranks.has(Weaves.WOVEN_MOMENTUM):
		return
	if category in [MOMENTUM_CATEGORY_GRAPPLE, MOMENTUM_CATEGORY_DASH, MOMENTUM_CATEGORY_POGO]:
		weave_empowerment_left = Weaves.EMPOWERMENT_DURATION


func _consume_weave_empowerment() -> void:
	if weave_empowerment_left > 0.0:
		weave_empowerment_left = 0.0
		weave_cooldown_left = Weaves.EMPOWERMENT_COOLDOWN
