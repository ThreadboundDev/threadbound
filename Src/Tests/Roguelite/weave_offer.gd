extends Control

signal weave_selected(id: StringName)

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const TITLE_FONT := preload("res://Assets/UI/Fonts/Almendra/Almendra-Regular.ttf")
const LOOM_FRAME := preload("res://Assets/UI/WeaveMenu/weave_card_loom_frame.png")
const LOOM_APPEARANCE := preload("res://Src/Tests/Roguelite/weave_card_loom.gdshader")
const CARD_SIZE := Vector2(340, 448)
const GLOW_PADDING := 22.0
const HOVER_SCALE := Vector2(1.055, 1.055)
const LOOM_COLORS := [Color("ead6b6"), Color("5ab8ff"), Color("b66aff"), Color("ffb842")]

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
	var rarity: int = weave.rarity
	var accent: Color = LOOM_COLORS[rarity]
	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty_style := StyleBoxEmpty.new()
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		button.add_theme_stylebox_override(state, empty_style)
	choices.add_child(button)
	button.pressed.connect(_select.bind(index))

	# Scale the artwork and content inside a stationary input and layout slot.
	var face := Control.new()
	face.name = &"CardFace"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := TextureRect.new()
	frame.name = &"LoomFrame"
	frame.texture = LOOM_FRAME
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var appearance := ShaderMaterial.new()
	appearance.shader = LOOM_APPEARANCE
	appearance.set_shader_parameter(&"frame_texture", LOOM_FRAME)
	appearance.set_shader_parameter(&"rarity_color", accent)
	appearance.set_shader_parameter(&"glow_strength", 0.40 + 0.15 * rarity)
	appearance.set_shader_parameter(&"highlight", 0.0)
	frame.material = appearance
	face.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = -GLOW_PADDING
	frame.offset_top = -GLOW_PADDING
	frame.offset_right = GLOW_PADDING
	frame.offset_bottom = GLOW_PADDING

	face.resized.connect(func() -> void:
		face.pivot_offset = face.size * 0.5
		appearance.set_shader_parameter(&"card_size", face.size)
	)
	button.mouse_entered.connect(_set_hover.bind(button, face, appearance, true))
	button.mouse_exited.connect(_set_hover.bind(button, face, appearance, false))
	button.focus_entered.connect(appearance.set_shader_parameter.bind(&"focus_highlight", 0.24))
	button.focus_exited.connect(appearance.set_shader_parameter.bind(&"focus_highlight", 0.0))

	var margin := MarginContainer.new()
	margin.name = &"CardPadding"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 57)
	margin.add_theme_constant_override("margin_bottom", 65)
	face.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var rows := VBoxContainer.new()
	rows.name = &"Content"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)
	_add_label(rows, "%d   ·   %s" % [index + 1, Weaves.RARITY_NAMES[weave.rarity]], 18, accent)

	var icon_mount := PanelContainer.new()
	icon_mount.custom_minimum_size = Vector2(74, 74)
	icon_mount.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mount_style := StyleBoxFlat.new()
	mount_style.bg_color = Color("111622")
	mount_style.border_color = Color("a38b66")
	mount_style.set_border_width_all(1)
	mount_style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		mount_style.set_content_margin(side, 10.0)
	icon_mount.add_theme_stylebox_override(&"panel", mount_style)
	rows.add_child(icon_mount)

	var icon := TextureRect.new()
	icon.texture = weave.icon
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_mount.add_child(icon)

	var title := _add_label(rows, weave.name, 34, Color("f4e7ca"))
	title.add_theme_font_override("font", TITLE_FONT)
	var rank_text := "Rank %d → %d" % [current_rank, current_rank + 1] if current_rank else "Rank 1"
	_add_label(rows, rank_text, 17, Color("b9cbd9"))

	var value := Weaves.bonus_text(id, current_rank + 1)
	if current_rank > 0:
		value = "%s → %s" % [Weaves.bonus_text(id, current_rank), value]
	var summary := ("%s %s" % [value, weave.effect]).strip_edges()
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
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _set_hover(button: Button, face: Control, appearance: ShaderMaterial, hovered: bool) -> void:
	var previous := face.get_meta(&"hover_tween") as Tween if face.has_meta(&"hover_tween") else null
	if previous and previous.is_valid():
		previous.kill()
	button.z_index = 1 if hovered else 0
	var tween := face.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(face, "scale", HOVER_SCALE if hovered else Vector2.ONE, 0.16)
	tween.tween_method(
		func(value: float) -> void: appearance.set_shader_parameter(&"highlight", value),
		float(appearance.get_shader_parameter(&"highlight")),
		0.18 if hovered else 0.0,
		0.16
	)
	face.set_meta(&"hover_tween", tween)
