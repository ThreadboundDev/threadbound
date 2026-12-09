extends CharacterBody2D

signal defeated

enum Role { FLYER, BUMPER, BELL }
enum Phase { SEEK, WINDUP, STRIKE, RECOVER }

const TERRAIN_MASK := 1
const GRAVITY := 1800.0
const SHOT_RANGE := 780.0
const BELL_RADIUS := 235.0
const ENEMY_COLORS := [Color("#c397ff"), Color("#fb796d"), Color("#f2bb60")]

@export var role: Role = Role.BUMPER
@export var dock_guard := false

@onready var health: HealthComponent = $HealthComponent
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

var player: CharacterBody2D
var phase := Phase.SEEK
var phase_time := 0.0
var home := Vector2.ZERO
var aim_direction := Vector2.RIGHT
var size := Vector2.ZERO
var hit_attempted := false
var flash_time := 0.0
var stagger_time := 0.0
var age := 0.0
var shot_preview := Vector2.ZERO


func _ready() -> void:
	home = global_position
	match role:
		Role.FLYER:
			size = Vector2(88, 68)
			health.configure(46)
		Role.BUMPER:
			size = Vector2(92, 66)
			health.configure(60)
		Role.BELL:
			size = Vector2(154, 126) if dock_guard else Vector2(104, 92)
			health.configure(120 if dock_guard else 72)
	body_shape.shape = RectangleShape2D.new()
	(body_shape.shape as RectangleShape2D).size = size
	hurt_shape.shape = body_shape.shape
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or health.is_dead:
		return

	age += delta
	phase_time -= delta
	flash_time = maxf(0.0, flash_time - delta)
	stagger_time = maxf(0.0, stagger_time - delta)
	if role != Role.FLYER:
		velocity.y += GRAVITY * delta

	if stagger_time > 0.0:
		velocity.x = 0.0
	elif phase == Phase.SEEK:
		_seek()
	elif phase == Phase.WINDUP and phase_time <= 0.0:
		_start_strike()
	elif phase == Phase.STRIKE:
		_strike()
	elif phase == Phase.RECOVER and phase_time <= 0.0:
		phase = Phase.SEEK

	move_and_slide()
	if role == Role.FLYER and phase in [Phase.WINDUP, Phase.STRIKE]:
		shot_preview = to_local(_shot_end())
	queue_redraw()


func _seek() -> void:
	var offset := player.global_position - global_position
	match role:
		Role.FLYER:
			var side := 1.0 if offset.x >= 0.0 else -1.0
			var hover := player.global_position + Vector2(-side * 310.0, -145.0)
			hover.x = clampf(hover.x, home.x - 390.0, home.x + 390.0)
			hover.y = clampf(hover.y, home.y - 190.0, home.y + 160.0)
			hover.y += sin(age * 4.0) * 20.0
			velocity = ((hover - global_position) * 2.2).limit_length(215.0)
			var target := _player_hit_position()
			if global_position.distance_to(target) < 660.0 and _terrain_ray(global_position, target).is_empty():
				aim_direction = global_position.direction_to(target)
				_begin_windup(0.72)
		Role.BUMPER:
			var side := signf(offset.x)
			if not is_zero_approx(side):
				aim_direction = Vector2(side, 0.0)
			velocity.x = side * 156.0 if _can_step(side, 56.0) else 0.0
			if is_on_floor() and absf(offset.x) < 310.0 and absf(offset.y) < 94.0 and _can_step(side, 58.0):
				_begin_windup(0.42)
		Role.BELL:
			if is_on_floor() and absf(offset.x) < _bell_radius() + 55.0 and absf(offset.y) < 138.0:
				_begin_windup(0.84)


func _begin_windup(duration: float) -> void:
	phase = Phase.WINDUP
	phase_time = duration
	velocity.x = 0.0
	if role == Role.FLYER:
		velocity.y = 0.0


func _start_strike() -> void:
	phase = Phase.STRIKE
	phase_time = 0.36 if role == Role.BUMPER else 0.16
	hit_attempted = false
	_strike()


func _strike() -> void:
	if phase_time <= 0.0:
		phase = Phase.RECOVER
		phase_time = 0.76 if role == Role.BUMPER else 1.15
		velocity.x = 0.0
		return

	var target := _player_hit_position()
	match role:
		Role.FLYER:
			if not hit_attempted:
				var line_point := Geometry2D.get_closest_point_to_segment(target, global_position, _shot_end())
				if target.distance_to(line_point) < 33.0 and _terrain_ray(global_position, target).is_empty():
					_hit_player(11, aim_direction * 160.0)
				hit_attempted = true
		Role.BUMPER:
			velocity.x = aim_direction.x * 620.0 if _can_step(aim_direction.x, 58.0) else 0.0
			if not hit_attempted and absf(target.x - global_position.x) < 76.0 and absf(target.y - global_position.y) < 57.0:
				if _terrain_ray(global_position, target).is_empty():
					_hit_player(15, Vector2(aim_direction.x * 285.0, -110.0))
					hit_attempted = true
		Role.BELL:
			if not hit_attempted:
				var foot_y := global_position.y + size.y * 0.5
				if absf(target.x - global_position.x) <= _bell_radius() and target.y >= foot_y - 86.0 and target.y < foot_y + 12.0:
					if _terrain_ray(global_position, target).is_empty():
						var side := 1.0 if target.x >= global_position.x else -1.0
						_hit_player(19, Vector2(side * 220.0, -170.0))
				hit_attempted = true


