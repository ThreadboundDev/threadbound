extends Area2D
## Reveals the workshop when the player walks or jumps in from either side.

@onready var facade: Sprite2D = $Facade

var occupants: Array[Node2D] = []
var facade_tween: Tween


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player") and not occupants.has(body):
		occupants.append(body)
		_fade_facade(0.0)


func _on_body_exited(body: Node2D) -> void:
	if not occupants.has(body):
		return
	occupants.erase(body)
	if occupants.is_empty():
		_fade_facade(1.0)


func _fade_facade(alpha: float) -> void:
	if facade_tween:
		facade_tween.kill()
	facade_tween = create_tween()
	facade_tween.tween_property(facade, "modulate:a", alpha, 0.22)
