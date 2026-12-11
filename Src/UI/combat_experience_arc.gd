extends Control

const CENTER := Vector2(154.5, 149.5)
const RADIUS := 82.0
const START_ANGLE := deg_to_rad(100.0)
const CREST_START := deg_to_rad(176.0)
const CREST_END := deg_to_rad(184.0)
const END_ANGLE := deg_to_rad(260.0)
const FILL_COLOR := Color("76dfcf")
const TRACK_COLOR := Color(0.28, 0.46, 0.45, 0.44)

var progress := 0.0


func set_experience(current: int, required: int) -> void:
	progress = clampf(float(current) / maxi(1, required), 0.0, 1.0)
	show()
	queue_redraw()


func _draw() -> void:
	_draw_segments(END_ANGLE, TRACK_COLOR, 7.5)
	if progress <= 0.0:
		return
	var angle := START_ANGLE + progress * (
		CREST_START - START_ANGLE + END_ANGLE - CREST_END
	)
	if angle > CREST_START:
		angle += CREST_END - CREST_START
	_draw_segments(angle, Color(FILL_COLOR, 0.22), 12.0)
	_draw_segments(angle, FILL_COLOR, 6.0)


func _draw_segments(angle: float, color: Color, width: float) -> void:
	draw_arc(CENTER, RADIUS, START_ANGLE, minf(angle, CREST_START), 48, color, width, true)
	if angle > CREST_END:
		draw_arc(CENTER, RADIUS, CREST_END, angle, 48, color, width, true)
