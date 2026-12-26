extends RefCounted

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const TICK_INTERVAL := 1.0
const TICK_EPSILON := 0.000001

class Stack:
	var next_tick: float
	var ticks_left: int

	func _init(first_tick: float, count: int) -> void:
		next_tick = first_tick
		ticks_left = count

	func last_tick() -> float:
		return next_tick + (ticks_left - 1) * TICK_INTERVAL

class PoisonedEnemy:
	var hurtbox: HurtboxComponent
	var stacks: Array[Stack] = []
	var next_spread_roll := 0.0

class Cloud:
	var visual: Sprite2D
	var stacks: Array[Stack] = []
	var damage_per_tick: float
	var carry: Dictionary[int, float] = {}

var rng := RandomNumberGenerator.new()
var _source: Node2D
var _ranks: Dictionary
var _time := 0.0
var _targets: Dictionary[int, PoisonedEnemy] = {}
var _clouds: Array[Cloud] = []
var _cloud_texture: GradientTexture2D


func _init(source: Node2D, ranks: Dictionary) -> void:
	_source = source
	_ranks = ranks


func try_apply(hurtbox: HurtboxComponent, chance: float) -> void:
	if hurtbox and (chance >= 1.0 or rng.randf() < chance):
		_add_stack(hurtbox, Stack.new(_time + TICK_INTERVAL, Weaves.POISON_BASE_TICKS))


func clear() -> void:
	for cloud in _clouds:
		cloud.visual.hide()
		cloud.visual.queue_free()
	_clouds.clear()
	for id: int in _targets.keys():
		_remove_target(id)
	_time = 0.0


func advance(delta: float, spread_chance: float) -> void:
	if _targets.is_empty() and _clouds.is_empty():
		return
	var damage_per_tick := Weaves.poison_tick_damage(_ranks)
	var end_time := _time + delta
	var next_tick := _next_tick_time()
	while next_tick <= end_time + TICK_EPSILON:
		_time = next_tick
		for id: int in _targets.keys():
			var target := _targets[id]
			var due := _consume_due_ticks(target.stacks)
			if due == 0:
				continue
			_deal_damage(target.hurtbox, due * damage_per_tick)
			if not target.stacks.is_empty() and spread_chance > 0.0 and target.next_spread_roll <= _time + TICK_EPSILON:
				target.next_spread_roll = _time + TICK_INTERVAL
				if rng.randf() < spread_chance:
					_spread_stack(target)
			if target.stacks.is_empty() and _targets.has(id):
				_remove_target(id)
		for cloud in _clouds.duplicate():
			_pulse_cloud(cloud)
		next_tick = _next_tick_time()
	_time = maxf(_time, end_time)
	for cloud in _clouds:
		var last_tick := _longest_stack(cloud.stacks).last_tick()
		cloud.visual.modulate.a = lerpf(0.42, 1.0, clampf((last_tick - _time) / 0.35, 0.0, 1.0))


func _add_stack(hurtbox: HurtboxComponent, stack: Stack) -> void:
	var id := hurtbox.health_component.get_parent().get_instance_id()
	if not _targets.has(id):
		var target := PoisonedEnemy.new()
		target.hurtbox = hurtbox
		_targets[id] = target
		hurtbox.health_component.died.connect(_on_poisoned_enemy_died.bind(id), CONNECT_ONE_SHOT)
	_targets[id].stacks.append(stack)


func _remove_target(id: int) -> void:
	var target := _targets[id]
	if is_instance_valid(target.hurtbox) and is_instance_valid(target.hurtbox.health_component):
		var died := target.hurtbox.health_component.died
		var callback := _on_poisoned_enemy_died.bind(id)
		if died.is_connected(callback):
			died.disconnect(callback)
	_targets.erase(id)


func _on_poisoned_enemy_died(_hit: DamageData, id: int) -> void:
	var target := _targets[id]
	_targets.erase(id)
	if _ranks.has(Weaves.VIOLET_WAKE):
		_spawn_cloud(target.hurtbox.global_position, target.stacks, Weaves.poison_tick_damage(_ranks))


func _next_tick_time() -> float:
	var next_tick := INF
	for id: int in _targets.keys():
		var target := _targets[id]
		if not is_instance_valid(target.hurtbox) or not _is_alive(target.hurtbox):
			_remove_target(id)
			continue
		for dose in target.stacks:
			next_tick = minf(next_tick, dose.next_tick)
	for cloud in _clouds:
		for dose in cloud.stacks:
			next_tick = minf(next_tick, dose.next_tick)
	return next_tick


func _consume_due_ticks(stacks: Array[Stack]) -> int:
	var due := 0
	for index in range(stacks.size() - 1, -1, -1):
		var dose := stacks[index]
		if dose.next_tick > _time + TICK_EPSILON:
			continue
		due += 1
		dose.next_tick += TICK_INTERVAL
		dose.ticks_left -= 1
		if dose.ticks_left == 0:
			stacks.remove_at(index)
	return due


func _longest_stack(stacks: Array[Stack]) -> Stack:
	var longest := stacks[0]
	for dose in stacks:
		if dose.last_tick() > longest.last_tick():
			longest = dose
	return longest


