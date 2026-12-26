class_name EnemyBase
extends CharacterBody2D

signal target_acquired(target: Node2D)
signal target_lost()
signal attack_started()
signal attack_finished()

const ENEMY_DAMAGE_FRAY_TEXTURE := preload("res://Assets/VFX/V2/enemy_damage_fray_v2.png")
const ENEMY_DEATH_UNRAVEL_TEXTURE := preload("res://Assets/VFX/V2/enemy_death_unravel_v2.png")
const THREAD_KNOT_PICKUP_SCENE := preload("res://Src/Pickups/thread_knot_pickup.tscn")

@export var stats: EnemyStats
@export var patrol_distance: float = 160.0
@export var start_facing: int = -1
@export var facing_dead_zone: float = 12.0
@export var resets_at_save_points := true
@export var enemy_influence: EnemyInfluenceController.Influence = EnemyInfluenceController.Influence.NONE:
	set(value):
		enemy_influence = value
		if is_node_ready():
			_ensure_influence_controller()
			_influence_controller.set_influence(enemy_influence)

@onready var visuals: Node2D = $Visuals
@onready var health_component: HealthComponent = $HealthComponent as HealthComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox as HurtboxComponent
@onready var attack_hitbox: HitboxComponent = $AttackHitbox as HitboxComponent
@onready var detection_area: Area2D = $DetectionArea
@onready var attack_area: Area2D = $AttackArea
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var hit_flash: HitFlashComponent = $HitFlashComponent as HitFlashComponent
@onready var enemy_health_bar: EnemyHealthBar = $EnemyHealthBar as EnemyHealthBar
@onready var state_machine: EnemyStateMachine = $StateMachine as EnemyStateMachine

var target: Node2D = null
var facing: int = -1
var attack_sound_gain_db := 0.0
var attack_sound_pitch_variation := -1.0
var is_dead := false
var home_position := Vector2.ZERO
var _target_speed := 0.0
var _attack_cooldown_timer := 0.0
var _contact_damage_cooldown_timer := 0.0
var _base_visuals_scale := Vector2.ONE
var _base_visuals_modulate := Color.WHITE
var _base_visuals_position := Vector2.ZERO
var _pending_hurt_duration := 0.0
var _hurt_visual_tween: Tween
var _influence_controller: EnemyInfluenceController
var _death_generation := 0

func _ready() -> void:
	add_to_group("enemies")
	home_position = global_position
	facing = sign(start_facing) if start_facing != 0 else -1
	if visuals:
		_base_visuals_scale = visuals.scale
		_base_visuals_modulate = visuals.modulate
		_base_visuals_position = visuals.position

	if not stats:
		stats = EnemyStats.new()
	_ensure_influence_controller()

	if stats.use_polished_hurt_response:
		health_component.invincible_after_hit = stats.incoming_hit_invulnerability
	health_component.configure(_get_scaled_max_health())
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

	hurtbox.health_component = health_component
	hurtbox.hurtbox_owner = self
	hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if enemy_health_bar:
		enemy_health_bar.setup(
			health_component,
			hurtbox,
			resets_at_save_points and not is_in_group("bosses")
		)

	attack_hitbox.hitbox_owner = self
	attack_hitbox.damage = _build_attack_damage()

	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)
	attack_area.body_entered.connect(_on_attack_body_entered)
	attack_area.body_exited.connect(_on_attack_body_exited)
	contact_hitbox.area_entered.connect(_on_contact_area_entered)

	update_facing(facing)
	state_machine.initialize(self)

func _physics_process(delta: float) -> void:
	_refresh_target_availability()
	if _influence_controller:
		_influence_controller.physics_process(delta)
		if _influence_controller.is_phasing():
			return
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer -= delta
	if _contact_damage_cooldown_timer > 0.0:
		_contact_damage_cooldown_timer -= delta
	_process_contact_overlaps()

func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += stats.gravity * delta
		velocity.y = min(velocity.y, stats.max_fall_speed)

func move_enemy(delta: float) -> void:
	velocity.x = move_toward(velocity.x, _target_speed, get_acceleration() * delta)
	move_and_slide()

func uses_polished_hurt_response() -> bool:
	return stats != null and stats.use_polished_hurt_response

func begin_polished_hurt_response() -> void:
	set_horizontal_target_speed(0.0)

