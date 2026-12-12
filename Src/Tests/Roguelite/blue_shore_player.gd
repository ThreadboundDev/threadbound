extends "res://Src/Characters/Player/player.gd"

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const RUN_INVENTORY := preload("res://Src/Tests/Roguelite/run_inventory.tscn")
const EMPOWERED_HIT := &"blue_shore_woven_momentum"
const BASE_CRIT_CHANCE := 0.05
const BASE_CRIT_DAMAGE := 1.5
const MIN_GROUND_COMBO_SEGMENT_TIME := 0.25
const FALLBACK_ATTACK_SPEED_CAP := 1.5

var weave_ranks: Dictionary[StringName, int] = {}
var weave_empowerment_left := 0.0
var weave_cooldown_left := 0.0
var gathering_tempo_left := 0.0
var guarded_step_left := 0.0
var mending_cooldown_left := 0.0
var mending_attacks := 0
var _weave_base_health := 0
var _resolving_grapple_hit := false
var _crit_rng := RandomNumberGenerator.new()
var _shortest_ground_segment := INF
var _run_generation := 0
var _attack_sequence := 0
var _last_mending_attack := -1


func _ready() -> void:
	super._ready()
	if live_3d_visual:
		for strike in 3:
			var duration := live_3d_visual.get_ground_combo_segment_duration(strike, false)
			if duration > 0.0:
				_shortest_ground_segment = minf(_shortest_ground_segment, duration)


func _physics_process(delta: float) -> void:
	weave_empowerment_left = maxf(0.0, weave_empowerment_left - delta)
	weave_cooldown_left = maxf(0.0, weave_cooldown_left - delta)
	gathering_tempo_left = maxf(0.0, gathering_tempo_left - delta)
	guarded_step_left = maxf(0.0, guarded_step_left - delta)
	mending_cooldown_left = maxf(0.0, mending_cooldown_left - delta)
	super._physics_process(delta)


func add_run_weave(id: StringName) -> void:
	var current_rank: int = weave_ranks.get(id, 0)
	if not Weaves.can_rank_up(id, current_rank):
		return
	weave_ranks[id] = current_rank + 1
	if id == Weaves.VITAL_THREAD:
		if _weave_base_health == 0:
			_weave_base_health = health_component.max_health
		_set_run_max_health(roundi(_weave_base_health * (1.0 + _weave_bonus(id))))


func reset_run_weaves() -> void:
	_run_generation += 1
	weave_ranks.clear()
	weave_empowerment_left = 0.0
	weave_cooldown_left = 0.0
	gathering_tempo_left = 0.0
	guarded_step_left = 0.0
	mending_cooldown_left = 0.0
	mending_attacks = 0
	_attack_sequence = 0
	_last_mending_attack = -1
	if _weave_base_health > 0:
		_set_run_max_health(_weave_base_health)
		_weave_base_health = 0


func get_run_inventory_scene() -> PackedScene:
	return RUN_INVENTORY


