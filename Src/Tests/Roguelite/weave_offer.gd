extends Control

signal weave_selected(id: StringName)

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const TITLE_FONT := preload("res://Assets/UI/Fonts/Almendra/Almendra-Regular.ttf")
const RARITY_COLORS := [Color("d0dbe2"), Color("8bd0fb"), Color("d3b2ff"), Color("f5cc82")]
const ICONS := {
	Weaves.REINFORCED_THREAD: preload("res://Assets/UI/WeaveMenu/weave_icon_attack.png"),
	Weaves.QUICK_STITCH: preload("res://Assets/UI/WeaveMenu/weave_icon_skill_damage.png"),
	Weaves.VITAL_THREAD: preload("res://Assets/UI/WeaveMenu/weave_icon_health.png"),
	Weaves.WEIGHTLESS_EDGE: preload("res://Assets/UI/WeaveMenu/weave_icon_ap_recharge.png"),
	Weaves.WOVEN_MOMENTUM: preload("res://Assets/UI/WeaveMenu/weave_icon_momentum.png"),
}

@onready var choices: HBoxContainer = $Center/Panel/Margin/Rows/Choices

var offered: Array[StringName] = []
var _owns_pause := false


func present(offer: Array[StringName], ranks: Dictionary[StringName, int]) -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	offered.assign(offer)
	for index in offered.size():
		var id := offered[index]
		_add_card(id, index, ranks.get(id, 0))
	show()
	get_tree().paused = true
	_owns_pause = true
	choices.get_child(0).grab_focus()


func dismiss() -> void:
	if not _owns_pause:
		return
	hide()
	offered.clear()
	_owns_pause = false
	get_tree().paused = false


func _exit_tree() -> void:
	dismiss()


func _input(event: InputEvent) -> void:
	if not _owns_pause or not event is InputEventKey or not event.pressed or event.echo:
		return
	var index: int = event.physical_keycode - KEY_1
	if index >= 0 and index < offered.size():
		get_viewport().set_input_as_handled()
		_select(index)


func _select(index: int) -> void:
	if not _owns_pause or index >= offered.size():
		return
	var id := offered[index]
	dismiss()
	weave_selected.emit(id)


func _add_card(id: StringName, index: int, current_rank: int) -> void:
	var weave: Dictionary = Weaves.WEAVES[id]
	var accent: Color = RARITY_COLORS[weave.rarity]
	var button := Button.new()
	button.custom_minimum_size = Vector2(340, 346)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _card_style(Color("152638"), accent.darkened(0.48), 2))
	button.add_theme_stylebox_override("hover", _card_style(Color("213950"), accent, 2))
	button.add_theme_stylebox_override("pressed", _card_style(Color("293d52"), accent, 2))
	button.add_theme_stylebox_override("focus", _card_style(Color.TRANSPARENT, accent, 3))
	choices.add_child(button)
	button.pressed.connect(_select.bind(index))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 20)
	button.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)
	_add_label(rows, "%d   ·   %s" % [index + 1, Weaves.RARITY_NAMES[weave.rarity]], 18, accent)

	var icon := TextureRect.new()
	icon.texture = ICONS[id]
	icon.custom_minimum_size = Vector2(56, 56)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(icon)

	var title := _add_label(rows, weave.name, 34, Color("f4e7ca"))
	title.add_theme_font_override("font", TITLE_FONT)
	var rank_text := "Rank %d → %d" % [current_rank, current_rank + 1] if current_rank else "Rank 1"
	_add_label(rows, rank_text, 17, Color("b9cbd9"))

	var next := roundi(Weaves.bonus(id, current_rank + 1) * 100.0)
	var value := "+%d%%" % next
	if current_rank > 0:
		var current := roundi(Weaves.bonus(id, current_rank) * 100.0)
		value = "+%d%% → %s" % [current, value]
	var summary := "%s %s" % [value, weave.effect]
	_add_label(rows, summary, 21, Color("ecf3fb"))
	if id == Weaves.WOVEN_MOMENTUM:
		_add_label(rows, "After a grapple, dash, or pogo. 4s window, 3s cooldown.", 17, Color("b9cbd9"))
	button.accessibility_name = "%s, %s, %s. %s" % [weave.name, Weaves.RARITY_NAMES[weave.rarity], rank_text, summary]


func _add_label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _card_style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(12)
	return style