func _hit_player(amount: int, knockback: Vector2) -> void:
	var hurtbox := player.get_node("Hurtbox") as HurtboxComponent
	var damage := DamageData.new()
	damage.source = self
	damage.amount = amount
	damage.hit_position = hurtbox.global_position
	damage.knockback = knockback
	damage.hit_pause = 0.0
	hurtbox.receive_hit(damage)


func _terrain_ray(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to, TERRAIN_MASK, [get_rid(), player.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query)


func _can_step(side: float, distance: float) -> bool:
	if is_zero_approx(side):
		return true
	var ahead := global_position + Vector2(side * distance, 0.0)
	return _terrain_ray(global_position, ahead).is_empty() and not _terrain_ray(ahead, ahead + Vector2(0, size.y * 0.5 + 30.0)).is_empty()


func _shot_end() -> Vector2:
	var target := global_position + aim_direction * SHOT_RANGE
	var wall := _terrain_ray(global_position, target)
	return wall.get("position", target)


func _bell_radius() -> float:
	return BELL_RADIUS + 35.0 if dock_guard else BELL_RADIUS


func _player_hit_position() -> Vector2:
	return (player.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).global_position


func _on_damaged(_damage: DamageData) -> void:
	flash_time = 0.12
	# Hits briefly stop the bumper's approach.
	if role == Role.BUMPER and phase == Phase.SEEK:
		stagger_time = 0.13


func _on_died(_damage: DamageData) -> void:
	defeated.emit()
	hide()
	queue_free()


func _draw() -> void:
	if size == Vector2.ZERO or health.is_dead:
		return

	var color: Color = ENEMY_COLORS[role]
	if flash_time > 0.0:
		color = Color.WHITE
	var outline := color.lightened(0.30)
	var body := Rect2(-size * 0.5, size)
	match role:
		Role.FLYER:
			var points := PackedVector2Array([Vector2(-62, -8), Vector2(-22, -14), Vector2(0, -37), Vector2(22, -14), Vector2(62, -8), Vector2(37, 18), Vector2(0, 31), Vector2(-37, 18)])
			draw_colored_polygon(points, color)
			points.append(points[0])
			draw_polyline(points, outline, 3.0, true)
			draw_circle(Vector2.ZERO, 12.0, Color("#281f40"))
		Role.BUMPER:
			draw_rect(body, color)
			draw_rect(body, outline, false, 3.0)
			var side := aim_direction.x
			var arrow := PackedVector2Array([Vector2(-14 * side, -13), Vector2(16 * side, 0), Vector2(-14 * side, 13)])
			draw_colored_polygon(arrow, Color("#492832"))
		Role.BELL:
			var top := -size.y * 0.5
			var points := PackedVector2Array([Vector2(-size.x * 0.5, -top), Vector2(-size.x * 0.30, top), Vector2(size.x * 0.30, top), Vector2(size.x * 0.5, -top)])
			draw_colored_polygon(points, color)
			points.append(points[0])
			draw_polyline(points, outline, 3.0, true)
			draw_circle(Vector2(0, size.y * 0.12), 13.0, Color("#543b2a"))

	if phase == Phase.WINDUP or phase == Phase.STRIKE:
		_draw_attack_cue()
	var health_ratio := float(health.current_health) / float(health.max_health)
	draw_rect(Rect2(-30, -size.y * 0.5 - 15, 60, 5), Color("#242333"))
	draw_rect(Rect2(-30, -size.y * 0.5 - 15, 60 * health_ratio, 5), outline)


func _draw_attack_cue() -> void:
	var striking := phase == Phase.STRIKE
	var cue := Color("#fff1bc") if striking else Color("#f58c91")
	match role:
		Role.FLYER:
			draw_line(Vector2.ZERO, shot_preview, cue, 9.0 if striking else 3.0, true)
		Role.BUMPER:
			var y := size.y * 0.45
			draw_line(Vector2(0, y), Vector2(220.0 * aim_direction.x, y), cue, 5.0, true)
		Role.BELL:
			var y := size.y * 0.5 - 3.0
			var reach := _bell_radius()
			draw_line(Vector2(-reach, y), Vector2(reach, y), cue, 12.0 if striking else 4.0, true)
			draw_arc(Vector2(0, y), minf(phase_time * 115.0 + 60.0, reach), PI, TAU, 28, cue, 3.0, true)
