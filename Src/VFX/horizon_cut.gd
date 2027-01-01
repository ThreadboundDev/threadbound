extends Node2D
## A single world-space cut. The camera can follow the doll during the hold.
const START := 0.27
const STOP := 0.39
const IMPACT := 0.57
const END := 0.87
const SILK := Color("fff5d3")
const GOLD := Color("ffbd53")
const BLUE := Color("68ccff")
const RED := Color("f45150")

var travel := 0.0
var marks := PackedVector2Array()
var _origin := Vector2.ZERO
var _facing := 1
var _clock := 0.0
var _body := Vector2.ZERO


func begin(center: Vector2, facing: int) -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 30
	_origin = center
	_body = center
	_facing = facing
	var viewport := get_viewport()
	var size := viewport.get_canvas_transform().affine_inverse().basis_xform(viewport.get_visible_rect().size)
	travel = minf(720.0, absf(size.x) * 0.38)


func advance(time: float, body: Vector2) -> void:
	_clock = time
	_body = body
	queue_redraw()


func _flare(at: Vector2, length: float, opacity: float) -> void:
	if length < 0.5 or opacity <= 0.001:
		return
	for axis: Vector2 in [Vector2(1, -0.32), Vector2(0.21, 0.78)]:
		var tip := axis * length
		var width := tip.orthogonal() * 0.075
		draw_colored_polygon(PackedVector2Array([at-tip, at-width, at+tip, at+width]), Color(SILK, opacity))


func _draw() -> void:
	var view := get_viewport()
	var rect := view.get_canvas_transform().affine_inverse() * view.get_visible_rect()
	var windup := smoothstep(0.0, START, _clock)
	var cut := smoothstep(START, STOP, _clock)
	var burst := smoothstep(IMPACT, END, _clock)
	var fade := 1.0 - burst
	var flash := 1.0 - smoothstep(0.0, 0.10, absf(_clock - IMPACT))
	draw_rect(rect.grow(8.0), Color(0.035, 0.025, 0.09, 0.53 * windup * fade))
	# Short tapered speed lines at the screen edges leave the blade unobscured.
	var rush := sin(cut * PI)
	if rush > 0.01:
		for i in 42:
			var start_x := rect.position.x if i % 2 == 0 else rect.end.x
			var side := 1 if i % 2 == 0 else -1
			var at := Vector2(start_x, rect.position.y + rect.size.y * fmod(i * 0.618, 1.0))
			var end := at + Vector2(side * rect.size.x * (0.05 + fmod(i * 0.17, 0.27)) * rush, (_origin.y - at.y) * 0.045)
			draw_colored_polygon(PackedVector2Array([at - Vector2.DOWN * 2, end, at + Vector2.DOWN * 2]), Color(SILK, rush * 0.6))
	var focus := _origin - Vector2(55.0 * _facing, 42.0)
	if cut < 1.0:
		for i in 12:
			var phase := i * TAU / 12.0 + windup * 0.8
			var ray := Vector2.from_angle(phase) * Vector2(250, 145)
			draw_line(focus + ray * (1.1-windup), focus + ray * (1.5-windup),
					Color(GOLD, windup * (1.0-cut)), 1.5, true)
		_flare(focus, 70.0 * windup, 1.0 - cut)
	if cut <= 0.0:
		return
	var start := Vector2(rect.position.x - 12.0 if _facing > 0 else rect.end.x + 12.0, _origin.y)
	var finish := start + Vector2(_facing * (rect.size.x + 24.0) * cut, 0)
	for i in 3:
		var dye: Color = [RED, BLUE, GOLD][i]
		var strand := PackedVector2Array()
		for j in 81:
			var u := j / 80.0
			var height := (16.0 + 52.0 * (1.0-cut) + 80.0 * burst) * sin(PI * u)
			strand.append(start.lerp(finish, u) + Vector2.DOWN * height * sin(u * TAU * 2 + i * TAU / 3 + _clock * 10))
		draw_polyline(strand, Color(dye, 0.85 * fade), 3.5, true)
	for i in 4:
		draw_line(start, finish, Color(GOLD, (0.05 + i * 0.06) * fade), (4-i) * (6.0 + 14.0 * flash), true)
	draw_line(start, finish, Color(SILK, fade), 3.0 + 10.0 * flash, true)
	_flare(_body, 100.0 * (1.0 - cut) + 50.0 * flash, fade)
	for at in marks:
		var axis := Vector2(_facing, -0.6)
		var half := axis * (22.0 + flash * 77.0 + burst * 46.0)
		draw_line(at-half, at+half, Color(GOLD, fade), 2.0 + 4.0 * flash, true)
		_flare(at, 18.0 + flash * 85.0, fade)
		if burst > 0.0:
			for j in 9:
				var ray := Vector2.from_angle(j * 2.4) * (66.0 + (j % 3) * 30.0)
				draw_line(at + ray * burst, at + ray * (burst + 0.21 * fade), Color(SILK, fade), 2.0, true)