func update_polished_hurt_motion(delta: float) -> void:
	var deceleration := maxf(0.0, stats.hurt_knockback_deceleration)
	if stats.hurt_motion_uses_gravity:
		apply_gravity(delta)
	else:
		velocity.y = move_toward(velocity.y, 0.0, deceleration * delta)
	velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
	move_and_slide()

func end_polished_hurt_response() -> void:
	pass

func update_attack_motion(delta: float) -> void:
	apply_gravity(delta)
	move_enemy(delta)

func set_horizontal_target_speed(speed: float) -> void:
	_target_speed = speed

func on_patrol_started() -> void:
	if facing == 0:
		facing = -1
	update_facing(facing)

func patrol(_delta: float) -> void:
	var distance_from_home := global_position.x - home_position.x
	var is_moving_past_right_edge := distance_from_home >= patrol_distance and facing > 0
	var is_moving_past_left_edge := distance_from_home <= -patrol_distance and facing < 0
	if is_moving_past_right_edge or is_moving_past_left_edge:
		facing *= -1
		update_facing(facing)

	set_horizontal_target_speed(float(facing) * get_move_speed())

func chase_target(_delta: float) -> void:
	if not target:
		set_horizontal_target_speed(0.0)
		return

	var target_delta_x := target.global_position.x - global_position.x
	var direction: int = facing
	if abs(target_delta_x) > facing_dead_zone:
		direction = int(sign(target_delta_x))
	else:
		set_horizontal_target_speed(0.0)
		return

	if direction == 0:
		direction = facing

	update_facing(direction)
	set_horizontal_target_speed(float(direction) * get_chase_speed())

func can_attack() -> bool:
	return _attack_cooldown_timer <= 0.0 and not is_dead


func play_attack_sound(id: StringName) -> AudioStreamPlayer:
	return AudioManager.play_sfx(id, attack_sound_gain_db, attack_sound_pitch_variation)

func start_attack_cooldown(multiplier: float = 1.0) -> void:
	if not stats:
		return

	_attack_cooldown_timer = maxf(
		_attack_cooldown_timer,
		stats.attack_cooldown * get_attack_cooldown_multiplier() * maxf(0.0, multiplier)
	)

func get_move_speed() -> float:
	return stats.move_speed * (
		_influence_controller.get_move_speed_multiplier()
		if _influence_controller else 1.0
	)

func get_chase_speed() -> float:
	return stats.chase_speed * (
		_influence_controller.get_chase_speed_multiplier()
		if _influence_controller else 1.0
	)

func get_acceleration() -> float:
	return stats.acceleration * (
		_influence_controller.get_acceleration_multiplier()
		if _influence_controller else 1.0
	)

func get_attack_cooldown_multiplier() -> float:
	return (
		_influence_controller.get_attack_cooldown_multiplier()
		if _influence_controller else 1.0
	)

func get_patrol_wait_time() -> float:
	return stats.patrol_wait_time * (
		_influence_controller.get_patrol_wait_multiplier()
		if _influence_controller else 1.0
	)

func get_reposition_speed_multiplier() -> float:
	return (
		_influence_controller.get_reposition_speed_multiplier()
		if _influence_controller else 1.0
	)

func _ensure_influence_controller() -> void:
	if _influence_controller:
		return
	_influence_controller = EnemyInfluenceController.new()
	_influence_controller.name = "EnemyInfluenceController"
	add_child(_influence_controller)
	_influence_controller.configure(self, enemy_influence)

func is_player_in_attack_range() -> bool:
	return target != null and attack_area.get_overlapping_bodies().has(target)

func begin_attack() -> void:
	attack_started.emit()
	set_horizontal_target_speed(0.0)

func activate_attack_hitbox() -> void:
	attack_hitbox.damage = _build_attack_damage()
	attack_hitbox.enable()

func deactivate_attack_hitbox() -> void:
	if attack_hitbox.active:
		attack_hitbox.disable()

func end_attack() -> void:
	deactivate_attack_hitbox()
	attack_finished.emit()

func die() -> void:
	if is_dead:
		return

	_death_generation += 1
	var death_generation := _death_generation
	is_dead = true
	if _influence_controller:
		_influence_controller.on_enemy_death()
	end_attack()
	_stop_hurt_visual_recoil()
	set_physics_process(false)
	hurtbox.set_deferred("monitorable", false)
	detection_area.set_deferred("monitoring", false)
	attack_area.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitoring", false)
	velocity = Vector2.ZERO
	_play_death_collapse()
	await get_tree().create_timer(stats.death_cleanup_delay).timeout
	# A save reset can revive the same instance before this old timer expires.
	if death_generation != _death_generation or not is_dead:
		return
	if resets_at_save_points and not is_in_group("bosses"):
		visible = false
		return
	queue_free()

