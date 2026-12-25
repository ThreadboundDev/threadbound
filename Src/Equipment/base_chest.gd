class_name BaseChest
extends BaseEquipment

@export var dash_speed: float = 1150.0
@export var dash_duration: float = 0.30
@export var dash_cooldown: float = 0.65
@export var dash_iframe_grace: float = 0.06

var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: int = 1
var _water_dash_direction := Vector2.ZERO
var _active_dash_speed := 0.0

func _init(_player = null):
	super(_player)
	slot_name = "Chest"

# Use the ActionState from BaseEquipment
func handle_secondary(_delta: float, state: ActionState) -> void:
	if state == ActionState.PRESSED:
		_start_dash()

func _start_dash() -> bool:
	if not player or is_dashing:
		return false
	var free_followup: bool = player.has_method("can_use_free_roll") and player.can_use_free_roll()
	if dash_cooldown_timer > 0.0 and not free_followup:
		return false
	if player.has_method("can_start_dash") and not player.can_start_dash():
		return false
	if not free_followup and player.has_method("spend_action_points") and not player.spend_action_points(1):
		return false
	var requested_direction: int = player.last_direction if player.last_direction != 0 else 1
	if player.has_method("get_dash_direction_intent"):
		requested_direction = int(player.get_dash_direction_intent())
	dash_direction = signi(requested_direction) if requested_direction != 0 else 1
	_water_dash_direction = Vector2.ZERO
	if player.is_inside_tree() and player.has_method("is_in_prototype_water") and player.is_in_prototype_water():
		_water_dash_direction = player.get_water_dash_direction_intent()
		# A vertical dash preserves facing; recent horizontal input must not add
		# a sideways component to a currently held up/down direction.
		dash_direction = int(signf(_water_dash_direction.x)) if not is_zero_approx(_water_dash_direction.x) else player.last_direction
	if player.has_method("prepare_for_dash"):
		player.prepare_for_dash(dash_direction)

	var duration := dash_duration
	if player.has_method("get_dash_duration"):
		duration = player.get_dash_duration(dash_duration)
	_active_dash_speed = dash_speed
	if player.has_method("get_dash_travel_speed"):
		_active_dash_speed = player.get_dash_travel_speed(dash_speed)
	is_dashing = true
	dash_timer = duration
	if not free_followup:
		dash_cooldown_timer = player.get_roll_cooldown() if player.has_method("get_roll_cooldown") else dash_cooldown
	if player.has_method("on_roll_started"):
		player.on_roll_started(free_followup)
	AudioManager.play_sfx(&"player_dash_evade")
	if player.has_method("start_dash_iframe"):
		player.start_dash_iframe(
			duration + maxf(0.0, dash_iframe_grace),
			_water_dash_direction if not _water_dash_direction.is_zero_approx() else Vector2(float(dash_direction), 0.0)
		)
	if player.has_method("report_momentum_action"):
		player.report_momentum_action(&"Dash")
	return true

func process_passive(delta: float) -> void:
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	if is_dashing:
		dash_timer = maxf(0.0, dash_timer - delta)
		var speed_multiplier: float = player.get_momentum_dash_speed_multiplier() if player.has_method("get_momentum_dash_speed_multiplier") else 1.0
		if not _water_dash_direction.is_zero_approx():
			if player.is_in_prototype_water():
				player.velocity = _water_dash_direction * _active_dash_speed * speed_multiplier
			# After a breach, the existing launch/gravity controller owns velocity.
			# Do not inject facing-based horizontal speed into an upward exit.
		else:
			player.velocity.x = dash_direction * _active_dash_speed * speed_multiplier
		
		if dash_timer <= 0.0:
			is_dashing = false

func stop_dash_on_enemy_contact() -> void:
	if not is_dashing:
		return
	is_dashing = false
	dash_timer = 0.0
	if player:
		if not _water_dash_direction.is_zero_approx():
			player.velocity = Vector2.ZERO
		else:
			player.velocity.x = 0.0

func get_dash_cooldown_remaining() -> float:
	return dash_cooldown_timer

func is_dash_active() -> bool:
	return is_dashing
