extends Node

## Global debug UI singleton
## Provides a single debug label accessible from anywhere

const DEMO_ENDING_SCENE := preload("res://Src/UI/DemoEnding/demo_ending.tscn")
const FEEDBACK_CAPTURE := preload("res://Src/DebugFeedback/feedback_capture.gd")
const ZOOM_BASE_META := &"_art_test_original_zoom"

var debug_label: Label
var target_node: Node2D = null  # Usually the player
var canvas_layer: CanvasLayer = null
var _review = preload("res://Src/Global/player_look_review.gd").new()
var look_button: Button = null
var _look_visual: PlayerLive3DVisual = null

func _ready():
	if not OS.is_debug_build():
		process_mode = Node.PROCESS_MODE_DISABLED
		return

	if not OS.get_cmdline_user_args().has("--no-debug-feedback"):
		var feedback := FEEDBACK_CAPTURE.new()
		feedback.name = "FeedbackCapture"
		add_child(feedback)

	# Create canvas layer for debug UI (always on top)
	canvas_layer = CanvasLayer.new()
	canvas_layer.name = "DebugCanvas"
	# Above the game HUD (layer 80) so the debug controls are not covered.
	canvas_layer.layer = 100
	add_child(canvas_layer)
	
	# Create debug label
	debug_label = Label.new()
	debug_label.add_theme_font_size_override("font_size", 18)
	debug_label.text = "Debug: F3 Kill Proto-Weaver | F4 End Demo"
	debug_label.position = Vector2(10, 10)  # Top-left corner by default
	canvas_layer.add_child(debug_label)

	# Review after the player updates the rig and animation clocks.
	process_priority = 110
	look_button = Button.new()
	look_button.name = "PlayerLookToggle"
	# Top-center, clear of the combat HUD (top-left) and the run timer and
	# run panel (top-right).
	look_button.anchor_left = 0.5
	look_button.anchor_right = 0.5
	look_button.offset_left = -260.0
	look_button.offset_top = 10.0
	look_button.offset_right = 260.0
	look_button.offset_bottom = 44.0
	look_button.focus_mode = Control.FOCUS_NONE
	look_button.visible = false
	look_button.tooltip_text = "Ctrl + apostrophe compares AB (deep ink) and AA. Ctrl + [ compares AA (live wash) and Y. Ctrl + ] compares Z (Cycles C) and Y. Click or ] for next, [ for previous. Shift + [ compares current cel and live graphite. Shift + ] changes masks on T through Y, AA and AB. Right-click or apostrophe for outline. (live) means this move uses the live rig."
	look_button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	look_button.button_down.connect(_toggle_player_look)
	canvas_layer.add_child(look_button)


func _process(_delta: float) -> void:
	if not look_button:
		return
	if not is_instance_valid(_look_visual):
		_look_visual = _find_player_visual()
	# Gameplay owns the live look, including in release builds. Keep the
	# historical controls available in the comparison launcher only.
	var scene := get_tree().current_scene
	var chamber = scene.get("woven") if scene else null
	if chamber:
		_review = chamber.look
		look_button.visible = is_instance_valid(_look_visual) and chamber.comparison
		if look_button.visible:
			look_button.text = _review.caption()
		return
	look_button.visible = is_instance_valid(_look_visual)
	if look_button.visible:
		if not is_instance_valid(_review.visual) or _review.visual != _look_visual:
			_review.bind(_look_visual)
		_review.update(_delta)
		look_button.text = _review.caption()


func _find_player_visual() -> PlayerLive3DVisual:
	var scene := get_tree().current_scene
	if not scene:
		return null
	var direct := scene.get_node_or_null("Player/Live3DVisual") as PlayerLive3DVisual
	if direct:
		return direct
	for node in scene.find_children("*", "PlayerLive3DVisual", true, false):
		return node as PlayerLive3DVisual
	return null


