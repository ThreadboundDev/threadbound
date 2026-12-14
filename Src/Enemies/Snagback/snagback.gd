class_name Snagback
extends EnemyBase

enum ChargePhase { NONE, WINDUP, CHARGE, IMPACT, RECOVERY }

const CHARGE_FRAMES := 16
const CHARGE_FPS := 32.0
const CHARGE_GROUND_Y := 248.0

@export var charge_speed := 480.0
@export var charge_duration := 1.15
@export var wall_stun_duration := 1.0
@export var charge_texture: Texture2D
@export var collision_texture: Texture2D
@export var charge_frame_offsets := PackedVector2Array()

@onready var sprite: Sprite2D = $Visuals/Sprite2D

var charge_phase := ChargePhase.NONE
var _phase_time := 0.0
var _charge_direction := 1
var _animation_time := 0.0
var _animation := &""
var _wall_stun_left := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("snagbacks")
	_play_animation(&"move")


func _physics_process(delta: float) -> void:
	_wall_stun_left = maxf(0.0, _wall_stun_left - delta)
	if _wall_stun_left == 0.0 and charge_phase == ChargePhase.NONE and _animation == &"collision":
		_play_animation(&"move")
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
	var playback := 1.0
	if _animation == &"move":
		playback = absf(velocity.x) / maxf(get_move_speed(), 1.0)
	_animation_time += delta * playback
	match _animation:
		&"charge":
			sprite.frame = int(_animation_time * CHARGE_FPS) % CHARGE_FRAMES
		&"collision":
			# The last crouch holds through the wall-stun window.
			var boundaries := [0.10, 0.17, 0.26, 0.37, 0.48, 0.63, 0.81]
			sprite.frame = 0
			for boundary in boundaries:
				if _animation_time >= boundary:
					sprite.frame += 1
		&"move":
			if absf(velocity.x) > 5.0:
				sprite.frame = int(_animation_time * CHARGE_FPS) % CHARGE_FRAMES
			else:
				sprite.frame = 0
				_animation_time = 0.0
	_apply_frame_offset()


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
				_finish_charge(true)
				return
		if _phase_time >= charge_duration:
			_finish_charge(false)
		return
	velocity.x = move_toward(velocity.x, 0.0, get_acceleration() * delta)
	move_and_slide()


func _finish_charge(hit_wall: bool) -> void:
	deactivate_attack_hitbox()
	set_horizontal_target_speed(0.0)
	_phase_time = 0.0
	if hit_wall:
		_wall_stun_left = wall_stun_duration
		charge_phase = ChargePhase.IMPACT
		velocity.x = -float(_charge_direction) * 85.0
		_play_animation(&"collision")
	else:
		charge_phase = ChargePhase.RECOVERY
		velocity.x = 0.0
		_play_animation(&"brace")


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
		_play_animation(&"collision" if _wall_stun_left > 0.0 else &"move")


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
	if animation == &"collision":
		sprite.vframes = 2
		sprite.texture = collision_texture
		sprite.scale = Vector2(0.5, 0.5)
		sprite.position.y = -66.0
	else:
		sprite.vframes = 4
		sprite.texture = charge_texture
		var cell_size := charge_texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		sprite.scale = Vector2.ONE * (222.0 / cell_size.x)
		sprite.position.y = -(CHARGE_GROUND_Y - cell_size.y * 0.5) * sprite.scale.y
	_apply_frame_offset()


func _apply_frame_offset() -> void:
	sprite.offset = charge_frame_offsets[sprite.frame] if _animation != &"collision" and sprite.frame < charge_frame_offsets.size() else Vector2.ZERO
