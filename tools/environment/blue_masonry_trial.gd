extends SceneTree
## Local art review only. Launch from Play Blue.cmd with an isolated profile.
const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const ART := "res://docs/verification/blue-masonry/art/"
const STOPS := [Vector2(4050,-2350), Vector2(4240,-3620), Vector2(6810,-1060),
	Vector2(4740,-545), Vector2(3440,-555)]
const SPANS := {
	# Atlas row and native horizontal cuts. Preserve stone density and cap both ends.
	8: [1, [55,1335], [1016,1620]],
	17: [0, [55, 245], [318, 1315], [1475,1620]],
}
const ISLANDS := {4:0, 5:5, 13:2, 15:4, 26:1, 33:3, 19:6, 25:7, 29:6, 36:6, 40:7}
const ISLAND_RECTS := [
	Rect2(77,134,454,166), Rect2(609,134,454,166), Rect2(1141,134,454,166),
	Rect2(77,381,454,166), Rect2(609,381,454,166), Rect2(1141,381,454,166),
	Rect2(49,641,751,210), Rect2(871,641,752,210),
]
const ISLAND_DEPTHS := [
	[34,72,77,94,113,119,145,124,108,100,92,70,34],
	[34,68,95,102,127,120,140,112,111,94,78,71,33],
	[34,77,95,106,105,128,147,124,118,101,90,70,34],
	[34,65,78,100,107,119,147,130,122,98,90,69,34],
	[34,71,93,94,105,137,137,121,105,90,85,70,34],
	[34,68,97,96,120,126,155,126,112,96,83,73,34],
	[34,87,101,132,150,174,160,172,140,123,100,86,34],
	[34,95,111,132,138,155,190,175,146,120,120,84,34],
]
const TOPS := [114, 393, 681]
# Hand picked bottom edges of stone at 80 px intervals on each source row.
# Ignore silk swags, suspended trim and leaves. Separate the two arch supports.
const ROCK_BOTTOM := [
	[33,99,94,103,100,99,118,100,145,178,160,179,134,95,107,117,97,127,103,80,34],
	[32,84,110,117,111,148,138,118,147,96,61,100,139,122,102,116,133,120,98,66,32],
	[32,82,117,109,122,134,151,143,134,107,119,102,115,143,149,124,103,113,90,69,33],
]
var kit: Node2D
var islands: ImageTexture
var bridges: ImageTexture
var details: ImageTexture
var stone: ImageTexture
var painted: Node2D
var layout: Node2D
var original := {}
var replacement := {}
var active := true
var retried := false
var stop := 1
var folder := OS.get_environment("BLUE_TRIAL_DIR").replace("\\","/").trim_suffix("/")
var automated := "--capture" in OS.get_cmdline_user_args()
var armed := false
var last_toggle := false
var last_next := false


func _initialize():
	_start.call_deferred()


func _start():
	var profile := OS.get_user_data_dir().replace("\\","/")
	if not folder.is_absolute_path() or not profile.begins_with(folder + "/") or not FileAccess.file_exists(folder + "/blue-trial.marker"):
		push_error("Launch with Play Blue.cmd. The trial needs a disposable profile.")
		quit(2)
		return
	islands = _texture("islands")
	bridges = _texture("bridges")
	details = _texture("details")
	stone = _texture("rock")
	if change_scene_to_file("res://Src/UI/MainMenu/main_menu.tscn") != OK:
		quit(2)
		return
	await scene_changed
	scene_changed.connect(_entered)
	current_scene.call("_start_new_journey")


func _texture(key):
	var img := Image.load_from_file(ART + key + ".png")
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _frames(count):
	for i in count:
		await physics_frame


func _entered():
	armed = false
	original.clear()
	replacement.clear()
	var scene := current_scene
	if scene.scene_file_path != DEMO:
		return
	var welcome = scene.get_node_or_null("PlaytestWelcome")
	if welcome:
		welcome.begin_button.pressed.emit()
	await _frames(45)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	scene.get_node("TutorialController").debug_complete_tutorial()
	var run = scene.get_node("Run")
	if automated:
		run.spawns_paused = true
	layout = scene.get_node("WorldArt/PaintedChamberLayout")
	painted = layout.get_node("PaintedTerrain")
	_build()
	_show_style()
	_go()
	var ui = root.get_node("DebugUI")
	ui._review.ink = 1
	if ui._review.mode != ui._review.DEEP_INK:
		var key := InputEventKey.new()
		key.ctrl_pressed = true
		key.keycode = KEY_APOSTROPHE
		key.pressed = true
		ui._unhandled_input(key)
	armed = true
	print("BLUE READY ", ui._review.caption(), " | shelves ", original.size())
	if automated:
		await _test(scene, run, ui)


