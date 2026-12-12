class_name Snagback
extends EnemyBase

enum ChargePhase { NONE, WINDUP, CHARGE, IMPACT, RECOVERY }

const WALK_FRAMES := 16
const CHARGE_FRAMES := 16
const COLLISION_FRAME_ENDS := [0.04, 0.08, 0.12, 0.16, 0.22, 0.28, 0.35, 0.43, 0.52, 0.65, 0.80]

@export var charge_speed := 650.0
@export var charge_duration := 1.0
@export var wall_stun_duration := 1.0
@export var walk_texture: Texture2D
@export var charge_texture: Texture2D
@export var collision_texture: Texture2D
@export var walk_frame_offsets := PackedVector2Array()
@export var charge_frame_offsets := PackedVector2Array()
@export var walk_ground_y := 333.0
@export var charge_ground_y := 350.0
@export var collision_ground_y := 354.0

@onready var sprite: Sprite2D = $Visuals/Sprite2D

var charge_phase := ChargePhase.NONE
var _phase_time := 0.0
var _charge_direction := 1
var _animation_time := 0.0
var _animation := &""
var _wall_stun_left := 0.0
var _frame_offsets := PackedVector2Array()


func _ready() -> void:
	super._ready()
	add_to_group("snagbacks")
	_play_animation(&"walk")


func _physics_process(delta: float) -> void:
	_wall_stun_left = maxf(0.0, _wall_stun_left - delta)
	if _wall_stun_left == 0.0 and charge_phase == ChargePhase.NONE and _animation == &"collision":
		_play_animation(&"walk")
	super._physics_process(delta)


func can_attack() -> bool:
	return _wall_stun_left <= 0.0 and super.can_attack()


func set_horizontal_target_speed(speed: float) -> void:
	super.set_horizontal_target_speed(0.0 if _wall_stun_left > 0.0 else speed)


func reset_for_save_point() -> void:
	if not resets_at_save_points or is_in_group("bosses"):
		return
	_wall_stun_left = 0.0
	super.reset_for_save_point()


func _process(delta: float) -> void:
	if is_dead:
		return
	var playback_speed := 1.0
	if _animation == &"walk":
		playback_speed = absf(velocity.x) / maxf(get_move_speed(), 1.0)
	_animation_time += delta * playback_speed
	match _animation:
		&"charge":
			sprite.frame = int(_animation_time * 32.0) % CHARGE_FRAMES
		&"collision":
			# The last crouch holds through the wall-stun window.
			sprite.frame = 0
			for boundary in COLLISION_FRAME_ENDS:
				if _animation_time >= boundary:
					sprite.frame += 1
		&"walk":
			if absf(velocity.x) > 5.0:
				sprite.frame = int(_animation_time * 16.0) % WALK_FRAMES
			else:
				sprite.frame = 0
				_animation_time = 0.0
	_apply_frame_offset()


func is_charge_armored() -> bool:
	return not is_dead and charge_phase in [ChargePhase.WINDUP, ChargePhase.CHARGE]


func _on_damaged(damage: DamageData) -> void:
	if not is_charge_armored():
		super._on_damaged(damage)
		return
	# HealthComponent already applies HP loss and damage numbers. Keep the
	# committed attack moving through hits, including during its brace.
	AudioManager.play_sfx(&"enemy_hit")
	if hit_flash:
		hit_flash.flash()
	if health_component.current_health > 0:
		_spawn_enemy_damage_vfx(damage)


func begin_attack() -> void:
	super.begin_attack()
	_charge_direction = facing
	charge_phase = ChargePhase.WINDUP
	_phase_time = 0.0
	velocity.x = 0.0
	_play_animation(&"brace")


func activate_attack_hitbox() -> void:
	if charge_phase != ChargePhase.WINDUP or is_dead:
		return
	charge_phase = ChargePhase.CHARGE
	_phase_time = 0.0
	velocity.x = float(_charge_direction) * charge_speed
	super.activate_attack_hitbox()
	_play_animation(&"charge")


func update_attack_motion(delta: float) -> void:
	_phase_time += delta
	apply_gravity(delta)
	if charge_phase == ChargePhase.CHARGE:
		# Direction is committed at the start of the brace, even if the player crosses us.
		velocity.x = float(_charge_direction) * charge_speed
		move_and_slide()
		for index in get_slide_collision_count():
			var collision := get_slide_collision(index)
			if collision.get_collider() is EnemyBase:
				continue
			if collision.get_normal().x * _charge_direction < -0.7:
				_finish_charge(true, collision.get_position())
				return
		if _phase_time >= charge_duration:
			_finish_charge(false)
		return
	var deceleration := 650.0 if charge_phase == ChargePhase.IMPACT else get_acceleration()
	velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
	move_and_slide()


