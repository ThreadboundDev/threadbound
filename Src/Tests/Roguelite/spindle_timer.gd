extends Control

const TIER_SECONDS := 600
const TIER_NAMES := ["Threadling", "Loomkin", "Snagback", "Tensioner", "Demo Boss"]
const TIER_COLORS := [Color("d0e7ca"), Color("8dd5df"), Color("e9be73"), Color("e79864"), Color("ef8588")]
const INK := Color("100e13")
const SHADOW := Color("292029")
const FACE := Color("201a21")
const WOOD := Color("74502f")
const BRASS := Color("b28a51")
const GOLD := Color("e5c88b")
const IVORY := Color("fff0d4")

@onready var clock: Label = $Clock

var difficulty_index := 0
var fill_ratio := 0.0
var _shown_second := -1
var _fixed_difficulty := false


func set_elapsed_time(elapsed: float, fixed_difficulty: bool = false) -> void:
	var seconds := maxi(0, floori(elapsed))
	if _shown_second == seconds and _fixed_difficulty == fixed_difficulty:
		return
	_shown_second = seconds
	_fixed_difficulty = fixed_difficulty

	@warning_ignore("integer_division")
	var minutes := seconds / 60
	clock.text = "%02d:%02d" % [minutes, seconds % 60]

	var next_index := 0 if fixed_difficulty else mini(floori(float(seconds) / TIER_SECONDS), TIER_NAMES.size() - 1)
	var next_fill := 0.0 if fixed_difficulty else minf(1.0, float(seconds) / (TIER_SECONDS * TIER_NAMES.size()))
	difficulty_index = next_index
	fill_ratio = next_fill
	tooltip_text = "Placed enemies · Fixed difficulty" if fixed_difficulty else "%s · Difficulty %d of %d" % [
		TIER_NAMES[difficulty_index], difficulty_index + 1, TIER_NAMES.size(),
	]
	accessibility_description = tooltip_text
	queue_redraw()


func _draw() -> void:
	_draw_spool()
	var accent: Color = TIER_COLORS[difficulty_index]
	_draw_difficulty_meter(accent)
	_draw_badge(accent)


func _draw_spool() -> void:
	_rounded_box(Rect2(0, 30, 300, 29), 11, WOOD, INK, 4)
	_rounded_box(Rect2(6, 34, 288, 6), 3, BRASS, BRASS, 0)

	var frame := PackedVector2Array([
		Vector2(30, 22), Vector2(49, 8), Vector2(251, 8), Vector2(270, 22),
		Vector2(270, 66), Vector2(251, 80), Vector2(49, 80), Vector2(30, 66),
	])
	_draw_outlined_shape(frame, BRASS, 6.0)
	var face := PackedVector2Array([
		Vector2(39, 25), Vector2(53, 15), Vector2(247, 15), Vector2(261, 25),
		Vector2(261, 63), Vector2(247, 73), Vector2(53, 73), Vector2(39, 63),
	])
	_draw_outlined_shape(face, FACE)
	draw_line(Vector2(55, 10), Vector2(245, 10), GOLD, 1.5, true)
	draw_line(Vector2(56, 69), Vector2(244, 69), SHADOW, 1.5, true)
	for side: Vector2 in [Vector2(14, 1), Vector2(271, -1)]:
		var left := side.x
		var direction := side.y
		_rounded_box(Rect2(left, 1, 15, 86), 6, WOOD, INK, 4)
		var rim := left + (5.0 if direction > 0.0 else 10.0)
		draw_line(Vector2(rim, 8), Vector2(rim, 79), BRASS, 2.0, true)
		for index in 3:
			var wind := left + (20.0 if direction > 0.0 else -5.0) + index * 4.0 * direction
			draw_line(Vector2(wind, 17), Vector2(wind + 2.0 * direction, 71), INK, 5.0, true)
			draw_line(Vector2(wind, 18), Vector2(wind + 2.0 * direction, 70), GOLD.lerp(WOOD, index * 0.18), 2.0, true)


func _draw_difficulty_meter(accent: Color) -> void:
	var active_color := GOLD.lerp(accent, 0.60)
	for index in TIER_NAMES.size():
		var left := 66.0 + index * 40.0
		var rail := PackedVector2Array([
			Vector2(left, 112), Vector2(left + 8, 97), Vector2(left + 44, 97), Vector2(left + 36, 112),
		])
		_draw_outlined_shape(rail, SHADOW, 4.0)

		var amount := clampf(fill_ratio * TIER_NAMES.size() - index, 0.0, 1.0)
		if amount > 0.0:
			var width := 32.0 * amount
			draw_colored_polygon(PackedVector2Array([
				Vector2(left + 3, 110), Vector2(left + 9, 99),
				Vector2(left + 9 + width, 99), Vector2(left + 3 + width, 110),
			]), active_color)
			draw_line(Vector2(left + 10, 100), Vector2(left + 10 + width, 100), IVORY.lerp(active_color, 0.48), 1.0, true)