func _process(_dt):
	if armed and not automated and not paused and is_instance_valid(kit):
		var toggle := Input.is_key_pressed(KEY_F5)
		var next := Input.is_key_pressed(KEY_PAGEDOWN)
		if toggle and not last_toggle:
			active = not active
			_show_style()
			# A different underside could engulf a jumping player.
			if current_scene.get_node("Player")._has_solid_overlap(current_scene.player.global_position):
				active = not active
				_show_style()
				root.title = "Blue   |   Move clear of the ledge and press F5 again"
		if next and not last_next:
			stop = (stop + 1) % STOPS.size()
			_go()
		last_toggle = toggle
		last_next = next
	return false


func _go():
	current_scene._place_player(STOPS[stop])
	var camera := root.get_camera_2d()
	camera.resume_player_follow()
	camera.reset_smoothing()
	_title()


func _title():
	root.title = "Threadbound   |   Blue   %d / %d   |   %s   |   F5 compare    PgDn next    R retry" % [
		stop+1, STOPS.size(), "Mended masonry" if active else "Original painting"]


func _show_style():
	kit.visible = active
	for name in ["BlueUpperLongLedge","BlueMiddleLongLedge"]:
		layout.get_node(name).visible = not active
	for part in painted.get_children():
		if part.has_meta("trial_material"):
			part.material = part.get_meta("trial_material") if active else null
	for shape in original:
		shape.polygon = replacement[shape] if active else original[shape]
	_title()


