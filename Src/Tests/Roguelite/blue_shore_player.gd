extends "res://Src/Characters/Player/player.gd"

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const RUN_INVENTORY := preload("res://Src/Tests/Roguelite/run_inventory.tscn")
const EMPOWERED_HIT := &"blue_shore_woven_momentum"

var weave_ranks: Dictionary[StringName, int] = {}
var weave_empowerment_left := 0.0
var weave_cooldown_left := 0.0
var _weave_base_health := 0
var _resolving_grapple_hit := false


func _physics_process(delta: float) -> void:
	weave_empowerment_left = maxf(0.0, weave_empowerment_left - delta)
	weave_cooldown_left = maxf(0.0, weave_cooldown_left - delta)
	super._physics_process(delta)


func add_run_weave(id: StringName) -> void:
	weave_ranks[id] = weave_ranks.get(id, 0) + 1
	if id == Weaves.VITAL_THREAD:
		if _weave_base_health == 0:
			_weave_base_health = health_component.max_health
		_set_run_max_health(roundi(_weave_base_health * (1.0 + _weave_bonus(id))))


func reset_run_weaves() -> void:
	weave_ranks.clear()
	weave_empowerment_left = 0.0
	weave_cooldown_left = 0.0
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
		"skill_damage": player_stats.skill_damage_multiplier,
		"resistance": player_stats.resistance,
		"mitigation": player_stats.get_resistance_mitigation(),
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


func get_momentum_attack_speed_multiplier() -> float:
	return super.get_momentum_attack_speed_multiplier() * (1.0 + _weave_bonus(Weaves.QUICK_STITCH))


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
	if strength <= 0.0 or weave_cooldown_left > 0.0 or not weave_ranks.has(Weaves.WOVEN_MOMENTUM):
		return
	if category in [MOMENTUM_CATEGORY_GRAPPLE, MOMENTUM_CATEGORY_DASH, MOMENTUM_CATEGORY_POGO]:
		weave_empowerment_left = Weaves.EMPOWERMENT_DURATION


func _consume_weave_empowerment() -> void:
	if weave_empowerment_left > 0.0:
		weave_empowerment_left = 0.0
		weave_cooldown_left = Weaves.EMPOWERMENT_COOLDOWN
