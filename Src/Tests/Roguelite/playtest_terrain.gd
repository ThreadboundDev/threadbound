@tool
extends StaticBody2D

@export var fill := Color("#273449"):
	set(value):
		fill = value
		queue_redraw()
@export var lip := Color("#728a9e"):
	set(value):
		lip = value
		queue_redraw()

var last_polygon := PackedVector2Array()

@onready var collision: CollisionPolygon2D = $CollisionPolygon2D


func _ready() -> void:
	_refresh()
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	if last_polygon != collision.polygon:
		_refresh()


func _refresh() -> void:
	last_polygon = collision.polygon
	queue_redraw()


func _draw() -> void:
	if last_polygon.size() < 3:
		return
	draw_colored_polygon(last_polygon, fill)
	var perimeter := last_polygon.duplicate()
	perimeter.append(last_polygon[0])
	draw_polyline(perimeter, fill.lightened(0.16), 3.0, true)
	# The first edge marks the authored standing surface.
	draw_line(last_polygon[0], last_polygon[1], lip, 5.0, true)
