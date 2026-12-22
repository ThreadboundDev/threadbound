extends Node2D

const STARTS: Array[Vector2] = [
	Vector2(-960, 2750),
	Vector2(-5882, -1350),
	Vector2(4856, -1860),
	Vector2(-5122, 696),
	Vector2(4896, 3498),
]

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D

var stop_index := 0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).physical_keycode
	if key < KEY_F1 or key > KEY_F5:
		return
	go_to_stop(key - KEY_F1)
	get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if player.global_position.y > 5550:
		go_to_stop(stop_index)


func go_to_stop(index: int) -> void:
	stop_index = index
	player.velocity = Vector2.ZERO
	player.global_position = STARTS[index]
	player.reset_physics_interpolation()
	camera.reset_smoothing()