func _finish_charge(hit_wall: bool, wall_position := Vector2.ZERO) -> void:
	deactivate_attack_hitbox()
	set_horizontal_target_speed(0.0)
	_phase_time = 0.0
	if hit_wall:
		_wall_stun_left = wall_stun_duration
		charge_phase = ChargePhase.IMPACT
		velocity.x = -float(_charge_direction) * 260.0
		velocity.y = -90.0
		_play_animation(&"collision")
		_play_wall_impact(wall_position)
	else:
		charge_phase = ChargePhase.RECOVERY
		velocity.x = 0.0
		_play_animation(&"brace")


func _play_wall_impact(wall_position: Vector2) -> void:
	AudioManager.play_sfx(&"enemy_stomp_attack_heavy")
	CombatFeedback.screen_shake(self, 4.0, 0.12)
	CombatFeedback.hit_pause(self, 0.035)
	var puff_gradient := Gradient.new()
	puff_gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var puff := GradientTexture2D.new()
	puff.gradient = puff_gradient
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1, 0.5)
	var dust := Node2D.new()
	dust.name = "SnagbackImpactDust"
	dust.z_index = 24
	get_parent().add_child(dust)
	dust.global_position = Vector2(wall_position.x, global_position.y - 60.0 * absf(visuals.scale.y))
	for index in 8:
		var particle := Sprite2D.new()
		particle.texture = puff
		particle.modulate = Color(0.9, 0.82, 0.68, 0.9)
		particle.position.y = randf_range(-18.0, 18.0)
		particle.scale = Vector2.ONE * randf_range(0.25, 0.4)
		dust.add_child(particle)
		var destination := particle.position + Vector2(-float(_charge_direction) * randf_range(30.0, 75.0), -randf_range(15.0, 55.0))
		var duration := randf_range(0.35, 0.6)
		var tween := particle.create_tween().set_parallel(true)
		tween.tween_property(particle, "position", destination, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "scale", particle.scale * 1.8, duration)
		tween.tween_property(particle, "modulate:a", 0.0, duration)
	var cleanup := dust.create_tween()
	cleanup.tween_interval(0.65)
	cleanup.tween_callback(dust.queue_free)


func is_attack_active_complete() -> bool:
	return charge_phase in [ChargePhase.IMPACT, ChargePhase.RECOVERY]


func is_attack_sequence_complete() -> bool:
	if charge_phase == ChargePhase.IMPACT:
		return _phase_time >= wall_stun_duration
	return charge_phase == ChargePhase.RECOVERY and _phase_time >= stats.attack_recovery


func end_attack() -> void:
	super.end_attack()
	charge_phase = ChargePhase.NONE
	_phase_time = 0.0
	set_horizontal_target_speed(0.0)
	# Preserve incoming knockback when Hurt interrupts the attack.
	if is_instance_valid(sprite) and not is_dead:
		_play_animation(&"collision" if _wall_stun_left > 0.0 else &"walk")


func _try_contact_hurtbox(area: Area2D) -> bool:
	# The active charge uses its dedicated damage hitbox. A wall stun is punishable.
	if charge_phase == ChargePhase.CHARGE or _wall_stun_left > 0.0:
		return false
	return super._try_contact_hurtbox(area)


func _play_animation(animation: StringName) -> void:
	if _animation == animation:
		return
	_animation = animation
	_animation_time = 0.0
	sprite.frame = 0
	sprite.hframes = 4
	sprite.vframes = 4
	var ground_y := charge_ground_y
	match animation:
		&"charge", &"brace":
			sprite.texture = charge_texture
			_frame_offsets = charge_frame_offsets
		&"collision":
			sprite.vframes = 3
			sprite.texture = collision_texture
			_frame_offsets = PackedVector2Array()
			ground_y = collision_ground_y
		_:
			sprite.texture = walk_texture
			_frame_offsets = walk_frame_offsets
			ground_y = walk_ground_y
	var cell_size := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	sprite.scale = Vector2.ONE * (222.0 / cell_size.x)
	sprite.position.y = -(ground_y - cell_size.y * 0.5) * sprite.scale.y
	_apply_frame_offset()


func _apply_frame_offset() -> void:
	sprite.offset = _frame_offsets[sprite.frame] if sprite.frame < _frame_offsets.size() else Vector2.ZERO
