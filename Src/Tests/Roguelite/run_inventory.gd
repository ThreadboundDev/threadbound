extends HBoxContainer

const Weaves := preload("res://Src/Tests/Roguelite/weave_catalog.gd")
const INK := Color("e8edf5")
const MUTED := Color("adbfce")
const GOLD := Color("e8c889")

@onready var portrait: InventoryCharacterPreview = %Portrait
@onready var _gear: GridContainer = %Gear
@onready var _gear_detail: Label = %GearDetail
@onready var _stat_rows: VBoxContainer = %StatRows
@onready var _weave_tiles: GridContainer = %WeaveTiles
@onready var _weave_detail_title: Label = %WeaveDetailTitle
@onready var _weave_detail: Label = %WeaveDetail
@onready var _weave_details: PanelContainer = %WeaveDetails
@onready var _empty_weaves: Label = %EmptyWeaves


func initialize_portrait(source: PlayerLive3DVisual) -> void:
	if not portrait.initialize(source):
		portrait.hide()
		return
	portrait.set_active(is_visible_in_tree())


func refresh(loadout: Array[Dictionary], snapshot: Dictionary) -> void:
	_clear(_gear)
	_gear_detail.text = "Inspect an equipped item for details."
	for item in loadout:
		_add_gear(item)
	_show_stats(snapshot)
	_clear(_weave_tiles)
	_weave_detail_title.text = ""
	_weave_detail.text = "Inspect a Weave to see its stacked effect."
	var ranks: Dictionary = snapshot.ranks
	for id: StringName in Weaves.WEAVES:
		var rank := int(ranks.get(id, 0))
		if rank > 0:
			_add_weave(id, rank)
	_empty_weaves.visible = _weave_tiles.get_child_count() == 0
	_weave_details.visible = not _empty_weaves.visible


func set_preview_active(active: bool) -> void:
	if portrait.texture:
		portrait.set_active(active)


func focus_first_item() -> void:
	if _gear.get_child_count() > 0:
		(_gear.get_child(0) as Control).grab_focus()


func _add_gear(item: Dictionary) -> void:
	var name_text := String(item.get("name", "Empty")).capitalize()
	var slot := String(item.slot)
	var button := _button(GOLD)
	button.name = String(item.node_name)
	button.custom_minimum_size.y = 56.0
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon = item.get("texture")
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 28)
	button.add_theme_font_size_override("font_size", 18)
	button.text = "%s\n%s" % [slot, name_text]
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_gear.add_child(button)
	var description := String(item.get("description", ""))
	button.accessibility_name = "%s, %s" % [slot, name_text]
	button.accessibility_description = description
	var inspect := func() -> void: _gear_detail.text = description
	button.mouse_entered.connect(inspect)
	button.focus_entered.connect(inspect)


func _show_stats(stats: Dictionary) -> void:
	_clear(_stat_rows)
	var ranks: Dictionary = stats.ranks
	_add_stat_row("Health", "%d / %d" % [stats.current_health, stats.max_health], _bonus_suffix(Weaves.VITAL_THREAD, ranks))
	_add_stat_row("Base attack damage", "%.1f" % stats.base_attack_damage, _bonus_suffix(Weaves.REINFORCED_THREAD, ranks))
	var speed_bonus := "+%d%%" % roundi(100.0 * stats.attack_speed_bonus) if stats.attack_speed_bonus > 0.0 else ""
	var attack_speed := _percent(stats.attack_speed)
	if stats.attack_speed_capped:
		attack_speed += "  ·  Cap"
	_add_stat_row("Attack speed", attack_speed, speed_bonus)
	var crit_bonus := "+%s" % _percent(stats.crit_chance_bonus) if stats.crit_chance_bonus > 0.0 else ""
	_add_stat_row("Crit chance", _percent(stats.crit_chance), crit_bonus)
	_add_stat_row("Crit damage", "%.2f×" % stats.crit_damage, _bonus_suffix(Weaves.SEVERING_EDGE, ranks))
	_add_stat_row("Skill damage", _percent(stats.skill_damage), _bonus_suffix(Weaves.CHARGED_THREAD, ranks))
	_add_stat_row("Base attack reach", _percent(stats.base_attack_reach))
	if ranks.has(Weaves.TIPPER) or ranks.has(Weaves.DRAWN_EDGE):
		_add_stat_row("Tip damage", "+%s" % _percent(stats.tip_damage_bonus))
	if ranks.has(Weaves.DRAWN_EDGE):
		_add_stat_row("Drawn Edge", "%d / %d" % [stats.tip_chain, Weaves.DRAWN_EDGE_MAX_STACKS])
	if ranks.has(Weaves.VENOM_THREAD):
		_add_stat_row("Poison chance", Weaves.bonus_text(Weaves.VENOM_THREAD, ranks[Weaves.VENOM_THREAD]))
		_add_stat_row("Poison damage", "%d per stack per tick" % Weaves.poison_tick_damage(ranks))
	if ranks.has(Weaves.CREEPING_VENOM):
		_add_stat_row("Poison spread chance", Weaves.bonus_text(Weaves.CREEPING_VENOM, ranks[Weaves.CREEPING_VENOM]))
	_add_stat_row("Resistance", "%d  ·  %s reduction" % [stats.resistance, _percent(stats.mitigation)], _bonus_suffix(Weaves.TIGHT_WEAVE, ranks))
	if ranks.has(Weaves.GUARDED_STEP):
		var guard_status := "Ready on dash"
		if stats.guarded_step_left > 0.0:
			guard_status = "+%d Res.  ·  %.1fs left" % [stats.guarded_step_bonus, stats.guarded_step_left]
		_add_stat_row("Guarded Step", guard_status)
	if ranks.has(Weaves.MENDING_STITCH):
		var mending_status := "%d/%d attacks" % [stats.mending_attacks, Weaves.MENDING_ATTACKS]
		if stats.mending_cooldown_left > 0.0:
			mending_status = "%.1fs cooldown" % stats.mending_cooldown_left
		_add_stat_row("Mending Stitch", "%d HP  ·  %s" % [stats.mending_heal, mending_status])
	_add_stat_row("Action points", "%d / %d" % [stats.ap.x, stats.ap.y])
	_add_stat_row("AP recharge", _percent(stats.ap_recharge))
	_add_stat_row("Momentum gain", _percent(stats.momentum_gain))
	var move_bonus := "+%s" % _percent(stats.move_speed_bonus) if stats.move_speed_bonus > 0.0 else ""
	_add_stat_row("Run speed", "%d px/s" % roundi(stats.move_speed), move_bonus)
	_add_stat_row("Swim speed", "%d px/s" % roundi(stats.swim_speed), move_bonus)
	if ranks.has(Weaves.REGROWTH):
		var recovery := "%s max HP/s" % Weaves.bonus_text(Weaves.REGROWTH, ranks[Weaves.REGROWTH])
		if stats.regrowth_wait_left > 0.0:
			recovery += "  ·  %.1fs wait" % stats.regrowth_wait_left
		_add_stat_row("Regrowth", recovery)
	if ranks.has(Weaves.SECOND_BREATH):
		_add_stat_row("Second Breath", _life_cooldown_text(stats.second_breath_cooldown_left))
	if ranks.has(Weaves.THE_LAST_THREAD):
		_add_stat_row("The Last Thread", _life_cooldown_text(stats.last_thread_cooldown_left))
	if ranks.has(Weaves.WEIGHTLESS_EDGE):
		_add_stat_row("Airborne damage", Weaves.bonus_text(Weaves.WEIGHTLESS_EDGE, ranks[Weaves.WEIGHTLESS_EDGE]))
	if ranks.has(Weaves.WOVEN_MOMENTUM):
		var state := "Primed" if stats.empowered else "On trigger"
		_add_stat_row("Empowered hit", "%s  ·  %s" % [Weaves.bonus_text(Weaves.WOVEN_MOMENTUM, ranks[Weaves.WOVEN_MOMENTUM]), state])