func dismiss_without_rewards() -> void:
	if is_dead:
		return

	is_dead = true
	if _influence_controller:
		_influence_controller.on_enemy_death()
	end_attack()
	_stop_hurt_visual_recoil()
	set_physics_process(false)
	hurtbox.set_deferred("monitorable", false)
	detection_area.set_deferred("monitoring", false)
	attack_area.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitoring", false)
	velocity = Vector2.ZERO
	AudioManager.play_sfx(&"enemy_death")
	var dismissal_damage := DamageData.new()
	dismissal_damage.knockback = Vector2(float(facing), -0.15)
	_spawn_enemy_death_vfx(dismissal_damage)
	_play_death_collapse()
	await get_tree().create_timer(0.3).timeout
	queue_free()

## Rejoin a moving fight without resetting health, elite stats or status effects.
func rejoin_pursuit(point: Vector2, player: Node2D) -> void:
	if is_dead:
		return
	home_position = point
	global_position = point
	velocity = Vector2.ZERO
	set_horizontal_target_speed(0.0)
	reset_physics_interpolation()
	add_collision_exception_with(player)
	if target != player:
		_release_target()
		_try_acquire_target(player)
	# Leaving Attack runs its normal cleanup. Never cancel an active hit reaction.
	if state_machine.current_state_name != &"Hurt":
		state_machine.transition_to(&"Chase" if target else &"Idle")


func reset_for_save_point() -> void:
	if not resets_at_save_points or is_in_group("bosses"):
		return

	_death_generation += 1
	end_attack()
	is_dead = false
	if _influence_controller:
		_influence_controller.on_enemy_reset()
	target = null
	target_lost.emit()
	if health_component:
		health_component.configure(_get_scaled_max_health())
	if visuals:
		_stop_hurt_visual_recoil()
		visuals.scale = _base_visuals_scale
		visuals.modulate = _base_visuals_modulate
		visuals.position = _base_visuals_position
	visible = true
	set_physics_process(true)
	_attack_cooldown_timer = 0.0
	_contact_damage_cooldown_timer = 0.0
	_target_speed = 0.0
	velocity = Vector2.ZERO
	global_position = home_position
	facing = sign(start_facing) if start_facing != 0 else -1
	update_facing(facing)
	if hurtbox:
		hurtbox.set_deferred("monitorable", true)
	if detection_area:
		detection_area.set_deferred("monitoring", true)
	if attack_area:
		attack_area.set_deferred("monitoring", true)
	if contact_hitbox:
		contact_hitbox.set_deferred("monitoring", true)
	if state_machine:
		state_machine.transition_to(&"Idle")

func update_facing(direction: int) -> void:
	if direction == 0:
		return

	facing = sign(direction)
	if visuals:
		visuals.scale.x = abs(visuals.scale.x) * float(facing)

	attack_hitbox.position.x = abs(attack_hitbox.position.x) * float(facing)
	attack_area.position.x = abs(attack_area.position.x) * float(facing)

func _build_attack_damage() -> DamageData:
	var data := DamageData.new()
	data.amount = _get_scaled_attack_damage()
	data.hitstun = stats.hurt_time
	data.hit_pause = stats.hit_pause
	if stats.use_polished_hurt_response:
		data.screen_shake_strength = stats.screen_shake_strength
		data.screen_shake_duration = 0.08
		data.use_receiver_screen_shake_fallback = false
	data.knockback = Vector2(float(facing) * stats.knockback_strength, -70.0)
	return data

func modify_outgoing_hit_damage(
	damage: DamageData,
	target_hurtbox: HurtboxComponent
) -> DamageData:
	if not damage or not target_hurtbox:
		return damage

	damage.hit_position = _get_hurtbox_feedback_position(target_hurtbox)
	return damage

func _get_hurtbox_feedback_position(target_hurtbox: HurtboxComponent) -> Vector2:
	for child in target_hurtbox.get_children():
		var collision_shape := child as CollisionShape2D
		if collision_shape and not collision_shape.disabled and collision_shape.shape:
			return collision_shape.global_position
	return target_hurtbox.global_position

func _get_scaled_max_health() -> int:
	return EnemyScaling.scale_health(stats.max_health)

func _get_scaled_attack_damage() -> int:
	return EnemyScaling.scale_damage(stats.attack_damage)

