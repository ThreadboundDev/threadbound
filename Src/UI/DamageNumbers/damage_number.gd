class_name DamageNumber
extends Label

const RISE_DISTANCE := 54.0
const DRIFT_DISTANCE := 12.0
const POP_DURATION := 0.10
const HOLD_DURATION := 0.22
const FADE_DURATION := 0.38
const NORMAL_COLOR := Color("f7f5ef")
const CRITICAL_COLOR := Color("ffd152")
const PERFECT_CRITICAL_COLOR := Color("ff963e")
const BLEED_COLOR := Color("f17d96")
const POISON_COLOR := Color("ce9dff")


func show_damage(
	amount: int, world_position: Vector2, is_critical := false,
	use_roguelite_colors := false, is_perfect_critical := false, is_bleed := false, is_poison := false
) -> void:
	text = str(amount)
	if is_bleed or is_poison:
		add_theme_color_override(&"font_color", POISON_COLOR if is_poison else BLEED_COLOR)
		add_theme_font_size_override(&"font_size", 24)
	elif is_perfect_critical:
		add_theme_color_override(&"font_color", PERFECT_CRITICAL_COLOR)
	elif is_critical:
		add_theme_color_override(&"font_color", CRITICAL_COLOR)
	elif use_roguelite_colors:
		add_theme_color_override(&"font_color", NORMAL_COLOR)
	global_position = world_position - size * 0.5

	var drift_direction := -1.0 if randi() % 2 == 0 else 1.0
	var destination := position + Vector2(DRIFT_DISTANCE * drift_direction, -RISE_DISTANCE)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, POP_DURATION).from(Vector2(0.65, 0.65)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", destination, POP_DURATION + HOLD_DURATION + FADE_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION).set_delay(POP_DURATION + HOLD_DURATION)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