func _life_cooldown_text(seconds: float) -> String:
	return "%ds cooldown" % ceili(seconds) if seconds > 0.0 else "Ready"


func _add_stat_row(title: String, value: String, bonus := "") -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 32.0
	row.add_theme_constant_override("separation", 10)
	_stat_rows.add_child(row)
	var key := _add_label(row, title, 21, MUTED)
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number := _add_label(row, value, 23, INK)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if not bonus.is_empty():
		_add_label(row, bonus, 18, GOLD)
	_stat_rows.add_child(HSeparator.new())


func _add_weave(id: StringName, rank: int) -> void:
	var weave: Dictionary = Weaves.WEAVES[id]
	var accent: Color = Weaves.RARITY_COLORS[weave.rarity]
	var rarity: String = Weaves.RARITY_NAMES[weave.rarity]
	var button := _button(accent, true)
	button.name = id
	button.custom_minimum_size = Vector2(116, 111)
	_weave_tiles.add_child(button)
	_add_weave_glow(button, accent)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 9)
	button.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(content)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(top)
	var icon := TextureRect.new()
	icon.texture = weave.icon
	icon.custom_minimum_size = Vector2(41, 41)
	icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)
	_add_label(top, "×%d" % rank, 21, accent)
	var caption := _add_label(content, weave.name, 17, INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var detail := "%s %s" % [Weaves.bonus_text(id, rank), weave.effect]
	var activation := Weaves.activation_text(id, rank)
	if not activation.is_empty():
		detail += "\n" + activation
	var title := "%s  ·  %s  ×%d" % [weave.name, rarity, rank]
	button.accessibility_name = title
	button.accessibility_description = detail
	var inspect := func() -> void:
		_weave_detail_title.text = title
		_weave_detail_title.add_theme_color_override("font_color", accent)
		_weave_detail.text = detail
	button.mouse_entered.connect(inspect)
	button.focus_entered.connect(inspect)


func _add_weave_glow(button: Button, accent: Color) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(accent, 0.34))
	gradient.set_color(1, Color(accent, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 1.0)
	texture.fill_to = Vector2(0.5, 0.2)
	var glow := TextureRect.new()
	glow.texture = texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = 2.0
	glow.offset_right = -2.0
	glow.offset_bottom = -3.0


func _button(accent: Color, weave := false) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _button_style(Color("152233"), accent.darkened(0.55), weave))
	button.add_theme_stylebox_override("hover", _button_style(Color("1d3044"), accent, weave))
	button.add_theme_stylebox_override("pressed", _button_style(Color("243a4e"), accent, weave))
	button.add_theme_stylebox_override("focus", _button_style(Color.TRANSPARENT, accent, weave, 2))
	return button


func _button_style(fill: Color, edge: Color, weave: bool, border_width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border_width)
	style.border_width_bottom = 3 if weave else border_width
	style.set_corner_radius_all(6)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	return style


func _add_label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _bonus_suffix(id: StringName, ranks: Dictionary) -> String:
	var rank := int(ranks.get(id, 0))
	return Weaves.bonus_text(id, rank) if rank > 0 else ""


func _percent(value: float) -> String:
	return str(snappedf(value * 100.0, 0.1)).trim_suffix(".0") + "%"


func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