func _get_scaled_contact_damage() -> int:
	return EnemyScaling.scale_damage(stats.contact_damage)

func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Enemy movement collides with level geometry, while player damage is
		# handled by the dedicated Area2D hitboxes. Ignoring the player body here
		# prevents CharacterBody2D floor resolution from balancing enemies on the
		# Threadborne's head.
		add_collision_exception_with(body)
		_try_acquire_target(body)

func _on_detection_body_exited(body: Node2D) -> void:
	if body == target:
		_release_target()

func _refresh_target_availability() -> void:
	if target and not _can_target_player(target):
		_release_target()
		set_horizontal_target_speed(0.0)
		if state_machine and state_machine.current_state_name != &"Dead":
			state_machine.transition_to(&"Idle")
		return

	if target or not detection_area or not detection_area.monitoring:
		return
	for body in detection_area.get_overlapping_bodies():
		var candidate := body as Node2D
		if candidate and candidate.is_in_group("player"):
			add_collision_exception_with(candidate)
			if _try_acquire_target(candidate):
				return

func _try_acquire_target(candidate: Node2D) -> bool:
	if target or not _can_target_player(candidate):
		return false
	target = candidate
	target_acquired.emit(target)
	if _influence_controller:
		_influence_controller.on_target_acquired()
	return true

func _can_target_player(candidate: Node2D) -> bool:
	if not candidate or not is_instance_valid(candidate) or not candidate.is_in_group("player"):
		return false
	return not (
		candidate.has_method("is_enemy_targeting_suspended")
		and bool(candidate.call("is_enemy_targeting_suspended"))
	)

func _release_target() -> void:
	if not target:
		return
	target = null
	target_lost.emit()
	if _influence_controller:
		_influence_controller.on_target_lost()

func _on_attack_body_entered(_body: Node2D) -> void:
	pass

func _on_attack_body_exited(_body: Node2D) -> void:
	pass

func _on_contact_area_entered(area: Area2D) -> void:
	_try_contact_hurtbox(area)

func _process_contact_overlaps() -> void:
	if is_dead or not contact_hitbox or not contact_hitbox.monitoring:
		return

	for area in contact_hitbox.get_overlapping_areas():
		if _try_contact_hurtbox(area):
			return

func _try_contact_hurtbox(area: Area2D) -> bool:
	if is_dead:
		return false

	var target_hurtbox := area as HurtboxComponent
	if not target_hurtbox or not target_hurtbox.hurtbox_owner or not target_hurtbox.hurtbox_owner.is_in_group("player"):
		return false

	var target_owner := target_hurtbox.hurtbox_owner
	if (
		target_owner.has_method("is_enemy_targeting_suspended")
		and bool(target_owner.call("is_enemy_targeting_suspended"))
	):
		return true
	if (
		target_owner.has_method("is_dash_contact_phasing")
		and bool(target_owner.call("is_dash_contact_phasing"))
	):
		if target_owner.has_method("stop_dash_on_enemy_contact"):
			target_owner.call("stop_dash_on_enemy_contact", global_position.x)
			return true
	if (
		target_owner.has_method("should_ignore_enemy_contact")
		and bool(target_owner.call("should_ignore_enemy_contact", self))
	):
		return true

	var away_from_enemy := _get_contact_away_direction(target_hurtbox)

	if _contact_damage_cooldown_timer > 0.0:
		return true

	var damage := DamageData.new()
	damage.amount = _get_scaled_contact_damage()
	damage.source = self
	damage.hit_position = global_position
	damage.knockback = Vector2(
		sign(away_from_enemy.x) * stats.contact_knockback_strength,
		-90.0
	)
	damage.hitstun = stats.hurt_time
	damage.hit_pause = stats.hit_pause
	if stats.use_polished_hurt_response:
		damage.screen_shake_strength = stats.screen_shake_strength
		damage.screen_shake_duration = 0.08
		damage.use_receiver_screen_shake_fallback = false

	if target_hurtbox.receive_hit(damage):
		_contact_damage_cooldown_timer = stats.contact_damage_cooldown
		return true

	return false

func _get_contact_away_direction(target_hurtbox: HurtboxComponent) -> Vector2:
	var away_from_enemy := Vector2(float(facing), 0.0)
	if target_hurtbox.hurtbox_owner is Node2D:
		var target_node := target_hurtbox.hurtbox_owner as Node2D
		away_from_enemy = target_node.global_position - global_position
	if away_from_enemy.length() <= 0.01 or abs(away_from_enemy.x) <= 0.01:
		away_from_enemy = Vector2(float(facing), 0.0)
	return away_from_enemy.normalized()