func _spread_stack(target: PoisonedEnemy) -> void:
	var nearest_poisoned: HurtboxComponent
	var nearest_clean: HurtboxComponent
	var poisoned_distance := Weaves.CREEPING_VENOM_RADIUS * Weaves.CREEPING_VENOM_RADIUS
	var clean_distance := poisoned_distance
	var center := target.hurtbox.global_position
	for enemy in _source.get_tree().get_nodes_in_group(&"enemies"):
		var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
		if hurtbox == target.hurtbox or not _is_alive(hurtbox):
			continue
		var distance := center.distance_squared_to(hurtbox.global_position)
		if _targets.has(enemy.get_instance_id()):
			if distance <= poisoned_distance:
				nearest_poisoned = hurtbox
				poisoned_distance = distance
		elif distance <= clean_distance:
			nearest_clean = hurtbox
			clean_distance = distance
	var nearest := nearest_clean if nearest_clean else nearest_poisoned
	if nearest:
		var dose := _longest_stack(target.stacks)
		_add_stack(nearest, Stack.new(dose.next_tick, dose.ticks_left))


func _pulse_cloud(cloud: Cloud) -> void:
	var ticks := _consume_due_ticks(cloud.stacks)
	if ticks == 0:
		return
	var radius_squared := Weaves.VIOLET_WAKE_RADIUS * Weaves.VIOLET_WAKE_RADIUS
	for enemy in _source.get_tree().get_nodes_in_group(&"enemies"):
		var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
		if not _is_alive(hurtbox) or cloud.visual.global_position.distance_squared_to(hurtbox.global_position) > radius_squared:
			continue
		var id := enemy.get_instance_id()
		# Round the cumulative damage up once per recipient. Carry the rounding into its next pulse.
		var scheduled_damage: float = ticks * cloud.damage_per_tick + cloud.carry.get(id, 0.0)
		var damage := ceili(scheduled_damage - TICK_EPSILON)
		cloud.carry[id] = scheduled_damage - damage
		if damage > 0:
			_deal_damage(hurtbox, damage)
	if cloud.stacks.is_empty():
		cloud.visual.queue_free()
		_clouds.erase(cloud)


func _is_alive(hurtbox: HurtboxComponent) -> bool:
	return is_instance_valid(hurtbox) and hurtbox.is_inside_tree() and not hurtbox.is_queued_for_deletion() \
		and not hurtbox.get_parent().is_queued_for_deletion() and is_instance_valid(hurtbox.health_component) \
		and not hurtbox.health_component.is_dead


func _deal_damage(hurtbox: HurtboxComponent, amount: int) -> void:
	var hit := DamageData.new()
	hit.source = _source
	hit.amount = amount
	hit.hit_position = hurtbox.global_position
	hit.hit_pause = 0.0
	hit.use_receiver_screen_shake_fallback = false
	hit.is_secondary = true
	hit.is_poison = true
	hurtbox.health_component.apply_damage(hit)


func _spawn_cloud(center: Vector2, remaining: Array[Stack], damage_per_tick: int) -> void:
	var cloud := Cloud.new()
	cloud.damage_per_tick = damage_per_tick * Weaves.VIOLET_WAKE_DAMAGE_FRACTION
	cloud.stacks = remaining.duplicate()
	if cloud.stacks.is_empty():
		cloud.stacks.append(Stack.new(_time + TICK_INTERVAL, 1))
	cloud.visual = Sprite2D.new()
	cloud.visual.name = "VioletWake"
	cloud.visual.texture = _miasma_texture()
	cloud.visual.top_level = true
	cloud.visual.z_index = 9
	cloud.visual.scale = Vector2.ONE * (2.0 * Weaves.VIOLET_WAKE_RADIUS / _cloud_texture.width)
	cloud.visual.position = center
	_source.add_child(cloud.visual, true)
	cloud.visual.global_position = center
	cloud.visual.reset_physics_interpolation()
	var wisps := CPUParticles2D.new()
	wisps.texture = _cloud_texture
	wisps.amount = 16
	wisps.lifetime = 1.2
	wisps.preprocess = wisps.lifetime
	wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	wisps.emission_sphere_radius = 41.0
	wisps.direction = Vector2.UP
	wisps.spread = 55.0
	wisps.gravity = Vector2(0.0, -7.0)
	wisps.initial_velocity_min = 4.0
	wisps.initial_velocity_max = 13.0
	wisps.scale_amount_min = 0.30
	wisps.scale_amount_max = 0.55
	var opacity := Gradient.new()
	opacity.offsets = PackedFloat32Array([0.0, 0.30, 1.0])
	opacity.colors = PackedColorArray([Color.TRANSPARENT, Color(1.0, 0.82, 1.0, 0.45), Color.TRANSPARENT])
	wisps.color_ramp = opacity
	cloud.visual.add_child(wisps)
	_clouds.append(cloud)


func _miasma_texture() -> GradientTexture2D:
	if not _cloud_texture:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.50, 0.80, 1.0])
		gradient.colors = PackedColorArray([Color("bf71df85"), Color("8338bc64"), Color("a45cce3c"), Color("7839ae00")])
		_cloud_texture = GradientTexture2D.new()
		_cloud_texture.width = 128
		_cloud_texture.height = 128
		_cloud_texture.fill = GradientTexture2D.FILL_RADIAL
		_cloud_texture.fill_from = Vector2(0.5, 0.5)
		_cloud_texture.fill_to = Vector2(1.0, 0.5)
		_cloud_texture.gradient = gradient
	return _cloud_texture