func _sprite(texture, region: Rect2, at: Vector2, factor: Vector2, z := 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.position = at
	sprite.scale = factor
	sprite.z_index = z
	kit.add_child(sprite)
	return sprite


func _build():
	kit = Node2D.new()
	kit.name = "BlueMasonryTrial"
	kit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kit.z_index = painted.z_index
	layout.add_child(kit)
	var masks := PackedVector4Array()
	for ledge in layout.get_node("PlatformCollision").get_children():
		var a: Vector2 = ledge.to_global(ledge.polygon[0])
		var b: Vector2 = ledge.to_global(ledge.polygon[1])
		if not Rect2(2075, -4500, 6100, 4750).has_point(a):
			continue
		original[ledge] = ledge.polygon
		var width := b.x - a.x
		var depth := 0.
		for pt in ledge.polygon:
			depth = maxf(depth, pt.y - ledge.polygon[0].y)
		masks.append(Vector4(a.x-13, a.y-14, b.x+13, a.y+depth+17))
		_shelf(ledge, int(str(ledge.name).trim_prefix("Ledge")), a, width)
	assert(masks.size() == 13)
	# Preserve the actual painted alpha, including the irregular silhouettes
	# outside the contour. Only hide the old free-standing platform sprites.
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D slate : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 holes[13];
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
	if (world.x > 1980.0 && world.y < 470.0) {
		for (int i=0;i<13;i++){
			vec4 h = holes[i];
			if(world.x>h.x && world.y>h.y && world.x<h.z && world.y<h.w) discard;
		}
		vec2 uv = world / 760.0;
		vec3 rock = texture(slate, uv).rgb * vec3(.86, .94, 1.10);
		float edge = min(world.x - 1980., 470. - world.y);
		COLOR.rgb = mix(COLOR.rgb, rock, smoothstep(0.,160.,edge));
	}
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("slate", stone)
	mat.set_shader_parameter("holes", masks)
	for part in painted.get_children():
		if part is Sprite2D and part.position.x + part.region_rect.size.x * part.scale.x > 1980 and part.position.y < 470:
			part.set_meta("trial_material", mat)
	_wall()
	_dress()


func _shelf(ledge, id: int, at: Vector2, width: float):
	if id in ISLANDS:
		var slot: int = ISLANDS[id]
		var rect: Rect2 = ISLAND_RECTS[slot]
		var x_scale := width / rect.size.x
		var flipped := id == 29 or id == 40 or id == 33
		var depths: Array = ISLAND_DEPTHS[slot]
		rect.position.y -= 11
		rect.size.y += 11
		var tile := _sprite(islands, rect, at - Vector2(0,6.6), Vector2(x_scale,.6))
		tile.flip_h = flipped
		var top: Vector2 = ledge.polygon[0]
		var shape := PackedVector2Array([top, top + Vector2(width,0)])
		for i in range(12,-1,-1):
			shape.append(top + Vector2(width*i/12., depths[12-i if flipped else i]*.6))
		replacement[ledge] = shape
		return
	var pieces: Array = SPANS[id]
	var row: int = pieces[0]
	var native := 0.
	for cut in pieces.slice(1):
		native += cut[1] - cut[0]
	var sx := width / native
	var dx := 0.
	var base: Vector2 = ledge.polygon[0]
	var underside := PackedVector2Array()
	for cut in pieces.slice(1):
		var length: int = cut[1] - cut[0]
		_sprite(bridges, Rect2(cut[0], TOPS[row]-9, length, 245), at + Vector2(dx, -5.4), Vector2(sx,.6))
		# Sample the structural profile from the same modular cuts as the artwork.
		for u in range(cut[0], cut[1], 32):
			var t := (u-55.) * 20. / 1565.
			var section := mini(19, floori(t))
			var depth := lerpf(ROCK_BOTTOM[row][section], ROCK_BOTTOM[row][section+1], t-section)
			var x: float = dx + (u-cut[0])*sx
			if underside.is_empty() or x - (underside[-1].x-base.x) > 5.:
				underside.append(base + Vector2(x, depth*.6))
		dx += length*sx
		if dx < width - 1 and id == 8:
			var leaf := _sprite(details, Rect2(1071,71,449,428), at + Vector2(dx,63), Vector2.ONE*.19, 1)
			leaf.centered = true
			leaf.modulate = Color(.77,.77,.74)
	underside.append(base+Vector2(width,20))
	underside.reverse()
	var outline := PackedVector2Array([base, base+Vector2(width,0)])
	outline.append_array(underside)
	replacement[ledge] = outline


func _stud(at: Vector2, angle: float):
	var item := _sprite(bridges, Rect2(52,107,46,49), at, Vector2.ONE*.63, 3)
	item.centered = true
	item.rotation = angle


func _wall():
	var contour := layout.get_node("TerrainCollision/RoomContour1") as CollisionPolygon2D
	var path := PackedVector2Array()
	for point in contour.polygon:
		var p := contour.to_global(point)
		if p.x > 1960 and p.y < 150:
			path.append(p)
	assert(path.size() > 210 and path[0].y > -500)
	# Exclude the lower approach on the hub side of the fork.
	while path[0].y > -500:
		path.remove_at(0)
	path.insert(0, Vector2(1982, -715))
	var center := PackedVector2Array()
	for i in path.size():
		var v := (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		center.append(path[i]+Vector2(-v.y,v.x)*10.)
	var backing := Line2D.new()
	backing.points = center
	backing.width = 26
	backing.default_color = Color("19141b")
	backing.joint_mode = Line2D.LINE_JOINT_ROUND
	backing.antialiased = true
	backing.z_index = 1
	kit.add_child(backing)
	var strip := bridges.get_image().get_region(Rect2i(99,114,266,37))
	strip.generate_mipmaps()
	var trim := Line2D.new()
	trim.points = center
	trim.width = 22
	trim.modulate = Color(.91,.83,.7)
	trim.joint_mode = Line2D.LINE_JOINT_ROUND
	trim.texture = ImageTexture.create_from_image(strip)
	trim.texture_mode = Line2D.LINE_TEXTURE_TILE
	trim.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	trim.z_index = 2
	kit.add_child(trim)
	var spacing := 0.
	for i in range(1,center.size()):
		var delta := center[i] - center[i-1]
		var length := delta.length()
		if length < 1.:
			continue
		while spacing <= length:
			_stud(center[i-1] + delta.normalized()*spacing, delta.angle())
			spacing += 202.
		spacing -= length


func _decal(kind: int, x: float, y: float, flipped := false):
	var rect: Rect2 = [Rect2(232,5,375,502), Rect2(748,4,219,510),
		Rect2(1071,71,449,428), Rect2(184,520,527,414), Rect2(840,545,607,382)][kind]
	var scale_factor: float = [.58,.55,.36,.45,.63][kind]
	var item := _sprite(details, rect, Vector2(x,y), Vector2.ONE*scale_factor, 4 if kind == 4 else 0)
	item.centered = true
	item.flip_h = flipped
	item.modulate = Color(.86,.84,.82) if kind != 4 else Color.WHITE


func _dress():
	# Landmark positions are chosen on the outside of the actual collision path.
	for p in [Vector2(3160,-217),Vector2(4030,-926),Vector2(3305,-3073),
			Vector2(5370,-3062),Vector2(5950,-1283),Vector2(7160,-1880),
			Vector2(4570,253),Vector2(5010,251),Vector2(7680,-1030)]:
		_decal(0,p.x,p.y)
	for p in [Vector2(2830,-1978),Vector2(5110,-951),Vector2(5160,-3091),
			Vector2(3740,-307),Vector2(6820,-71),Vector2(7130,-2190)]:
		_decal(1,p.x,p.y)
	for p in [Vector2(2940,-409),Vector2(3480,-395),Vector2(3790,-354),
			Vector2(4070,-1158),Vector2(4390,137),Vector2(5240,137),
			Vector2(5200,-1151),Vector2(5540,-1420),Vector2(6210,-1423),
			Vector2(5990,-663),Vector2(6720,-147),Vector2(7300,-136),
			Vector2(2880,-1845),Vector2(2850,-2340),Vector2(3140,-3218),
			Vector2(3420,-3128),Vector2(5040,-3214),Vector2(5500,-3204),
			Vector2(5820,-3640),Vector2(7610,-1200),Vector2(7060,-1866)]:
		_decal(2,p.x,p.y,int(p.x)%3 == 0)
	for p in [Vector2(2600,-1352),Vector2(3310,-2883),Vector2(3330,-4151),
			Vector2(4930,-4160),Vector2(5310,-2842),Vector2(6100,-2165),
			Vector2(6740,-2290),Vector2(7190,-1553),Vector2(6020,-1090)]:
		_decal(3,p.x,p.y)
	# The anchors sit inside solid overhangs, with open air below the silk.
	_decal(4, 3730, -4076)
	_decal(4, 6500, -2200)
	_decal(4, 6050, -1028)


func _snap(key):
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.save_png(folder.path_join(key+".png")) == OK)


func _test(scene, run, ui):
	var player = run.player
	var failed := false
	if retried:
		await _frames(48)
		var ok: bool = player.is_on_floor() and run._room == run.Room.BLUE and original.size() == 13
		print("BLUE RETRY ",ok)
		quit(0 if ok else 1)
		return
	ui.canvas_layer.hide()
	await _frames(2) # Sync the replaced CollisionPolygon2D shapes before querying space.
	var count := 0
	for shape in replacement:
		var poly: PackedVector2Array = shape.polygon
		for t in [.25,.5,.75]:
			var p: Vector2 = shape.to_global(poly[0].lerp(poly[1],t))
			var ray := PhysicsRayQueryParameters2D.create(p + Vector2.DOWN*146, p+Vector2.DOWN*8, 1, [player.get_rid()])
			var hit := root.world_2d.direct_space_state.intersect_ray(ray)
			if hit.is_empty() or hit.collider != shape.get_parent() or hit.normal.y <= 0:
				push_error("Missed bottom on %s at %s hit %s" % [shape.name,p,hit])
				failed = true
			else:
				count += 1
	print("BLUE UNDERSIDE RAYS ", count)

	run.hud.hide()
	for i in STOPS.size():
		stop = i
		_go()
		await _frames(70)
		if not player.is_on_floor() or run._room != run.Room.BLUE or player.global_position.distance_to(STOPS[i]) > 80:
			failed = true
		print("STOP ",i," at ",player.global_position," floor=",player.is_on_floor()," room=",run._room)
		paused = true
		await _snap("blue%d" % i)
		if i == 1 or i == 2:
			var framing := root.canvas_transform
			var center := root.get_visible_rect().size * .5
			var focus: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0, 25)
			root.canvas_transform = Transform2D(0.,Vector2.ONE*2.5,0.,center-focus*2.5)*framing
			await _snap("close%d" % i)
			root.canvas_transform = framing
		if i == 1:
			active = false
			_show_style()
			await _snap("before")
			active = true
			_show_style()
		paused = false
	# Exercise live movement across the stitched bridge and bump the lower shelf.
	stop = 1
	_go()
	await _frames(25)
	var start: Vector2 = player.global_position
	Input.action_press("move_right")
	await _frames(18)
	Input.action_release("move_right")
	Input.action_press("Jump")
	await _frames(16)
	Input.action_release("Jump")
	print("RUN + JUMP ", player.global_position - start)
	if player.global_position.x < start.x + 30 or player.global_position.y > start.y - 45:
		failed = true
	await _frames(56)
	scene._place_player(Vector2(4840,-35))
	await _frames(18)
	var hit := false
	Input.action_press("Jump")
	for i in 46:
		if i == 14:
			Input.action_release("Jump")
		if i == 16:
			Input.action_press("Jump")
		await physics_frame
		if player.is_on_ceiling():
			hit = true
			break
	Input.action_release("Jump")
	print("UNDERSIDE ",hit," pos=",player.global_position)
	if not hit:
		failed = true
	stop = 0
	_go()
	run.spawns_paused = false
	run.next_wave = 0.
	await _frames(65)
	print("LIVE ROAMERS ",run.roaming.get_child_count())
	if run.roaming.get_child_count() == 0:
		failed = true
	await _snap("live")
	var objective = scene.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	var offsets := [Vector2(0,-140), Vector2(-145,0), Vector2(0,130)]
	for i in 3:
		var button = objective.get_node("BlueButton%d" % (i+1))
		scene._place_player(button.global_position + offsets[i])
		await _frames(4)
		if not button.overlaps_body(player) or player._has_solid_overlap(player.global_position):
			failed = true
			push_error("Button clearance failed " + str(i+1))
	print("BLUE TEST COMPLETE failed=",failed)
	if failed:
		quit(1)
		return
	retried = true
	run._queue_retry()