func _on_hurtbox_hit_received(_damage: DamageData) -> void:
	pass

func modify_incoming_health_damage(damage: DamageData) -> DamageData:
	if not damage or not stats:
		return damage

	var knockback_multiplier := maxf(0.0, stats.incoming_knockback_multiplier)
	var hitstun_multiplier := maxf(0.05, stats.incoming_hitstun_multiplier)
	if is_equal_approx(knockback_multiplier, 1.0) and is_equal_approx(hitstun_multiplier, 1.0):
		return damage

	var modified := damage.duplicate_for_hit(
		damage.source,
		damage.hit_position
	)
	modified.knockback *= knockback_multiplier
	if modified.hitstun > 0.0:
		modified.hitstun *= hitstun_multiplier
	elif not is_equal_approx(hitstun_multiplier, 1.0):
		modified.hitstun = stats.hurt_time * hitstun_multiplier
	return modified

func _on_damaged(damage: DamageData) -> void:
	if damage.is_damage_over_time():
		return
	AudioManager.play_sfx(&"enemy_hit")

	if hit_flash:
		hit_flash.flash()

	if health_component.current_health > 0:
		_spawn_enemy_damage_vfx(damage)

	if damage.screen_shake_strength > 0.0:
		CombatFeedback.screen_shake(
			self,
			damage.screen_shake_strength,
			damage.screen_shake_duration
		)
	elif damage.use_receiver_screen_shake_fallback:
		CombatFeedback.screen_shake(self, stats.screen_shake_strength, 0.08)
	CombatFeedback.hit_pause(self, damage.hit_pause)

	var knockback := damage.knockback
	if knockback == Vector2.ZERO and damage.source is Node2D:
		var source_node := damage.source as Node2D
		knockback = (
			Vector2(
				sign(global_position.x - source_node.global_position.x)
					* stats.knockback_strength,
				-70.0
			)
			* stats.incoming_knockback_multiplier
		)

	if not damage.suppress_knockback:
		velocity = knockback
	_play_hurt_visual_recoil(damage)
	start_attack_cooldown(0.45)
	_pending_hurt_duration = (
		damage.hitstun
		if damage.hitstun > 0.0
		else stats.hurt_time
	)

	if state_machine.current_state_name != &"Dead":
		state_machine.transition_to(&"Hurt")

func _on_died(_damage: DamageData) -> void:
	AudioManager.play_sfx(&"enemy_death")
	_spawn_enemy_death_vfx(_damage)
	_drop_thread_knots()
	if state_machine.current_state_name != &"Dead":
		state_machine.transition_to(&"Dead")

func consume_pending_hurt_duration() -> float:
	var duration := _pending_hurt_duration
	_pending_hurt_duration = 0.0
	if duration > 0.0:
		return duration
	return stats.hurt_time if stats else 0.18

func _spawn_enemy_damage_vfx(damage: DamageData) -> void:
	var direction := _get_hit_direction(damage)
	var sprite := _make_one_shot_vfx_sprite(ENEMY_DAMAGE_FRAY_TEXTURE, 0.085)
	_animate_one_shot_vfx_frames(sprite, 0.04)
	sprite.global_position = _get_vfx_origin(damage) + direction * 16.0
	sprite.rotation = direction.angle()
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.88)

	var tween := sprite.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(0.18, 0.18), 0.06).from(Vector2(0.045, 0.045))
	tween.tween_property(sprite, "modulate:a", 0.0, 0.16).set_delay(0.04)
	tween.tween_property(sprite, "position", sprite.position + direction * 22.0, 0.14)
	tween.set_parallel(false)
	tween.tween_callback(sprite.queue_free)

func _spawn_enemy_death_vfx(damage: DamageData) -> void:
	var direction := _get_hit_direction(damage)
	var sprite := _make_one_shot_vfx_sprite(ENEMY_DEATH_UNRAVEL_TEXTURE, 0.12)
	_animate_one_shot_vfx_frames(sprite, 0.075)
	sprite.global_position = global_position + Vector2(0.0, -24.0)
	sprite.rotation = direction.angle() * 0.2
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var tween := sprite.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(0.34, 0.34), 0.2).from(Vector2(0.08, 0.08))
	tween.tween_property(sprite, "modulate:a", 0.95, 0.08)
	tween.tween_property(sprite, "position", sprite.position + direction * 18.0, 0.24)
	tween.set_parallel(false)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.26)
	tween.tween_callback(sprite.queue_free)

