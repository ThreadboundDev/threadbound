extends Control
class_name CombatHealthBar

const EXTRA_LAYER_COLORS := [Color("f2ac52"), Color("70d87d"), Color("66b8fb"), Color("d497ff")]
const DAMAGE_DRAIN_SECONDS := 0.24

@export var track_texture: Texture2D:
	set(value):
		track_texture = value
		queue_redraw()
@export var fill_texture: Texture2D:
	set(value):
		fill_texture = value
		_neutral_fill_texture = null
		queue_redraw()
@export var fill_rect := Rect2(Vector2(0.0, 0.0), Vector2(760.0, 16.0)):
	set(value):
		fill_rect = value
		queue_redraw()
@export_range(0.0, 80.0, 0.5) var corner_radius := 8.0:
	set(value):
		corner_radius = value
		queue_redraw()
@export_range(2, 24, 1) var corner_segments := 10:
	set(value):
		corner_segments = value
		queue_redraw()
@export var track_tint := Color(0.76, 0.69, 0.58, 0.92):
	set(value):
		track_tint = value
		queue_redraw()
@export var leading_edge_color := Color(1.0, 0.88, 0.62, 0.92):
	set(value):
		leading_edge_color = value
		queue_redraw()

@export var max_health := 100:
	set(value):
		max_health = maxi(1, value)
		current_health = clampi(current_health, 0, max_health)
		queue_redraw()

@export var current_health := 100:
	set(value):
		var next_health := clampi(value, 0, max_health)
		if next_health == current_health:
			return
		current_health = next_health
		_update_display_health()
		queue_redraw()

var health_per_layer := 0
var _display_health := -1.0
var _health_tween: Tween
var _neutral_fill_texture: Texture2D

func _ready() -> void:
	_set_display_health(current_health)

func set_health(current: int, maximum: int) -> void:
	max_health = maximum
	current_health = current

func _update_display_health() -> void:
	if _health_tween:
		_health_tween.kill()
	var previous := minf(_display_health, max_health)
	if not is_inside_tree() or health_per_layer <= 0 or current_health >= previous:
		_set_display_health(current_health)
		return
	_health_tween = create_tween()
	_health_tween.tween_method(_set_display_health, previous, float(current_health), DAMAGE_DRAIN_SECONDS)

func _set_display_health(value: float) -> void:
	_display_health = value
	queue_redraw()

func _draw() -> void:
	if fill_rect.size.x <= 0.0 or fill_rect.size.y <= 0.0:
		return

	if track_texture:
		_draw_textured_rounded_rect(track_texture, fill_rect, 1.0, track_tint)

	var shown := minf(_display_health, max_health) if _display_health >= 0.0 else float(current_health)
	if not fill_texture or shown <= 0.0:
		return

	var layer_size := health_per_layer if health_per_layer > 0 else max_health
	var layer := maxi(0, ceili(shown / layer_size) - 1)
	var health_ratio := clampf((shown - layer * layer_size) / layer_size, 0.0, 1.0)
	if layer > 0 and health_ratio < 1.0:
		_draw_health_layer(layer - 1, 1.0)
	_draw_health_layer(layer, health_ratio)

func _draw_health_layer(layer: int, health_ratio: float) -> void:
	var active_rect := fill_rect
	active_rect.size.x *= health_ratio
	var texture := fill_texture if layer == 0 else _get_neutral_fill_texture()
	var color: Color = Color.WHITE if layer == 0 else EXTRA_LAYER_COLORS[(layer - 1) % EXTRA_LAYER_COLORS.size()]
	_draw_textured_rounded_rect(texture, active_rect, health_ratio, color)

	if health_ratio < 1.0 and active_rect.size.x > 5.0:
		var edge_x := active_rect.end.x - 1.0
		draw_line(
			Vector2(edge_x, active_rect.position.y + 2.0),
			Vector2(edge_x, active_rect.end.y - 2.0),
			leading_edge_color,
			1.5,
			true
		)

func _get_neutral_fill_texture() -> Texture2D:
	if _neutral_fill_texture:
		return _neutral_fill_texture
	var pixels := fill_texture.get_image()
	if not pixels or pixels.is_empty():
		return fill_texture
	if pixels.is_compressed() and pixels.decompress() != OK:
		return fill_texture
	for y in pixels.get_height():
		for x in pixels.get_width():
			var color := pixels.get_pixel(x, y)
			var brightness := color.v
			pixels.set_pixel(x, y, Color(brightness, brightness, brightness, color.a))
	_neutral_fill_texture = ImageTexture.create_from_image(pixels)
	return _neutral_fill_texture

func _draw_textured_rounded_rect(
	texture: Texture2D,
	rect: Rect2,
	source_ratio: float,
	tint: Color
) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return

	var texture_size := texture.get_size()
	var source_size := Vector2(texture_size.x * clampf(source_ratio, 0.0, 1.0), texture_size.y)
	# Leave a small straight section even for a capsule so adjacent arcs have distinct endpoints.
	var radius := minf(corner_radius, minf(rect.size.x, rect.size.y) * 0.49)
	if radius < 0.5:
		draw_texture_rect_region(texture, rect, Rect2(Vector2.ZERO, source_size), tint)
		return
	var points := _make_rounded_rect_points(rect, radius)
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for point in points:
		colors.append(tint)
		var normalized := Vector2(
			(point.x - rect.position.x) / rect.size.x,
			(point.y - rect.position.y) / rect.size.y
		)
		uvs.append(normalized * source_size / texture_size)

	draw_polygon(points, colors, uvs, texture)

func _make_rounded_rect_points(
	rect: Rect2,
	radius: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	var left := rect.position.x
	var top := rect.position.y
	var right := rect.end.x
	var bottom := rect.end.y
	var center_left_top := Vector2(left + radius, top + radius)
	var center_right_top := Vector2(right - radius, top + radius)
	var center_right_bottom := Vector2(right - radius, bottom - radius)
	var center_left_bottom := Vector2(left + radius, bottom - radius)

	_append_arc(points, center_left_top, radius, PI, PI * 1.5)
	_append_arc(points, center_right_top, radius, PI * 1.5, TAU)
	_append_arc(points, center_right_bottom, radius, 0.0, PI * 0.5)
	_append_arc(points, center_left_bottom, radius, PI * 0.5, PI)

	return points

func _append_arc(
	points: PackedVector2Array,
	center: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float
) -> void:
	var segments := maxi(corner_segments, 2)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var angle := lerpf(start_angle, end_angle, t)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
