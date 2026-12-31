extends Area2D
class_name YellowPortal

static var _teleport_locks: Dictionary = {}

## World-space direction into the room. Zero preserves older free-standing portals.
@export var exit_normal := Vector2.ZERO
@export var portal_id := 1
@export var sequence_index := 0
@export var required_thread: StringName = &""
@export var teleport_cooldown := 0.45
@export var arrival_velocity_multiplier := 1.0
@export var animation_speed := 8.0
@export var prompt_action_text := "Teleport"

@onready var portal_sprite: AnimatedSprite2D = $PortalSprite as AnimatedSprite2D
@onready var exit_point: Marker2D = $ExitPoint as Marker2D
@onready var prompt_label: Label = $PromptLabel as Label

var _nearby_player: Node = null

func _ready() -> void:
	if exit_normal != Vector2.ZERO:
		var normal := exit_normal.normalized()
		exit_point.global_position = global_position + normal * 185.0
		portal_sprite.z_index = 1
		portal_sprite.scale.x *= 0.52
		portal_sprite.global_position = global_position + normal * 12.0
		var glow := $WallGlow as Sprite2D
		glow.show()
		glow.global_position = global_position + normal * 38.0
		var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(glow, "modulate:a", 0.55, 0.85)
		pulse.tween_property(glow, "modulate:a", 1.0, 0.85)
		prompt_label.rotation = -global_rotation
		prompt_label.global_position = global_position + normal * 155.0 - prompt_label.size * 0.5
	add_to_group("yellow_portals")
	add_to_group("interaction_prompt_owners")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not DemoProgress.threads_changed.is_connected(_update_lock_state):
		DemoProgress.threads_changed.connect(_update_lock_state, CONNECT_DEFERRED)
	if portal_sprite:
		portal_sprite.speed_scale = animation_speed
		portal_sprite.play(&"idle")
	var input_manager := get_node_or_null("/root/InputBindingManager")
	if input_manager and input_manager.has_signal("bindings_changed"):
		input_manager.bindings_changed.connect(_refresh_prompt_label)
	_refresh_prompt_label()
	_update_lock_state()

func get_exit_global_position() -> Vector2:
	return exit_point.global_position if exit_point else global_position

func _on_body_entered(body: Node) -> void:
	if not _is_unlocked() or not body.is_in_group("player"):
		return
	if exit_normal == Vector2.ZERO and _is_body_locked(body):
		return
	_nearby_player = body
	_refresh_prompt_label()
	if prompt_label:
		prompt_label.visible = true
	if body.has_method("_on_interactable_entered"):
		body._on_interactable_entered(self)
	# Only enter on approach. Landing after an exit must not start a return trip.
	if exit_normal != Vector2.ZERO and body is CharacterBody2D and body.velocity.dot(exit_normal) < -10.0:
		interact.call_deferred(body)

# A tangential approach can enter the trigger before pressing into the
# recess. Recheck the inner band after any arrival lock has expired.
func _physics_process(_delta: float) -> void:
	if exit_normal == Vector2.ZERO or not is_instance_valid(_nearby_player):
		return
	var body := _nearby_player as CharacterBody2D
	if not body or not overlaps_body(body) or _is_body_locked(body):
		return
	var normal := exit_normal.normalized()
	var distance := (body.global_position - global_position).dot(normal)
	if distance <= 66.0 + 32.0 * absf(normal.y):
		interact(body)

func _on_body_exited(body: Node) -> void:
	if body != _nearby_player:
		return
	if prompt_label:
		prompt_label.visible = false
	if body.has_method("_on_interactable_exited"):
		body._on_interactable_exited(self)
	_nearby_player = null

func interact(interacting_player: Node) -> void:
	if interacting_player != _nearby_player or not _is_unlocked() or _is_body_locked(interacting_player):
		return

	var destination := _find_destination_portal()
	if not destination:
		return

	_lock_body(interacting_player)
	_teleport_body(interacting_player, destination)

func refresh_interaction_prompt() -> void:
	_refresh_prompt_label()

func _refresh_prompt_label() -> void:
	if prompt_label:
		InteractionPromptFormatter.apply_interact_prompt(prompt_label, prompt_action_text)

func _find_destination_portal() -> YellowPortal:
	var matching_portals: Array[YellowPortal] = []
	for node in get_tree().get_nodes_in_group("yellow_portals"):
		var portal := node as YellowPortal
		if portal and portal.portal_id == portal_id and portal._is_unlocked():
			matching_portals.append(portal)

	if matching_portals.size() <= 1:
		return null

	matching_portals.sort_custom(_sort_portals)
	var current_index := matching_portals.find(self)
	if current_index < 0:
		return null

	return matching_portals[(current_index + 1) % matching_portals.size()]

func _sort_portals(a: YellowPortal, b: YellowPortal) -> bool:
	if a.sequence_index == b.sequence_index:
		return a.get_index() < b.get_index()

	return a.sequence_index < b.sequence_index

func _teleport_body(body: Node, destination: YellowPortal) -> void:
	var body_2d := body as Node2D
	if not body_2d:
		return

	var character_body := body as CharacterBody2D
	var body_velocity := character_body.velocity if character_body else Vector2.ZERO
	body_2d.global_position = destination.get_exit_global_position()
	if character_body:
		if destination.exit_normal != Vector2.ZERO:
			var normal := destination.exit_normal.normalized()
			body_velocity -= normal * minf(0.0, body_velocity.dot(normal))
		character_body.velocity = body_velocity * arrival_velocity_multiplier
	body_2d.reset_physics_interpolation()
	var camera := get_viewport().get_camera_2d()
	if destination.exit_normal != Vector2.ZERO and camera and camera.has_method("resume_player_follow"):
		camera.call("resume_player_follow")

func _is_body_locked(body: Node) -> bool:
	var body_id := body.get_instance_id()
	var unlock_time_msec := int(_teleport_locks.get(body_id, 0))
	if Time.get_ticks_msec() < unlock_time_msec:
		return true

	_teleport_locks.erase(body_id)
	return false

func _lock_body(body: Node) -> void:
	var lock_msec := int(maxf(0.0, teleport_cooldown) * 1000.0)
	_teleport_locks[body.get_instance_id()] = Time.get_ticks_msec() + lock_msec

func _is_unlocked() -> bool:
	return String(required_thread).is_empty() or DemoProgress.has_thread(required_thread)

func _update_lock_state() -> void:
	var unlocked := _is_unlocked()
	visible = unlocked
	monitoring = unlocked
	monitorable = unlocked
	if prompt_label:
		prompt_label.visible = unlocked and _nearby_player != null