func _drop_thread_knots() -> void:
	if not stats or stats.thread_knot_drop_count <= 0:
		return

	var parent := get_parent()
	if not parent:
		return

	var spread_step := PI / float(maxi(stats.thread_knot_drop_count - 1, 1))
	for i in stats.thread_knot_drop_count:
		var pickup := THREAD_KNOT_PICKUP_SCENE.instantiate() as Node2D
		if not pickup:
			continue

		var drop_position := global_position + Vector2(0.0, -24.0)
		var angle := -PI * 0.5 if stats.thread_knot_drop_count == 1 else -PI + spread_step * float(i)
		angle += randf_range(-0.18, 0.18)
		var launch_speed := randf_range(stats.thread_knot_drop_speed_min, stats.thread_knot_drop_speed_max)
		var horizontal_bias := randf_range(-stats.thread_knot_drop_horizontal_bias, stats.thread_knot_drop_horizontal_bias)
		var launch_velocity := Vector2(cos(angle) * launch_speed + horizontal_bias, sin(angle) * launch_speed - stats.thread_knot_drop_upward_bias)
		_add_thread_knot_drop.call_deferred(parent, pickup, drop_position, launch_velocity)

func _add_thread_knot_drop(parent: Node, pickup: Node2D, drop_position: Vector2, launch_velocity: Vector2) -> void:
	if not is_instance_valid(parent) or not is_instance_valid(pickup):
		return

	parent.add_child(pickup)
	pickup.global_position = drop_position
	if pickup.has_method("launch"):
		pickup.call("launch", launch_velocity)

func _make_one_shot_vfx_sprite(texture: Texture2D, start_scale: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.frame = 0
	sprite.scale = Vector2(start_scale, start_scale)
	sprite.z_index = 80

	var parent := get_parent()
	if parent:
		parent.add_child(sprite)
	else:
		add_child(sprite)
	return sprite

func _animate_one_shot_vfx_frames(sprite: Sprite2D, seconds_per_frame: float) -> void:
	var frame_tween := sprite.create_tween()
	frame_tween.tween_property(
		sprite,
		"frame",
		3,
		maxf(0.01, seconds_per_frame) * 3.0
	).from(0)

func _get_vfx_origin(damage: DamageData) -> Vector2:
	if damage.hit_position != Vector2.ZERO:
		return damage.hit_position
	return global_position + Vector2(0.0, -24.0)

func _get_hit_direction(damage: DamageData) -> Vector2:
	if damage.knockback.length() > 0.01:
		return damage.knockback.normalized()
	if damage.source is Node2D:
		var source_node := damage.source as Node2D
		var from_source := global_position - source_node.global_position
		if from_source.length() > 0.01:
			return from_source.normalized()
	return Vector2(float(facing), -0.15).normalized()

func _play_hurt_visual_recoil(damage: DamageData) -> void:
	if (
		not uses_polished_hurt_response()
		or not visuals
		or stats.hurt_visual_recoil_distance <= 0.0
	):
		return

	_stop_hurt_visual_recoil()
	var direction := _get_hit_direction(damage)
	var duration := maxf(0.02, stats.hurt_visual_recoil_duration)
	var recoil_duration := minf(duration * 0.32, 0.05)
	var return_duration := maxf(0.01, duration - recoil_duration)
	var recoil_offset := direction * stats.hurt_visual_recoil_distance

	_hurt_visual_tween = visuals.create_tween()
	_hurt_visual_tween.tween_property(
		visuals,
		"position",
		_base_visuals_position + recoil_offset,
		recoil_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hurt_visual_tween.tween_property(
		visuals,
		"position",
		_base_visuals_position,
		return_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _stop_hurt_visual_recoil() -> void:
	if _hurt_visual_tween and _hurt_visual_tween.is_valid():
		_hurt_visual_tween.kill()
	_hurt_visual_tween = null
	if visuals:
		visuals.position = _base_visuals_position

func _play_death_collapse() -> void:
	if not visuals:
		return

	var tween := visuals.create_tween()
	tween.set_parallel(true)
	tween.tween_property(visuals, "scale", Vector2(0.12 * float(facing), 0.02), 0.18)
	tween.tween_property(visuals, "modulate:a", 0.0, 0.18)