func _draw_badge(accent: Color) -> void:
	var center := Vector2(42, 104)
	draw_circle(center, 22.0, INK, true, -1.0, true)
	draw_circle(center, 19.5, FACE, true, -1.0, true)
	draw_arc(center, 19.0, 0.0, TAU, 40, accent.darkened(0.48), 1.3, true)
	draw_set_transform(center, 0.0, Vector2(0.90, 0.90))
	match difficulty_index:
		0: _draw_threadling(accent)
		1: _draw_loomkin(accent)
		2: _draw_snagback(accent)
		3: _draw_tensioner(accent)
		4: _draw_boss(accent)
	draw_set_transform(Vector2.ZERO)


func _draw_threadling(accent: Color) -> void:
	_draw_outlined_shape(PackedVector2Array([
		Vector2(-14, -2), Vector2(-11, -10), Vector2(-2, -13), Vector2(8, -10), Vector2(13, -4),
		Vector2(12, 6), Vector2(6, 11), Vector2(-1, 10), Vector2(-13, 15), Vector2(-9, 8),
		Vector2(-16, 10), Vector2(-12, 4), Vector2(-17, 3),
	]), accent)
	_stroke(PackedVector2Array([Vector2(-12, -2), Vector2(-3, -6), Vector2(5, -10)]), INK)
	_stroke(PackedVector2Array([Vector2(-11, 4), Vector2(-3, 0), Vector2(8, -6)]), INK)
	_draw_eye(Vector2(6, 3), 5.2, accent)


func _draw_loomkin(accent: Color) -> void:
	draw_line(Vector2(-4, -5), Vector2(-15, -16), INK, 5.0, true)
	draw_line(Vector2(-4, -5), Vector2(-15, -16), accent, 2.0, true)
	draw_circle(Vector2(-15, -16), 2.1, IVORY, true, -1.0, true)
	_draw_outlined_shape(PackedVector2Array([
		Vector2(-10, -4), Vector2(-4, -11), Vector2(5, -11), Vector2(11, -6), Vector2(13, 2),
		Vector2(8, 10), Vector2(2, 12), Vector2(-3, 8), Vector2(-12, 13), Vector2(-9, 6),
		Vector2(-14, 4), Vector2(-9, 1),
	]), accent)
	_stroke(PackedVector2Array([Vector2(-5, -8), Vector2(-6, -2), Vector2(-3, 6), Vector2(1, 9)]), INK)
	_draw_eye(Vector2(7, 2), 4.2, accent)


func _draw_snagback(accent: Color) -> void:
	_draw_outlined_shape(PackedVector2Array([
		Vector2(-18, 3), Vector2(-13, -6), Vector2(-6, -12), Vector2(1, -10),
		Vector2(10, -5), Vector2(19, 3), Vector2(13, 8), Vector2(-8, 10), Vector2(-16, 7),
	]), accent)
	_stroke(PackedVector2Array([Vector2(-15, 1), Vector2(-8, -2), Vector2(2, -8)]), INK)
	_stroke(PackedVector2Array([Vector2(-11, 7), Vector2(-5, 5), Vector2(1, 0), Vector2(6, -6)]), INK)
	_stroke(PackedVector2Array([Vector2(1, 8), Vector2(4, 2), Vector2(9, -2)]), INK)
	_draw_eye(Vector2(12, 3), 3.7, accent)


func _draw_tensioner(accent: Color) -> void:
	_rounded_box(Rect2(-18, -5, 36, 10), 4, accent.darkened(0.30), INK, 2)
	draw_circle(Vector2.ZERO, 15.0, INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 12.8, accent, true, -1.0, true)
	draw_circle(Vector2.ZERO, 7.6, FACE, true, -1.0, true)
	for index in 4:
		var spoke := Vector2.from_angle(index * PI * 0.5 + PI * 0.25)
		draw_line(spoke * 8.0, spoke * 14.5, INK, 2.0, true)
	_draw_eye(Vector2.ZERO, 5.1, accent)


func _draw_boss(accent: Color) -> void:
	_draw_outlined_shape(PackedVector2Array([
		Vector2(-15, -2), Vector2(-12, -10), Vector2(-5, -13), Vector2(1, -9), Vector2(9, -10),
		Vector2(15, -14), Vector2(13, -6), Vector2(18, -4), Vector2(13, 0), Vector2(17, 5),
		Vector2(10, 4), Vector2(4, 8), Vector2(1, 14), Vector2(-5, 8), Vector2(-13, 6),
	]), accent)
	_stroke(PackedVector2Array([Vector2(0, -7), Vector2(6, -4), Vector2(13, -5)]), INK)
	_stroke(PackedVector2Array([Vector2(0, 4), Vector2(6, 1), Vector2(12, 2)]), INK)
	_draw_eye(Vector2(-6, -1), 6.5, accent)


func _draw_eye(center: Vector2, radius: float, accent: Color) -> void:
	draw_circle(center, radius, INK, true, -1.0, true)
	draw_circle(center, radius * 0.58, IVORY.lerp(accent, 0.35), true, -1.0, true)


func _draw_outlined_shape(points: PackedVector2Array, color: Color, width: float = 2.5) -> void:
	draw_colored_polygon(points, color)
	points = points.duplicate()
	points.append(points[0])
	_stroke(points, INK, width)


func _stroke(points: PackedVector2Array, color: Color, width: float = 1.7) -> void:
	draw_polyline(points, color, width, true)


func _rounded_box(rect: Rect2, radius: int, color: Color, border: Color, width: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	draw_style_box(style, rect)