func _toggle_player_look() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_review.cycle_ink()
	else:
		_review.select(_review.mode + 1)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventMouseButton and event.pressed:
		# Close-up review also works in normal editor runs without art-test unlocks.
		if not get_tree().paused and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8
			var ticks: float = event.factor if event.factor > 0.0 else 1.0
			if _adjust_art_test_zoom(pow(step, ticks)):
				get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if look_button.visible and event.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_APOSTROPHE]:
		if event.ctrl_pressed and event.keycode == KEY_APOSTROPHE:
			_review.compare_deep_ink()
		elif event.keycode == KEY_APOSTROPHE:
			_review.cycle_ink()
		elif event.ctrl_pressed and event.keycode == KEY_BRACKETLEFT:
			_review.compare_wash()
		elif event.ctrl_pressed and event.keycode == KEY_BRACKETRIGHT:
			_review.compare_cycles()
		elif event.shift_pressed and event.keycode == KEY_BRACKETLEFT:
			_review.compare_live()
		elif event.shift_pressed and event.keycode == KEY_BRACKETRIGHT and _review.mode >= _review.CARVED:
			_review.cycle_mask()
		else:
			_review.select(_review.mode + (1 if event.keycode == KEY_BRACKETRIGHT else -1))
		get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_BACKSLASH:
			if not get_tree().paused and _adjust_art_test_zoom(0.0):
				get_viewport().set_input_as_handled()
		KEY_F3:
			if _kill_proto_weaver():
				get_viewport().set_input_as_handled()
		KEY_F4:
			if get_tree().get_first_node_in_group("demo_ending_screen"):
				return
			get_viewport().set_input_as_handled()
			var ending := DEMO_ENDING_SCENE.instantiate()
			ending.set("record_completion", false)
			get_tree().root.add_child(ending)

func _adjust_art_test_zoom(step: float) -> bool:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return false
	var original: Vector2 = camera.get_meta(ZOOM_BASE_META, camera.zoom)
	if step == 0.0:
		camera.zoom = original
		camera.remove_meta(ZOOM_BASE_META)
	else:
		camera.set_meta(ZOOM_BASE_META, original)
		camera.zoom = original * clampf(camera.zoom.x / original.x * step, 1.0, 16.0)
	return true

func _kill_proto_weaver() -> bool:
	var boss := get_tree().get_first_node_in_group("proto_weaver") as Node2D
	if not boss:
		update_debug("F3: No Proto-Weaver found")
		return false
	var health_component := boss.get("health_component") as HealthComponent
	if not health_component or health_component.is_dead:
		update_debug("F3: Proto-Weaver is already defeated")
		return false

	var damage := DamageData.new()
	damage.amount = health_component.current_health
	damage.source = target_node
	damage.hit_position = boss.global_position
	health_component.apply_damage(damage)
	update_debug("F3: Proto-Weaver death triggered")
	return true

## Update debug text - call from anywhere
func update_debug(text: String):
	if not OS.is_debug_build():
		return
	if debug_label:
		debug_label.text = text

## Clear debug text
func clear_debug():
	if not OS.is_debug_build():
		return
	if debug_label:
		debug_label.text = ""

## Set target node for relative positioning (optional)
## When set, the debug label will follow the target node
func set_target_node(node: Node2D):
	if not OS.is_debug_build():
		return
	target_node = node
	if target_node and debug_label:
		# Position relative to target (above player)
		debug_label.position = Vector2(0, -120)
		# Move label to follow target
		if debug_label.get_parent() != target_node:
			debug_label.get_parent().remove_child(debug_label)
			target_node.add_child(debug_label)

## Reset to screen-relative positioning
func reset_position():
	if not OS.is_debug_build():
		return
	if debug_label and target_node:
		if debug_label.get_parent() == target_node:
			target_node.remove_child(debug_label)
		canvas_layer.add_child(debug_label)
		debug_label.position = Vector2(10, 10)
		target_node = null