func get_run_inventory_snapshot() -> Dictionary:
	# Attack profiles have their own base damage. Report the stat that scales them.
	var attack_rating := float(player_stats.attack_damage) * get_momentum_attack_damage_multiplier()
	attack_rating *= 1.0 + _weave_bonus(Weaves.REINFORCED_THREAD)
	var ap_recharge := player_stats.action_point_recharge_multiplier * get_pattern_action_point_recharge_multiplier()
	ap_recharge *= get_momentum_action_point_recharge_multiplier()
	if is_meditating:
		ap_recharge *= meditation_ap_recharge_multiplier
	return {
		"ranks": weave_ranks.duplicate(),
		"current_health": health_component.current_health,
		"max_health": health_component.max_health,
		"attack_rating": attack_rating,
		"attack_speed": get_momentum_attack_speed_multiplier(),
		"attack_speed_bonus": _attack_speed_weave_bonus(),
		"attack_speed_capped": _uncapped_attack_speed() > _attack_speed_cap(),
		"crit_chance": _crit_chance(),
		"crit_damage": _crit_damage_multiplier(),
		"skill_damage": player_stats.skill_damage_multiplier,
		"resistance": get_effective_resistance(),
		"mitigation": get_effective_resistance_mitigation(),
		"guarded_step_bonus": _guarded_step_bonus(),
		"guarded_step_left": guarded_step_left,
		"mending_heal": _mending_heal_amount(),
		"mending_attacks": mending_attacks,
		"mending_cooldown_left": mending_cooldown_left,
		"ap": Vector2i(current_action_points, max_action_points),
		"ap_recharge": ap_recharge,
		"momentum_gain": player_stats.momentum_generation_multiplier * get_pattern_momentum_generation_multiplier(),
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


func get_effective_resistance() -> int:
	return clampi(
		super.get_effective_resistance() + roundi(_weave_bonus(Weaves.TIGHT_WEAVE)) + _guarded_step_bonus(),
		0, int(PlayerStats.MAX_RESISTANCE)
	)


func _guarded_step_bonus() -> int:
	return roundi(_weave_bonus(Weaves.GUARDED_STEP)) if guarded_step_left > 0.0 else 0


func _mending_heal_amount() -> int:
	return roundi(health_component.max_health * _weave_bonus(Weaves.MENDING_STITCH))


func start_attack(is_special := false) -> void:
	var was_attacking := is_attacking
	var sequence := _attack_sequence
	super.start_attack(is_special)
	if not was_attacking and is_attacking and sequence == _attack_sequence:
		_attack_sequence += 1


func _begin_ground_combo_attack(family: StringName, visual_mode_override: StringName = &"") -> void:
	_attack_sequence += 1
	super._begin_ground_combo_attack(family, visual_mode_override)


func _begin_air_double_attack(direction: Vector2, water_step := 0) -> void:
	_attack_sequence += 1
	super._begin_air_double_attack(direction, water_step)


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
	return minf(BASE_CRIT_CHANCE + _weave_bonus(Weaves.KEEN_STITCH), 1.0)


func _crit_damage_multiplier() -> float:
	return BASE_CRIT_DAMAGE + _weave_bonus(Weaves.SEVERING_EDGE)


func modify_accepted_health_hit(damage: DamageData, receiver: Node) -> DamageData:
	if damage.is_secondary or not receiver or not receiver.is_in_group(&"enemies"):
		return damage
	_record_mending_attack(damage)
	if not _roll_crit_effect(_crit_chance()):
		return damage
	var critical := damage.duplicate_for_hit(damage.source, damage.hit_position)
	critical.is_critical = true
	critical.is_perfect_critical = _roll_crit_effect(_weave_bonus(Weaves.PERFECT_SEVERANCE))
	var multiplier := _crit_damage_multiplier()
	if critical.is_perfect_critical:
		multiplier *= Weaves.PERFECT_DAMAGE_MULTIPLIER
	critical.amount = roundi(damage.amount * multiplier)
	var tempo_rank: int = weave_ranks.get(Weaves.GATHERING_TEMPO, 0)
	if tempo_rank > 0:
		gathering_tempo_left = Weaves.tempo_duration(tempo_rank)
	if _roll_crit_effect(_weave_bonus(Weaves.UNRAVELING)):
		var rank: int = weave_ranks[Weaves.UNRAVELING]
		var burst_damage := roundi(damage.amount * Weaves.unraveling_damage_multiplier(rank))
		# Apply the original target's share with the crit so it takes one hit and dies at most once.
		critical.amount += burst_damage
		var center: Vector2 = receiver.global_position if receiver is Node2D else damage.hit_position
		_apply_unraveling_to_neighbors.call_deferred(
			center, receiver.get_instance_id(), burst_damage, Weaves.unraveling_radius(rank), _run_generation
		)
	return critical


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
	var bonus := _weave_bonus(Weaves.REINFORCED_THREAD)
	if not is_on_floor() and not is_in_prototype_water():
		bonus += _weave_bonus(Weaves.WEIGHTLESS_EDGE)
	if empowered:
		bonus += _weave_bonus(Weaves.WOVEN_MOMENTUM)
	return 1.0 + bonus


func modify_outgoing_hit_damage(damage: DamageData, target_hurtbox: HurtboxComponent) -> DamageData:
	var modified := super.modify_outgoing_hit_damage(damage, target_hurtbox)
	if not target_hurtbox or not is_instance_valid(target_hurtbox.hurtbox_owner):
		return modified
	if target_hurtbox.hurtbox_owner.is_in_group("enemies"):
		var empowered := weave_empowerment_left > 0.0
		modified.amount = roundi(modified.amount * _run_damage_multiplier(empowered))
		if empowered:
			modified.set_meta(EMPOWERED_HIT, true)
	return modified


func _on_attack_hit_landed(hurtbox: HurtboxComponent, damage: DamageData) -> void:
	if damage.has_meta(EMPOWERED_HIT):
		_consume_weave_empowerment()
	super._on_attack_hit_landed(hurtbox, damage)


func _try_resolve_current_grapple_strike() -> void:
	# The existing grapple strike applies damage directly and returns whether it landed.
	var already_landed := current_grapple_strike_landed
	_resolving_grapple_hit = true
	super._try_resolve_current_grapple_strike()
	_resolving_grapple_hit = false
	if not already_landed and current_grapple_strike_landed:
		_consume_weave_empowerment()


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
