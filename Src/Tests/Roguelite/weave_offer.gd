extends Control

signal weave_selected(id: StringName)

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const TITLE_FONT := preload("res://Assets/UI/Fonts/Almendra/Almendra-Regular.ttf")
const CARD_SIZE := Vector2(340, 410)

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
	if not _owns_pause:
		return
	if event is InputEventMouseButton or (event is InputEventKey and event.is_action(&"ui_accept")):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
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
	var accent: Color = Weaves.RARITY_COLORS[weave.rarity]
	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	icon.texture = weave.icon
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

	var value := Weaves.bonus_text(id, current_rank + 1)
	if current_rank > 0:
		value = "%s → %s" % [Weaves.bonus_text(id, current_rank), value]
	var summary := "%s %s" % [value, weave.effect]
	_add_label(rows, summary, 21, Color("ecf3fb"))
	var activation := Weaves.offer_detail_text(id, current_rank + 1)
	if not activation.is_empty():
		_add_label(rows, activation, 17, Color("b9cbd9"))
	button.accessibility_name = "%s, %s, %s. %s %s" % [weave.name, Weaves.RARITY_NAMES[weave.rarity], rank_text, summary, activation]
	margin.minimum_size_changed.connect(_fit_card_height.bind(button, margin), CONNECT_DEFERRED)
	_fit_card_height.call_deferred(button, margin)


func _fit_card_height(card: Button, margin: MarginContainer) -> void:
	if is_instance_valid(card) and is_instance_valid(margin) and card.is_inside_tree():
		card.custom_minimum_size.y = maxf(CARD_SIZE.y, margin.get_combined_minimum_size().y)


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
