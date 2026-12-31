extends SceneTree
## Local art review only. Launch from Play Blue.cmd with an isolated profile.
const DEMO := "res://Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn"
const ART := "res://docs/verification/blue-masonry/art/"
const STOPS := [Vector2(4050,-2350), Vector2(4240,-3620), Vector2(6810,-1060),
	Vector2(4740,-545), Vector2(3440,-555), Vector2(2770,-625),
	Vector2(7130,-300), Vector2(4590,-42), Vector2(1780,-802),
	Vector2(-500,-1310), Vector2(0,-2342), Vector2(0,478),
	Vector2(0,3502), Vector2(-1500,2786), Vector2(170,-4634)]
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
var border_trim: Texture2D
var bridges: ImageTexture
var details: ImageTexture
var stone: ImageTexture
var painted: Node2D
var layout: Node2D
var original := {}
var replacement := {}
var active := true
var retried := false
const HALL_START := 9
# Additional stops are review placements only. Boss access still uses
# all three fragments in normal play.
const TOUR := STOPS + [
	Vector2(-2270,-549), Vector2(-7860,-3874), Vector2(-3060,-3622), Vector2(-6290,-1822),
	Vector2(-1908,1499), Vector2(-7550,736), Vector2(-4860,2278), Vector2(-5490,3806),
	Vector2(1760,4072), Vector2(4750,2530), Vector2(-5340,1480)]
var stop := 15 if "--red" in OS.get_cmdline_user_args() else 19 if "--yellow" in OS.get_cmdline_user_args() else 23 if "--triune" in OS.get_cmdline_user_args() else HALL_START if "--hall" in OS.get_cmdline_user_args() else 8 if "--gate" in OS.get_cmdline_user_args() else 1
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
	base_inset = run.player.live_3d_visual.ground_contact_inset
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
		if toggle and not last_toggle and not current_scene.get_node(GATE_PATH)._is_opening and not _passage_busy():
			active = not active
			_show_style()
			# A different underside could engulf a jumping player.
			if current_scene.get_node("Player")._has_solid_overlap(current_scene.player.global_position):
				active = not active
				_show_style()
				root.title = "Blue   |   Move clear of the ledge and press F5 again"
		if next and not last_next:
			stop = (stop + 1) % TOUR.size()
			_go()
		last_toggle = toggle
		last_next = next
	return false


func _go():
	current_scene._place_player(TOUR[stop])
	_reset_view()
	_reset_passages()
	var camera := root.get_camera_2d()
	camera.resume_player_follow()
	camera.reset_smoothing()
	_title()


func _title():
	root.title = "Threadbound   |   Chamber of the First Weave   %d / %d   |   %s   |   F5 compare    PgDn next    R retry" % [
		stop+1, TOUR.size(), "Woven chamber" if active else "Original painting"]


var seats := []
var merchant: AnimatedSprite2D
var merchant_y := 0.
var workshop_seat: Node2D
var exterior_x := 0.

func _ground_details():
	seats.clear()
	merchant = current_scene.get_node("WorldArt/Rooms/MerchantRoom/Merchant/FollowerMerchant/FollowerSprite")
	merchant_y = merchant.position.y
	workshop_seat = current_scene.get_node(current_scene.SAVE_POINT_PATHS[4])
	exterior_x = workshop_seat.position.x
	for path in current_scene.SAVE_POINT_PATHS:
		var blossom = current_scene.get_node(path)
		var at: Vector2 = blossom.global_position
		var ray := PhysicsRayQueryParameters2D.create(at-Vector2(0,60),at+Vector2(0,100),1,[current_scene.player.get_rid()])
		var floor_hit := root.world_2d.direct_space_state.intersect_ray(ray)
		if floor_hit.is_empty():
			continue
		var foot: Vector2 = floor_hit.position
		var petals: AnimatedSprite2D = blossom.save_point_sprite
		seats.append({"art":petals,"y":petals.position.y,"sink":foot.y-at.y+7.})
		if "MerchantRoom" in str(path):
			continue
		# A quiet fork of gold follows the stone below the blossom.
		for side in [-1,1]:
			var root_pos := foot+Vector2(side*18,12)
			var vein := Line2D.new()
			vein.points = PackedVector2Array([root_pos,root_pos+Vector2(side*20,18),
				root_pos+Vector2(side*40,22),root_pos+Vector2(side*65,47),root_pos+Vector2(side*123,63)])
			vein.default_color = Color("ffcf77")
			vein.width = 3.
			vein.width_curve = Curve.new()
			vein.width_curve.add_point(Vector2(0,1))
			vein.width_curve.add_point(Vector2(1,0))
			vein.antialiased = true
			vein.z_index = 1
			kit.add_child(vein)
			var pulse := vein.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			pulse.tween_property(vein,"modulate:a",.32,1.8)
			pulse.tween_property(vein,"modulate:a",.82,1.8)


# Concept C uses the existing BBCode label so rebinding and device changes
# update the icon and the width together. Keep each interaction's own anchor.
var prompt_tabs := []

func _prepare_prompts():
	prompt_tabs.clear()
	var brass := StyleBoxFlat.new()
	brass.bg_color = Color("19131eea")
	brass.border_color = Color("b0884b")
	brass.set_corner_radius_all(2)
	brass.set_border_width_all(2)
	brass.border_width_left = 7
	brass.shadow_size = 6
	brass.shadow_color = Color("09051098")
	brass.content_margin_left = 17
	brass.content_margin_right = 12
	brass.content_margin_top = 6
	brass.content_margin_bottom = 6
	for label in current_scene.get_node("WorldArt/Rooms").find_children("PromptLabel","Label",true,false):
		var content := label.get_node_or_null("InputGlyphContent") as RichTextLabel
		if not content:
			continue
		prompt_tabs.append({"label":label, "content":content, "frame":label.get_node_or_null("Sprite2D"),
			"style":brass, "position":label.position, "wrap":content.autowrap_mode,
			"size":content.get_theme_font_size("normal_font_size"),
			"ink":content.get_theme_color("default_color"), "outline":content.get_theme_constant("outline_size")})


func _style_prompts():
	for tab in prompt_tabs:
		var label: Label = tab.label
		var content: RichTextLabel = tab.content
		if tab.frame:
			tab.frame.visible = not active
		label.position = tab.position
		if active and label.get_parent().has_method("_set_opened_split_visible"):
			label.position.y = 122. - label.size.y*.5
		content.add_theme_font_size_override("normal_font_size",26 if active else tab.size)
		content.add_theme_color_override("default_color",Color("fff0c9") if active else tab.ink)
		content.add_theme_constant_override("outline_size",0 if active else tab.outline)
		content.fit_content = active
		content.autowrap_mode = TextServer.AUTOWRAP_OFF if active else tab.wrap
		if active:
			content.add_theme_stylebox_override("normal",tab.style)
			content.grow_horizontal = Control.GROW_DIRECTION_BOTH
			content.grow_vertical = Control.GROW_DIRECTION_BOTH
			content.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			content.reset_size()
		else:
			content.grow_horizontal = Control.GROW_DIRECTION_END
			content.grow_vertical = Control.GROW_DIRECTION_END
			content.remove_theme_stylebox_override("normal")
			content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


var base_inset := 0.

func _show_style():
	current_scene.get_node("Player").live_3d_visual.ground_contact_inset = base_inset * (.5 if active else 1.)
	workshop_seat.position.x = -369. if active else exterior_x
	merchant.position.y = merchant_y + (16. if active else 0.)
	for seat in seats:
		seat.art.position.y = seat.y + (seat.sink if active else 0.)
	kit.visible = active
	_archive_style(active)
	_gate_style()
	for name in ["BlueUpperLongLedge","BlueMiddleLongLedge"]:
		layout.get_node(name).visible = not active
	painted.visible = not active
	_style_passages()
	_fixture_style()
	_style_prompts()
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
	for ledge in layout.get_node("PlatformCollision").get_children():
		var a: Vector2 = ledge.to_global(ledge.polygon[0])
		var b: Vector2 = ledge.to_global(ledge.polygon[1])
		if not Rect2(2075, -4500, 6100, 4750).has_point(a):
			continue
		original[ledge] = ledge.polygon
		var width := b.x - a.x
		_shelf(ledge, int(str(ledge.name).trim_prefix("Ledge")), a, width)
	assert(replacement.size() == 13)
	near_banks.clear()
	rail_joints.clear()
	_archive_fit()
	_wall()
	_dress()
	_garden()
	_arch()
	_hall()
	_outer_rooms()
	_fixtures()
	_ground_details()
	_prepare_highlights()
	_prepare_sigil()
	_prepare_prompts()


func _shelf(ledge, id: int, at: Vector2, width: float):
	if id in ISLANDS:
		var slot: int = ISLANDS[id]
		var rect: Rect2 = ISLAND_RECTS[slot]
		var x_scale := width / rect.size.x
		var flipped := id == 29 or id == 40 or id == 33
		var depths: Array = ISLAND_DEPTHS[slot]
		rect.position.y -= 11
		rect.size.y += 11
		var tile := _sprite(islands, rect, at - Vector2(0,9.6), Vector2(x_scale,.6), LEDGE_DEPTH)
		tile.flip_h = flipped
		var top: Vector2 = ledge.polygon[0]
		var shape := PackedVector2Array([top, top + Vector2(width,0)])
		for i in range(12,-1,-1):
			shape.append(top + Vector2(width*i/12., depths[12-i if flipped else i]*.6))
		replacement[ledge] = shape
		return
	# Widen the ascent without moving the far landing or touching the painting.
	var inset := 44.0 if id == 8 else 0.0
	at.x += inset
	width -= inset
	var pieces: Array = SPANS[id]
	var row: int = pieces[0]
	var native := 0.
	for cut in pieces.slice(1):
		native += cut[1] - cut[0]
	var sx := width / native
	var dx := 0.
	var base: Vector2 = ledge.polygon[0] + Vector2(inset, 0)
	var underside := PackedVector2Array()
	for cut in pieces.slice(1):
		var length: int = cut[1] - cut[0]
		_sprite(bridges, Rect2(cut[0], TOPS[row]-9, length, 245), at + Vector2(dx, -8.4), Vector2(sx,.6), LEDGE_DEPTH)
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


func _stud(at: Vector2, angle: float, depth: int):
	# Keep the sill's rivet when two independent brass runs meet.
	for join in rail_joints:
		if join.distance_to(at) < 34.:
			return
	var item := _sprite(bridges, Rect2(52,107,46,49), at, Vector2.ONE*.63, depth)
	item.centered = true
	item.rotation = angle


func _slate(points: PackedVector2Array, depth := 0) -> Polygon2D:
	# Both the cliff and the door surround sample the same continuous rock face.
	var rock := Polygon2D.new()
	rock.polygon = points
	rock.texture = stone
	rock.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rock.texture_scale = stone.get_size() / 760.0
	rock.modulate = Color(.82, .91, 1.08)
	rock.z_index = depth
	kit.add_child(rock)
	return rock


func _wall():
	var contour := layout.get_node("TerrainCollision/RoomContour1") as CollisionPolygon2D
	var path := PackedVector2Array()
	var floor_cut := -1
	var ceiling_cut := -1
	var gate_x: float = current_scene.get_node(GATE_PATH).global_position.x
	# Follow the uninterrupted eastern wall, Blue, and the bell tower to
	# the western lintel. Keep the wing crossings in the same contour.
	for point in contour.polygon.slice(362,742):
		var p := contour.to_global(point)
		if not path.is_empty():
			if path[-1].x < gate_x and p.x > gate_x:
				floor_cut = path.size()
			elif p.x < gate_x and path[-1].x > gate_x:
				ceiling_cut = path.size()
		path.append(p)
	assert(path.size() > 210 and floor_cut > 0 and ceiling_cut > floor_cut)
	var center := PackedVector2Array()
	for i in path.size():
		var v := (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		center.append(path[i]+Vector2(-v.y,v.x)*10.)
	var border := center.duplicate()
	border.append_array(PackedVector2Array([Vector2(-2270,-1560), Vector2(-2090,-1730),
		Vector2(-2090,-5600),Vector2(9000,-5600),Vector2(9000,1040),
		Vector2(2950,1040),Vector2(2950,2820)]))
	# Leave headroom above the inset crown instead of cutting through it.
	border[0].y = 2820.
	border[1].x = 2224.
	border[ceiling_cut-1].y = -1460.
	border[ceiling_cut].y = -1460.
	var rock := _slate(border)
	# Carry the hub's warmer rock into the cold slate at the doorway.
	var seam := Shader.new()
	seam.code = """
shader_type canvas_item;
varying vec2 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment(){
	float blue = smoothstep(1450.,2380.,world.x);
	COLOR.rgb *= mix(vec3(1.25,1.02,.87),vec3(1.),blue);
	COLOR.a *= 1.-smoothstep(810.,1040.,world.y)*smoothstep(2520.,2950.,world.x);
	COLOR.a *= smoothstep(-2260.,-2080.,world.x);
}
"""
	var blend := ShaderMaterial.new()
	blend.shader = seam
	rock.material = blend

	# Keep the playing edge continuous from the hall to the garden. Draw
	# the jambs separately, starting at the upper edge of that brass strip.
	var threshold := center.slice(0,floor_cut+1)
	var wing := center.slice(floor_cut,ceiling_cut)
	var hub := center.slice(ceiling_cut)
	var strip := bridges.get_image().get_region(Rect2i(99,114,266,37))
	strip.generate_mipmaps()
	var rim := ImageTexture.create_from_image(strip)
	border_trim = rim
	_rim(threshold.slice(2),rim,6)
	_rim(wing.slice(0,-3),rim)
	_rim(hub.slice(1),rim)
	# The two western openings and the boss entrance stay clear.
	_hall_bank(contour,57,67,[Vector2(-2430,546),Vector2(-2430,-460)],rim)
	_hall_bank(contour,241,274,[Vector2(2410,4162),Vector2(2410,5250),
		Vector2(-2400,5250),Vector2(-2400,1587)],rim)


func _hall_bank(contour: CollisionPolygon2D, first: int, last: int, back: Array, rim: Texture2D):
	var path := contour.polygon.slice(first,last+1)
	var edge := PackedVector2Array()
	for i in path.size():
		var v := (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		edge.append(contour.to_global(path[i])+Vector2(-v.y,v.x)*10.)
	if first == 241:
		edge.insert(0,Vector2(-2010,1595))
	var bank := edge.duplicate()
	bank.append_array(PackedVector2Array(back))
	var masonry := _slate(bank)
	masonry.modulate = Color(1.02,.93,.94)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
varying float x;
void vertex(){
	x = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).x;
}
void fragment(){
	// Blend the dyes on solid slate. Fading the whole floor exposes sky
	// through a seam directly below the Triune seal.
	COLOR.rgb *= mix(vec3(1.), vec3(.922,.882,1.192), smoothstep(1840.,2390.,x));
	COLOR.a *= smoothstep(-2400.,-2240.,x);
}
"""
	masonry.material = mat
	_rim(edge,rim)


func _rim(center: PackedVector2Array, rim: Texture2D, depth := LEDGE_DEPTH):
	var backing := Line2D.new()
	backing.points = center
	backing.width = 26
	backing.default_color = Color("19141b")
	backing.joint_mode = Line2D.LINE_JOINT_ROUND
	backing.antialiased = true
	backing.z_index = depth
	kit.add_child(backing)
	var trim := Line2D.new()
	trim.points = center
	trim.width = 22
	trim.modulate = Color(.91,.83,.7)
	trim.joint_mode = Line2D.LINE_JOINT_ROUND
	trim.texture = rim
	trim.texture_mode = Line2D.LINE_TEXTURE_TILE
	trim.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	trim.z_index = depth+1
	kit.add_child(trim)
	var spacing := 0.
	for i in range(1,center.size()):
		var delta := center[i] - center[i-1]
		var length := delta.length()
		if length < 1.:
			continue
		while spacing <= length:
			_stud(center[i-1] + delta.normalized()*spacing, delta.angle(), depth+2)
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


# Sky and vegetation belong to the trial. All z offsets below are relative
# to the terrain (11). The player is at 10 and the objective buttons at 9.
const PLANTS := [
	Rect2(2,70,507,272), Rect2(526,76,501,266), Rect2(1048,2,485,339),
	Rect2(2,353,511,637), Rect2(535,352,472,667), Rect2(1015,345,518,675),
]
const TREES := [Rect2(0,0,1054,724), Rect2(1063,96,1109,628)]
var leaves: ImageTexture
var blossoms: ImageTexture
var spire: ImageTexture
var pier_ink: ShaderMaterial
var silhouette: ShaderMaterial
var petal: GradientTexture2D
var front_plants := []


func _sky():
	# Sample the plate with a small world offset for distant parallax. Anchor
	# the transition in world space at the gate so the hub keeps its own sky.
	var plate = _texture("mist")
	var sky := _sprite(plate, Rect2(Vector2.ZERO,plate.get_size()), Vector2(1982,-5600),
		Vector2(7018,6070) / plate.get_size(), -35)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
	vec2 uv = .5 + (SCREEN_UV - .5) * vec2(.80,.78) + (world - vec2(4760.,-2130.)) * vec2(.000024,.000034);
	vec3 haze = texture(TEXTURE,clamp(uv,.001,.999)).rgb;
	float height = smoothstep(-3900., 150., world.y);
	haze *= mix(vec3(.96,.97,1.), vec3(.58,.71,.87), height);
	haze = mix(haze,vec3(.09,.15,.29),.16 + .36*dot(SCREEN_UV-.5,SCREEN_UV-.5));
	COLOR = vec4(haze, smoothstep(1982.,2600.,world.x) * (1.-smoothstep(100.,470.,world.y)));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sky.material = mat


func _tree(kind: int, foot: Vector2, size: float, flip := false, distant := false):
	var rect: Rect2 = TREES[kind]
	var root_x := .32 if kind == 0 else .77
	var offset := Vector2(rect.size.x * (1.-root_x if flip else root_x), rect.size.y - 28)
	var tree := _sprite(blossoms, rect, foot - offset * size, Vector2.ONE * size, -18 if distant else -7)
	tree.flip_h = flip
	if distant:
		# Read as distant silhouettes, even when the canopy is pale.
		tree.material = silhouette
		var col := _sprite(spire, Rect2(Vector2.ZERO,spire.get_size()),
			foot - Vector2(438,84)*size, Vector2(.86,1.42)*size,-19)
		col.material = pier_ink
	else:
		tree.modulate = Color(.85,.87,.97)


func _plant(kind: int, at: Vector2, width: float, flip := false, front := false, angle := 0.) -> Sprite2D:
	var rect: Rect2 = PLANTS[kind]
	var factor := width / rect.size.x
	var hanging := kind == 3 or kind == 4
	var depth := 4 if front else (-4 if kind < 3 else LEDGE_DEPTH+1)
	var blade := _sprite(leaves, rect, at, Vector2.ONE * factor, depth)
	blade.offset = -Vector2(rect.size.x * .5, rect.size.y * (.15 if hanging else (.5 if kind == 5 else .91)))
	blade.flip_h = flip
	blade.rotation = angle
	blade.modulate = Color(.79,.85,.89) if kind != 1 and kind != 4 else Color(.79,.78,.81)
	if front or hanging:
		front_plants.append(blade)
	return blade


# Reuse rendered actor pixels, including the current animation frame.
# Restrict the through-wall tint to the opaque part of each near sprite.
var covers: Array[Sprite2D] = []
var ghosts: Array[Sprite2D] = []
var ghost_shader: Shader
var used := 0

var sigil: Sprite2D
var sigil_time := 0.

func _prepare_sigil():
	var door = entrances[2].gate
	var frames: SpriteFrames = door.door_sprite.sprite_frames
	var clip: StringName = door.opening_animation
	var frame := frames.get_frame_texture(clip,frames.get_frame_count(clip)-1) as AtlasTexture
	# Spin only the three coloured strands of the final opening frame.
	# The filigree, split shutters and bright center stay registered.
	var center := frame.region.get_center()+Vector2(0,54)
	var box := Rect2(center-Vector2(136,136),Vector2(272,272))
	sigil = _sprite(frame.atlas,box,Vector2(2384,3721),Vector2(.82,.86)*door.global_scale,-4)
	sigil.centered = true
	sigil.hide()
	sigil.region_filter_clip_enabled = false
	var threads := Shader.new()
	threads.code = FileAccess.get_file_as_string(ART+"triune.gdshader")
	var glow := ShaderMaterial.new()
	glow.shader = threads
	sigil.material = glow
	sigil.material.set_shader_parameter("pivot",center/frame.atlas.get_size())
	sigil.material.set_shader_parameter("radius",Vector2(42,42)/frame.atlas.get_size())


func _prepare_highlights():
	ghosts.clear()
	used = 0
	covers.clear()
	covers.append_array(near_banks)
	ghost_shader = Shader.new()
	ghost_shader.code = FileAccess.get_file_as_string(ART+"occlusion.gdshader")
	for child in kit.get_children():
		if child is Sprite2D and is_zero_approx(child.rotation) and child.texture and not child.material:
			var size: Vector2 = child.get_rect().size*child.scale.abs()
			if size.y > 75 and size.x > 70 and child.z_index >= LEDGE_DEPTH:
				covers.append(child)
	for entry in entrances:
		covers.append(entry.leaf)
		if entry.zone != 2:
			covers.append(entry.gate.opened_high_sprite)
	covers.append(current_scene.get_node(GATE_PATH).opened_high_sprite)
	covers.append(layout.get_node("WayfarersLoomIsland/Facade"))


func _highlight_actors(player):
	var last := used
	used = 0
	_highlight(player.live_3d_visual._display,true)
	var threats := PackedVector2Array()
	for enemy in get_nodes_in_group("enemies"):
		if not enemy is Node2D or not enemy.is_visible_in_tree():
			continue
		var distance: float = enemy.global_position.distance_squared_to(player.global_position)
		if distance > 2500000.:
			continue
		var sprite := enemy.get_node_or_null("Visuals/Sprite2D") as Sprite2D
		_highlight(sprite,false)
		if sprite and distance < 640000. and threats.size() < 12:
			threats.append(sprite.global_position)
	var count := threats.size()
	threats.resize(12)
	for cloth in [veil,entrances[0].panel,entrances[1].panel,entrances[2].panel]:
		if cloth.visible:
			cloth.material.set_shader_parameter("threat_count",count)
			if count:
				cloth.material.set_shader_parameter("threats",threats)
	for j in range(used,mini(last,ghosts.size())):
		ghosts[j].hide()
		ghosts[j].texture = null


func _highlight(actor: Sprite2D, hero: bool):
	if not actor or not actor.texture or not actor.is_visible_in_tree():
		return
	var area := actor.global_transform*actor.get_rect()
	for wall in covers:
		if not wall.visible or not wall.texture or wall.modulate.a < .08:
			continue
		var zone := wall.get_rect()
		if not area.intersects(wall.global_transform*zone):
			continue
		if used == ghosts.size():
			var overlay := Sprite2D.new()
			overlay.material = ShaderMaterial.new()
			overlay.material.shader = ghost_shader
			overlay.z_index = 10
			kit.add_child(overlay)
			ghosts.append(overlay)
		var echo := ghosts[used]
		used += 1
		echo.show()
		echo.texture = actor.texture
		echo.centered = actor.centered
		echo.offset = actor.offset
		echo.global_transform = actor.global_transform
		echo.flip_h = actor.flip_h
		echo.flip_v = actor.flip_v
		echo.hframes = actor.hframes
		echo.vframes = actor.vframes
		echo.frame = actor.frame
		echo.region_enabled = actor.region_enabled
		echo.region_rect = actor.region_rect
		var tex := wall.texture
		var rect := wall.region_rect if wall.region_enabled else Rect2(Vector2.ZERO,tex.get_size())
		if tex is AtlasTexture:
			rect.position += tex.region.position
			tex = tex.atlas
		var start := rect.position/tex.get_size()
		var span := rect.size/tex.get_size()
		if wall.flip_h:
			start.x += span.x
			span.x *= -1.
		var mat := echo.material as ShaderMaterial
		mat.set_shader_parameter("cover",tex)
		mat.set_shader_parameter("strength",wall.modulate.a)
		zone = wall.global_transform*zone
		mat.set_shader_parameter("bounds",Vector4(zone.position.x,zone.position.y,zone.size.x,zone.size.y))
		mat.set_shader_parameter("crop",Vector4(start.x,start.y,span.x,span.y))
		mat.set_shader_parameter("step_uv",Vector2.ONE*2.8/actor.texture.get_size()/actor.global_scale.abs())
		mat.set_shader_parameter("ink", Color("fff0b6") if hero else Color("ff694c"))


func _breeze():
	if not is_instance_valid(kit) or not kit.visible or paused or not armed:
		return
	var player = current_scene.get_node_or_null("Player") if current_scene else null
	if not player:
		return
	_highlight_actors(player)
	var gate = entrances[2].gate
	sigil.visible = not gate.closed and gate.opened_high_sprite.visible
	if sigil.visible:
		sigil_time += kit.get_process_delta_time()
		sigil.material.set_shader_parameter("seconds",sigil_time)
	else:
		sigil_time = 0.
	_unweave(player)
	_reveal_passages(player)
	var feet: Vector2 = player.global_position + Vector2(0,69)
	var speed := clampf(player.velocity.x / 410., -1., 1.)
	var t := Time.get_ticks_msec() * .0016
	for orb in orbs:
		orb.rotation = sin(t*.91+orb.position.x)*.097
	for blade in front_plants:
		var p: Vector2 = blade.position
		if absf(feet.x-p.x) > 1500 or absf(feet.y-p.y) > 1000:
			continue
		var bounds: Rect2 = blade.transform * blade.get_rect()
		var contact: Vector2 = player.global_position.clamp(bounds.position,bounds.end)
		var brush := 1. - smoothstep(18., 86., contact.distance_to(Vector2(feet.x,clampf(contact.y,feet.y-133.,feet.y))))
		var wind := sin(t + p.x*.024) * .055 + sin(t*2.1 + p.y*.05) * .028
		blade.skew = lerp_angle(blade.skew, wind + speed * brush * .68, 1. - exp(-kit.get_process_delta_time()*10.))


# Only hang vines where their root actually meets an overhead rail.
func _ceiling_vine(kind: int, at: Vector2, width: float, flip: bool):
	var path := _trace(1)
	var distance := 150.
	var anchor := Vector2.ZERO
	for i in path.size():
		var a := path[i-1]
		var b := path[i]
		if a.x <= b.x or at.x < b.x or at.x > a.x:
			continue
		var point := a.lerp(b,(at.x-a.x)/(b.x-a.x))
		if absf(point.y-at.y) < distance:
			distance = absf(point.y-at.y)
			anchor = point
	if distance < 150.:
		_plant(kind,anchor-Vector2(0,6),width,flip)


func _garden():
	orbs.clear()
	_sky()
	front_plants.clear()
	leaves = _texture("plants")
	blossoms = _texture("grove")
	silhouette = ShaderMaterial.new()
	var ink := Shader.new()
	ink.code = """
shader_type canvas_item;
void fragment(){
	vec4 leaf = texture(TEXTURE, UV);
	COLOR = vec4(vec3(.105,.205,.31) + leaf.rgb*.09, leaf.a*.39);
}
"""
	silhouette.shader = ink
	spire = _texture("spire")
	pier_ink = ShaderMaterial.new()
	var fade := Shader.new()
	fade.code = """
shader_type canvas_item;
void fragment(){
	vec4 col = texture(TEXTURE, UV);
	COLOR = vec4(vec3(.075,.14,.20) + col.rgb*.6, col.a*.46*(1.-smoothstep(.28,.97,UV.y)));
}
"""
	pier_ink.shader = fade
	_petals()
	# Distant trees frame the climb. Save the warmer blooms for the basin.
	_tree(0,Vector2(2770,-470),1.07,false,true)
	_tree(1,Vector2(4440,-1890),1.02,false,true)
	_tree(0,Vector2(5330,-3010),1.08,true,true)
	_tree(1,Vector2(7280,-840),1.08,false,true)
	_tree(0,Vector2(5250,278),1.28,true,true)
	_tree(0,Vector2(2870,-464),.42)
	_tree(0,Vector2(3480,-1992),.37)
	_tree(1,Vector2(5180,-3852),.32)
	_tree(0,Vector2(3810,-3528),.45)
	_tree(0,Vector2(6100,-1486),.52,true)
	_tree(0,Vector2(6770,-210),.46)
	_tree(1,Vector2(5205,52),.43)
	# Keep the center of the bridge and the three approaches open.
	for ledge in replacement:
		var shape: PackedVector2Array = replacement[ledge]
		var left: Vector2 = ledge.to_global(shape[0])
		var width: float = shape[1].x - shape[0].x
		var id := int(str(ledge.name).trim_prefix("Ledge"))
		var side := .24 if id in [4,8,13,19,26,29,33] else .76
		var spot := left + Vector2(width*side, 2)
		_plant(id%3, spot, minf(width*.36,138.), id%2 == 1)
		_plant(1 if id%2 else 0, spot + Vector2(36,2), 61, true, true)
		if width > 400.:
			_plant(2 if id%2 else 0, left + Vector2(width*(1.-side), 2), 103, true)
			_plant(1, left + Vector2(width*(1.-side)-38, 3), 56, false, true)
		if id in [4,8,15,17,25,29,36,40]:
			_plant(3 if id in [4,8,25,36] else 4, left+Vector2(width*(.70 if id == 8 else .34),48), 109 if id!=8 else 143, id%2 == 0)

	for root_point in [Vector2(2996,-464),Vector2(3660,-462),
			Vector2(4092,-1215),Vector2(4440,48),Vector2(5210,54),Vector2(5110,-1222),
			Vector2(5620,-1489),Vector2(6150,-1486),Vector2(6770,-210),Vector2(7200,-210)]:
		_plant(0,root_point,163)
		_plant(2,root_point+Vector2(58,0),105,true)
		_plant(1,root_point+Vector2(-42,5),74,true,true)
		_plant(0,root_point+Vector2(20,4),55,false,true)

	# Hanging flowers pick out the overhangs. Embedded knot mosaics surround
	# the objective pockets, one for each button.
	for p in [Vector2(2860,-1540),Vector2(3270,-2876),Vector2(3900,-4142),
			Vector2(4910,-4148),Vector2(5460,-3298),Vector2(5260,-2854),
			Vector2(5870,-2128),Vector2(6780,-2278),Vector2(7100,-1555),
			Vector2(6230,-1072),Vector2(5290,-812)]:
		_ceiling_vine(3,p,155,int(p.x)%4==0)
		_ceiling_vine(4,p+Vector2(87,-8),97,true)
	for p in [Vector2(4360,-4594),Vector2(7720,-365),Vector2(4790,265)]:
		_plant(5,p,202)
	for p in [Vector2(2680,-1760),Vector2(3220,-2980),Vector2(3120,-3250),
			Vector2(4790,-4280),Vector2(5460,-3110),Vector2(5240,-1090),
			Vector2(6550,-2350),Vector2(7090,-1710),Vector2(7080,-32),
			Vector2(4530,340),Vector2(3710,-275),Vector2(5920,-1300)]:
		_plant(0,p,164,true,false,-.25)
		_plant(4,p+Vector2(-26,-20),117)
	# Short foreground patches at resting spots let the boots pass behind leaves.
	_plant(0,Vector2(4174,-3528),96,true)
	_plant(1,Vector2(4196,-3523),54,false,true)
	_plant(2,Vector2(4132,-3525),63,true,true)
	_plant(1,Vector2(3384,-458),67,false,true)
	_plant(2,Vector2(3430,-461),78,true)
	_plant(0,Vector2(3992,-2248),52,false,true)
	_plant(2,Vector2(6847,-967),56,true,true)
	if not process_frame.is_connected(_breeze):
		process_frame.connect(_breeze)


# Small windblown petals sit behind actors. Keep them off the collision layer.
func _drift(at: Vector2, tint: Color):
	var drift := CPUParticles2D.new()
	drift.position = at
	drift.z_index = -6
	drift.amount = 15
	drift.lifetime = 5.0
	drift.preprocess = 5.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(132,47)
	drift.direction = Vector2(.85,.6)
	drift.gravity = Vector2(0,10)
	drift.spread = 39
	drift.initial_velocity_min = 18
	drift.initial_velocity_max = 62
	drift.angular_velocity_min = -155
	drift.angular_velocity_max = 145
	drift.scale_amount_min = .35
	drift.scale_amount_max = .85
	drift.texture = petal
	drift.color = tint
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0., .15, .72, 1.])
	ramp.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	drift.color_ramp = ramp
	kit.add_child(drift)


func _petals():
	petal = GradientTexture2D.new()
	petal.width = 14
	petal.height = 7
	petal.fill = GradientTexture2D.FILL_RADIAL
	petal.fill_from = Vector2(.5,.5)
	petal.fill_to = Vector2(1.,.5)
	petal.gradient = Gradient.new()
	petal.gradient.offsets = PackedFloat32Array([0.,.55,1.])
	petal.gradient.colors = PackedColorArray([Color.WHITE,Color(.96,.97,1,.92),Color(.7,.84,1,0)])
	for p in [Vector2(3100,-690),Vector2(3560,-2194),Vector2(3920,-3750),
			Vector2(6110,-1742),Vector2(6880,-413)]:
		_drift(p,Color(.75,.91,1,.85))
	_drift(Vector2(4900,-190),Color(1,.72,.74,.86))
	_drift(Vector2(4950,-4010),Color(1,.76,.75,.88))


# Trial-only entrance. Keep the authored animation, prompts, and save flag.
# The near jamb stays in front of the player on the way out. The rear jamb
# and left leaf are behind the player, including on the return trip.
const GATE_PATH := "WorldArt/Rooms/BlueWing/Doors/BlueWingDoor"
const OPEN_SCALE := .81
# The painted kit is at 11, with the live player at 10 and roamers at 12.
# Hide the bottom of each sole and its elite outline behind the stone lip.
const LEDGE_DEPTH := 2
const NEAR_LEAF_Z := 13


func _foundation(origin: Vector2):
	# Align the two corbels under the unbroken brass floor.
	var support: ImageTexture = _texture("corbel")
	var block := Rect2(Vector2.ZERO, support.get_size())
	var threshold := origin + Vector2(0,352)
	for side in [-1,1]:
		var axis := threshold + Vector2(253*side,0)
		var base := _sprite(support,block,axis-Vector2(93,6),Vector2(.173,.245),3)
		base.modulate = Color(.88,.91,.98)
		base.flip_h = side == 1
	# Weathering follows the edge of the hub wall into the sill.
	_plant(1,Vector2(1848,-713),134)
	_plant(0,Vector2(1914,-713),97,true)
	_plant(1,Vector2(1904,-709),58,true,true)
	_plant(4,Vector2(1795,-679),135)
	_plant(3,Vector2(2674,-677),121,true)
	_plant(4,Vector2(2027,-663),96,true)
	_decal(1,1874,-346)
	_decal(1,2178,-1580,true)
	_plant(3,Vector2(2284,-672),106)
	_plant(4,Vector2(2450,-665),123,true)
	_plant(2,Vector2(1897,-346),99,true)
	_plant(4,Vector2(2090,-1344),132,true)
	_plant(0,Vector2(2174,-1347),122)


# Sunlit loom hall. All dimensions are in the painting's world space.
const SILKS := [
	Rect2(68,29,411,557), Rect2(1042,30,420,552),
	Rect2(610,4,130,447), Rect2(755,4,150,577),
	Rect2(21,616,430,390), Rect2(499,624,467,373), Rect2(1025,610,469,399),
]
var silks: ImageTexture


var hall_plate: Texture2D


func _hall_sky():
	hall_plate = _texture("hall")
	var plate = hall_plate
	var sky := _sprite(plate, Rect2(Vector2.ZERO,plate.get_size()), Vector2(-3050,-5550),
		Vector2(5930,10600) / plate.get_size(), -36)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
	vec2 uv = .5 + (SCREEN_UV-.5)*vec2(.87,.72) + world*vec2(.000036,.000027);
	vec3 haze = texture(TEXTURE,clamp(uv,.001,.999)).rgb;
	float foot = smoothstep(-3050.,4460.,world.y);
	float gate = smoothstep(1050.,2510.,world.x);
	haze *= mix(vec3(1.,.99,.97),vec3(.57,.51,.58),foot);
	haze = mix(haze,vec3(.31,.17,.22),.08+.37*dot(SCREEN_UV-.5,SCREEN_UV-.5));
	haze = mix(haze,vec3(.22,.32,.47),gate*.64);
	float edge = smoothstep(-3000.,-2220.,world.x)*(1.-smoothstep(2270.,2860.,world.x));
	COLOR = vec4(haze, edge);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sky.material = mat


func _warp():
	# The wheel hangs behind the central span. Fine warp threads continue
	# above and below it to orient the descent even when it's off screen.
	var wheel = _texture("wheel")
	var center := Vector2(-32,-1502)
	for side in [-1,1]:
		for d in [55,87,202,211,220,307,368,376]:
			var line := Line2D.new()
			var x: float = center.x + side*d
			var outer: float = x + side*104
			line.points = PackedVector2Array([Vector2(outer,-3200),Vector2(x,-1800),
				Vector2(x,-1310),Vector2(outer,600),Vector2(outer,2700)])
			line.width = 2. if d != 307 else 5.
			line.default_color = Color(1.,.85,.55,.56)
			line.z_index = -28
			line.antialiased = true
			kit.add_child(line)
	var halo := _sprite(wheel,Rect2(Vector2.ZERO,wheel.get_size()),center,Vector2.ONE*.625,-26)
	halo.centered = true
	halo.modulate = Color(.93,.77,.66,.57)
	halo.create_tween().set_loops().tween_property(halo,"rotation",TAU,160.).from(0.)


func _silk(kind: int, at: Vector2, width: float, front := false):
	var rect: Rect2 = SILKS[kind]
	var item := _sprite(silks,rect,at,Vector2.ONE*width/rect.size.x,4 if front else -5)
	item.offset = -rect.size * Vector2(.5,.95 if kind >= 4 else .08)
	if kind < 4:
		item.modulate = Color(.90,.79,.76,.94)
	if front:
		front_plants.append(item)


func _hall_span(id: int, at: Vector2, width: float):
	# Fit the visible lip to each existing solid. The dressing has no physics.
	if width < 850:
		var slot := id % 6 if width < 500 else 6 + id % 2
		var rect: Rect2 = ISLAND_RECTS[slot]
		var sy := .64 if width < 600 else .8
		if at.x < -2100 or at.x >= 2000:
			sy = .81 if slot < 6 else .77
		rect.position.y -= 11
		rect.size.y += 11
		var island := _sprite(islands,rect,at-Vector2(0,11*sy+3),Vector2(width/rect.size.x,sy),LEDGE_DEPTH)
		island.flip_h = id % 3 == 1
	else:
		var count := 2 if width > 2000 else 1
		var span := width/count
		for i in count:
			var row := 0 if id == 43 else (id+i)%3
			_sprite(bridges,Rect2(55,TOPS[row]-9,1565,245),at+Vector2(i*span,-10.2),Vector2(span/1565.,.8),LEDGE_DEPTH)
	if at.x < -2100 or at.x >= 2000:
		return
	# Keep both ends clear of tall props, and leave several quiet landings.
	if id % 3 != 0:
		var foot := at + Vector2(width*(.23 if id%2 else .79),3)
		_silk(4+id%2,foot,76+id%31)
		_silk(5-id%2,foot+Vector2(-39,2),41,true)
	if id in [3,21,37,42,52,71,79]:
		_silk(2+id%2,at+Vector2(width*.5,72),40)
	if id in [16,31,74]:
		for side in [-1,1]:
			_silk(0 if id in [16,43] else 1,at+Vector2(width*(.5+side*.39),45),156)
			_silk(3,at+Vector2(width*(.5+side*.29),66),44)


func _hall():
	silks = _texture("silk")
	_hall_sky()
	_warp()
	var count := 0
	for ledge in layout.get_node("PlatformCollision").get_children():
		var at: Vector2 = ledge.to_global(ledge.polygon[0])
		if at.x <= -2100 or at.x >= 2000:
			continue
		var width: float = ledge.to_global(ledge.polygon[1]).x-at.x
		count += 1
		_hall_span(int(str(ledge.name).trim_prefix("Ledge")),at,width)
	assert(count == 31)
	for at in [Vector2(-215,-4540),Vector2(-786,-1216),
			Vector2(1080,60),Vector2(953,1596),Vector2(1398,3387)]:
		_silk(6,at,139)
		_silk(4,at+Vector2(72,0),76)
	_silk(5,Vector2(-515,571),165)
	_silk(4,Vector2(-617,572),90)
	_silk(3,Vector2(31,676),62)
	_silk(5,Vector2(-581,-2249),125)
	for at in [Vector2(-490,-2250),Vector2(287,-1990),Vector2(-890,-1730),
			Vector2(510,-1160),Vector2(-819,131),Vector2(362,1576),Vector2(-850,3245)]:
		_drift(at,Color(1.,.74,.32,.8))
	# Ochre flowers give way to cool blue clusters on the last jump.
	_silk(4,Vector2(572,-1217),111)
	_plant(1,Vector2(645,-1218),110)
	_plant(2,Vector2(1064,-1218),144)
	_plant(0,Vector2(1101,-1216),62,false,true)
	_silk(4,Vector2(1740,-710),73)
	_plant(2,Vector2(1789,-710),112)
	_plant(0,Vector2(1840,-710),68,false,true)
	_silk(5,Vector2(-1833,1590),82)
	_trim_hall()
	for at in [Vector2(-1108,4411),Vector2(728,4400)]:
		_silk(4,at,175)
		_silk(5,at+Vector2(72,0),115)
		_silk(4,at+Vector2(-107,3),60,true)


func _trim_hall():
	# Mark the descent with paired ivory pennants. Larger textile pieces
	# are attached to the rock itself, clear of the route between landings.
	for at in [Vector2(-571,-4925),Vector2(561,-4914),Vector2(-863,-3115),
			Vector2(826,-3078),Vector2(-2022,-1315),Vector2(1891,-1501)]:
		_silk(0,at,220)
	for at in [Vector2(-322,-4907),Vector2(313,-4907),Vector2(-557,-3121),
			Vector2(548,-3076),Vector2(-1760,-1324),Vector2(1714,-1625)]:
		_silk(3,at,59)
	for at in [Vector2(-1050,-4440),Vector2(1040,-4440),Vector2(-1470,-2970),
			Vector2(1515,-3073),Vector2(-1840,-1980),Vector2(1853,-2220),
			Vector2(1881,-421),Vector2(2380,1630),Vector2(2380,2070),
			Vector2(-2087,1840),Vector2(-1852,4350),Vector2(1810,4340)]:
		_decal(0,at.x,at.y)
	for at in [Vector2(-563,-3365),Vector2(557,-3342),Vector2(-1082,-3860),
			Vector2(1039,-3876),Vector2(-2228,254),Vector2(2479,809),
			Vector2(-2257,3146),Vector2(2301,2656),Vector2(-716,4597),Vector2(815,4629)]:
		_decal(1,at.x,at.y)
	for at in [Vector2(-1140,-3112),Vector2(1220,-2896),Vector2(-1626,-2450),
			Vector2(-1869,-1350),Vector2(1835,-46),Vector2(2289,1341),
			Vector2(-2048,2141),Vector2(-520,4390)]:
		_decal(3,at.x,at.y)
	for at in [Vector2(-676,-3542),Vector2(487,-3529),Vector2(-2225,-448),
			Vector2(-1825,4154),Vector2(1725,4167)]:
		_silk(5,at,146)
		_silk(4,at+Vector2(78,0),72,true)


# The veil is a foreground layer only. Its clock starts when a player
# actually crosses the released gate, independently of the animation signal.
const UNWEAVE_SECONDS := 1.55
# Cut the cloth to navigable space, retaining its original UV registration.
# Sub-bays separated by rock disappear with the same reveal as the main bay.
func _tailor(tex: Texture2D, corner: Vector2, size: Vector2, flip: bool, archive := false) -> Node2D:
	var cloth := Node2D.new()
	kit.add_child(cloth)
	cloth.z_index = -13
	var bay := PackedVector2Array([corner,corner+Vector2(size.x,0),corner+size,corner+Vector2(0,size.y)])
	var route := _trace(1)
	# Extend the fabric under Yellow's curved shoulder, past the square corner
	# of the painted ceiling. Keep the authored collision path untouched here.
	if archive:
		route[75] = Vector2(-2970,885)
		route[76] = Vector2(-2980,880)
	for patch in Geometry2D.intersect_polygons(bay,route):
		var piece := Polygon2D.new()
		var uv := PackedVector2Array()
		for point in patch:
			var st: Vector2 = (point-corner)/size
			if flip:
				st.x = 1.-st.x
			uv.append(st*tex.get_size())
		piece.polygon = patch
		piece.texture = tex
		piece.uv = uv
		piece.use_parent_material = true
		cloth.add_child(piece)
	return cloth

var veil: Node2D
var weave: ShaderMaterial
var unweaving := false
var reveal := 0.


func _facade(origin: Vector2):
	var cloth: ImageTexture = _texture("veil")
	veil = _tailor(cloth,origin+Vector2(303,-942),Vector2(1700,1560),false)
	weave = ShaderMaterial.new()
	weave.shader = Shader.new()
	weave.shader.code = FileAccess.get_file_as_string(ART + "unweave.gdshader")
	veil.material = weave
	unweaving = false
	reveal = 0.


func _reset_view():
	# Direct review stops skip the entrance. Already-open gates on a retry
	# stay uncovered, including when entering from the garden side.
	var gate = current_scene.get_node(GATE_PATH)
	unweaving = false
	reveal = 1. if not gate.closed or stop < 8 else 0.
	veil.visible = reveal == 0.
	weave.set_shader_parameter("progress",reveal)


func _unweave(player: Node2D):
	if not veil.visible:
		return
	var gate = current_scene.get_node(GATE_PATH)
	var pos := player.global_position
	weave.set_shader_parameter("hero",pos)
	if pos.x >= gate.global_position.x and (absf(pos.y-gate.global_position.y) < 420. or pos.x > gate.global_position.x+315.):
		if gate.closed:
			# A debug placement inside Blue bypassed the gate.
			veil.visible = false
			return
		if gate.blocker_shape.disabled and not gate._is_opening:
			unweaving = true
	if not unweaving:
		return
	reveal = minf(1.,reveal + kit.get_process_delta_time()/UNWEAVE_SECONDS)
	weave.set_shader_parameter("progress",reveal)
	if reveal >= 1.:
		veil.visible = false
		unweaving = false


func _arch():
	var gate = current_scene.get_node(GATE_PATH)
	var arch = _texture("arch")
	var origin: Vector2 = layout.to_local(gate.global_position)
	_foundation(origin)
	_facade(origin)
	_surround(3,origin+Vector2(0,358),arch)
	var anim: AnimatedSprite2D = gate.door_sprite
	blue_depth = anim.z_index
	anim.animation_changed.connect(_gate_passage.bind(gate, false))
	anim.animation_finished.connect(_gate_passage.bind(gate, true))


func _gate_passage(gate, clear: bool):
	# DemoDoor normally releases the blocker immediately. Keep the existing
	# shape in place through the charge-up, until the two leaves separate.
	if not active or gate.closed:
		return
	gate.blocker_shape.set_deferred("disabled", clear)


func _gate_style():
	var gate = current_scene.get_node(GATE_PATH)
	gate.get_node("GateWall").visible = not active
	gate.get_node("GateFooting").visible = not active
	gate.show_opened_leaves = active
	var anim: AnimatedSprite2D = gate.door_sprite
	anim.z_index = 2 if active else blue_depth
	anim.scale = Vector2.ONE * (OPEN_SCALE if active else .98)
	anim.position.y = 352 * (1. - OPEN_SCALE) if active else 0.
	# Each open texture is a 335 x 735 crop from the final 1024px frame.
	for wing in [gate.opened_low_sprite, gate.opened_high_sprite]:
		var near: bool = wing == gate.opened_high_sprite
		wing.scale = Vector2.ONE * OPEN_SCALE
		wing.position = anim.position + Vector2(167.5 if near else -167.5,2.5)*OPEN_SCALE
		wing.z_index = gate.opened_high_z_index if near else gate.opened_low_z_index
		if active:
			wing.z_index = NEAR_LEAF_Z if near else 2
	if not gate.closed and not gate._is_opening:
		gate._set_opened_split_visible(active)


func _snap(key):
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.save_png(folder.path_join(key+".png")) == OK)


func _test_gate(player) -> bool:
	# Run from the wheel to the flowers, double jump to the gate,
	# use the normal two prompts, then cross back before the drop.
	var gate = current_scene.get_node(GATE_PATH)
	var normal_z: int = player.z_index
	var covered := veil.visible and reveal == 0.
	Input.action_press("move_right")
	for i in 240:
		if player.global_position.x >= 1110.:
			break
		await physics_frame
	for i in 2:
		Input.action_press("Jump")
		await _frames(33)
		Input.action_release("Jump")
		await _frames(8)
	await _frames(34)
	var landed: bool = player.is_on_floor() and player.global_position.distance_to(STOPS[8]) < 200.
	print("ARCH jump from hall=",landed," at ",player.global_position)
	await _frames(78)
	var blocked: bool = gate.closed and not gate.blocker_shape.disabled and absf(player.global_position.x - gate.global_position.x + 46) < 5
	for i in 2:
		Input.action_press("interact")
		await _frames(3)
		Input.action_release("interact")
		await _frames(12)
	await _frames(80)
	var charging: bool = gate._is_opening and not gate.blocker_shape.disabled and player.global_position.x < gate.global_position.x
	Input.action_release("move_right")
	await _frames(108)
	var held: bool = gate.blocker_shape.disabled and veil.visible and reveal == 0.
	Input.action_press("move_right")
	for i in 145:
		await physics_frame
		if player.global_position.x >= gate.global_position.x + 306:
			break
	Input.action_release("move_right")
	print("ARCH crossing x=",player.global_position.x," open=",not gate.closed," clear=",gate.blocker_shape.disabled)
	var lifting := veil.visible and reveal > 0. and reveal < 1.
	var through: bool = gate.blocker_shape.disabled and gate.opened_low_sprite.visible and gate.opened_high_sprite.visible and player.global_position.x > gate.global_position.x + 265
	var near: Sprite2D = gate.opened_high_sprite
	through = through and near.material == null and near.z_index > normal_z and near.position.x > 0.
	through = through and gate.opened_low_sprite.z_index < player.z_index
	Input.action_press("move_left")
	await _frames(98)
	Input.action_release("move_left")
	var back: bool = player.global_position.x < gate.global_position.x - 315 and player.z_index == normal_z
	print("ARCH blocked=",blocked," charge=",charging," through=",through," back=",back)
	var clear := not veil.visible and reveal == 1.
	print("ARCH facade closed=",covered," held=",held," lifting=",lifting," cleared=",clear)
	return landed and blocked and charging and through and back and covered and held and lifting and clear


func _test(scene, run, ui):
	var player = run.player
	var failed := false
	if retried:
		await _frames(48)
		var ok: bool = player.is_on_floor() and run._room == run.Room.BLUE and original.size() == 13
		var gate = scene.get_node(GATE_PATH)
		ok = ok and not veil.visible and not gate.closed and gate.blocker_shape.disabled and gate.opened_high_sprite.visible and gate.opened_low_sprite.visible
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
		var room = run.Room.CHAMBER if i >= 8 else run.Room.BLUE
		if not player.is_on_floor() or run._room != room or player.global_position.distance_to(STOPS[i]) > 80:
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
		if i in [1,HALL_START]:
			active = false
			_show_style()
			await _snap("before" if i == 1 else "hall-before")
			active = true
			_show_style()
		paused = false
	stop = HALL_START
	_go()
	await _frames(50)
	if not await _test_gate(player):
		failed = true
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


# The west wings and Triune arena share the same brass cap, but each has
# its own sky, cutout and woven seal.
const TRIUNE_SHIFT := -48.
const PASSAGES := ["RedWing/Doors/RedWingDoor", "YellowWing/Doors/YellowWingDoor",
	"BossArena/Doors/TriThreadDoor"]
const INKS := [Color(1.2,.74,.70), Color(1.18,1.,.71), Color(.94,.82,1.12)]
var entrances := []
var relics: ImageTexture
var orbs := []


func _outer_rooms():
	entrances.clear()
	relics = _texture("relics")
	var atlas := Image.load_from_file(ART+"heraldry.png")
	var arch: ImageTexture = _texture("arch")
	var corbel: ImageTexture = _texture("corbel")
	for i in PASSAGES.size():
		_passage(i,atlas,arch,corbel)
	var main := _trace(1)
	var red := main.slice(741)
	red.append_array(main.slice(0,58))
	var library: Texture2D = _texture("archives")
	var west := _slate(PackedVector2Array([Vector2(-10500,-5600),Vector2(-2070,-5600),
		Vector2(-2070,-1314),Vector2(-2280,-1314),Vector2(-2208,-458),Vector2(-2268,914),
		Vector2(-2040,1586),Vector2(-2230,2170),Vector2(-2230,5300),Vector2(-10500,5300)]),-34)
	west.modulate = Color.WHITE
	var dye := Shader.new()
	dye.code = """
shader_type canvas_item;
varying float y;
void vertex() { y = (MODEL_MATRIX*vec4(VERTEX,0.,1.)).y; }
void fragment() { COLOR.rgb *= mix(vec3(1.22,.66,.71),vec3(1.15,.96,.67),smoothstep(-435.,197.,y)); }
"""
	var mat := ShaderMaterial.new()
	mat.shader = dye
	west.material = mat
	_slate(PackedVector2Array([Vector2(2360,925),Vector2(9000,925),Vector2(9000,5300),
		Vector2(2290,5300),Vector2(2300,4162),Vector2(2230,3018)]),-34).modulate = INKS[2]
	_room_cut(red,0,_texture("dominion"))
	_room_cut(main.slice(73,242),1,library)
	for i in [2,3]:
		_room_cut(_trace(i),1,library,true)
	_room_cut(main.slice(274,363),2,_texture("cradle"))
	var count := 0
	for ledge in layout.get_node("PlatformCollision").get_children():
		var at: Vector2 = ledge.to_global(ledge.polygon[0])
		if at.x >= -2100 and (at.x < 2000 or at.y < 250):
			continue
		var width: float = ledge.to_global(ledge.polygon[1]).x-at.x
		var id := int(str(ledge.name).trim_prefix("Ledge"))
		var zone := 2 if at.x > 0 else (0 if at.y < 0 else 1)
		var first := kit.get_child_count()
		_hall_span(id,at,width)
		for j in range(first,kit.get_child_count()):
			kit.get_child(j).modulate = INKS[zone]
		_dress_span(id,at,width,zone)
		count += 1
	assert(count == 38)
	_dress_wings()
	_suspend()


func _trace(index: int) -> PackedVector2Array:
	var contour := layout.get_node("TerrainCollision/RoomContour%d" % index) as CollisionPolygon2D
	return contour.global_transform * contour.polygon


func _rock_lip(edge: PackedVector2Array, ink: Color):
	var vertices := PackedVector2Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		var along := a.direction_to(b)
		var into := Vector2(-along.y,along.x)*94.
		var n := vertices.size()
		for point in [a,b,b+into,a+into]:
			vertices.append(point)
			coords.append(point/760.)
		indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
		if i > 1:
			indices.append_array(PackedInt32Array([n,n-2,n+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var lip := MeshInstance2D.new()
	lip.mesh = ArrayMesh.new()
	lip.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	lip.texture = stone
	lip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	lip.modulate = ink
	kit.add_child(lip)


func _room_cut(path: PackedVector2Array, zone: int, plate: Texture2D, island := false):
	# Close each sky behind its doorway. Only the traced edges receive trim.
	var edge := PackedVector2Array()
	for i in path.size():
		var v := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		edge.append(path[i]+Vector2(-v.y,v.x)*9.)
	# The little dogleg at 4A would put a loop of brass in front of the
	# light. Run the painted edge under the socket between its anchors.
	# The source contour and the trigger are unchanged.
	if zone == 1:
		var bend := path.find(Vector2(-5678,2402))
		if bend > 0 and bend+1 < edge.size():
			edge[bend] = edge[bend-1].lerp(edge[bend+1],.46)
	var view := Polygon2D.new()
	view.polygon = edge
	view.texture = plate
	view.z_index = -32
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FileAccess.get_file_as_string(ART+"wing_sky.gdshader")
	mat.set_shader_parameter("region",zone)
	mat.set_shader_parameter("hall",hall_plate)
	view.material = mat
	kit.add_child(view)
	if island:
		edge.append(edge[0])
	# Sky and distant stone are behind actors. Repeat only the solid
	# side of the wall in front to conceal hands and feet beyond its rim.
	# The stone returns replace the flat rims across the four doorheads.
	var rim := edge
	if not island:
		match zone:
			0:
				_rim(edge.slice(0,2),border_trim)
				rim = edge.slice(8)
			1:
				rim = edge.slice(4)
				var patch := Polygon2D.new()
				patch.polygon = PackedVector2Array([Vector2(-2995,859),Vector2(-2730,859),
					Vector2(-2263,974),Vector2(-2210,950),Vector2(-2017,1585),Vector2(-2979,1585)])
				patch.texture = plate
				patch.material = mat
				patch.z_index = -16
				kit.add_child(patch)
				_archive_light(plate)
			2:
				rim = edge.slice(0,-1)
	_rock_lip(rim,INKS[zone])
	_rim(rim,border_trim)


func _archive_light(plate: Texture2D):
	var glow := _sprite(plate,Rect2(Vector2.ZERO,plate.get_size()),Vector2(ARCHIVE_X-180,1056),
			Vector2(360,536)/plate.get_size(),-15)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = vec2(.57,.57)+(UV-.5)*vec2(.175,.37);
	vec3 ink = mix(texture(TEXTURE,uv).rgb,vec3(.82,.5,.18),.19);
	float dist = abs(UV.x-.5);
	ink *= .95-.28*smoothstep(.08,.4,dist);
	COLOR = vec4(ink,1.-smoothstep(.37,.48,dist));
}
"""
	glow.material = mat


func _relic(which: int, at: Vector2, size: float, depth := -5, flip := false):
	var rect := Rect2((which%3)*512,512 if which>2 else 0,512,512)
	var item := _sprite(relics,rect,at,Vector2.ONE*size/512.,depth)
	item.offset = Vector2(-256,-40 if which in [1,5] else -484)
	item.modulate = Color(.89,.84,.83)
	item.flip_h = flip
	if which == 5:
		item.z_index = -18
		item.modulate.a = .61
		orbs.append(item)
	return item


func _dress_span(id: int, at: Vector2, width: float, zone: int):
	var edge := at + Vector2(width*(.18 if id%2 else .82),2)
	if zone == 0:
		if id in [6,7,9,23,35]:
			_relic(1,at+Vector2(width*.5,67),221)
		if id in [6,10,14,23,27,32]:
			_relic(0,edge,142)
			_drift(edge-Vector2(50,226),Color(1.,.37,.12,.9))
		if id in [9,12,18,24,28,34]:
			_relic(2,edge,99,-6,id%2 == 0)
		if id in [7,11,20,23,28,32]:
			_silk(5,at+Vector2(60,2),67)
	elif zone == 1:
		if id in [45,49,59,63,77]:
			_relic(5,at+Vector2(width*.5,76),157)
		if id in [45,46,56,59,62,68,77]:
			_relic(4,edge,96)
		if id in [45,59,63]:
			_relic(3,at+Vector2(130,2),217)
		if id in [49,55,68,69,80]:
			_silk(4,at+Vector2(42,2),71)
	elif id in [60,61,67,72,81]:
		_silk(3,at+Vector2(width*.5,91),41)


func _dress_wings():
	for at in [Vector2(-7800,-455),Vector2(-7040,-456),Vector2(-5220,-456),Vector2(-3570,-457)]:
		_relic(0,at,169)
		_relic(2,at+Vector2(86,4),105)
		_drift(at-Vector2(35,266),Color(1.,.47,.17,.78))
	for at in [Vector2(-7890,-4380),Vector2(-4290,-3850),Vector2(-5100,-2130),
			Vector2(-6810,-2120),Vector2(-3490,-2150)]:
		_relic(1,at,268,4)
	for at in [Vector2(-8120,1837),Vector2(-7470,3143),Vector2(-4030,4406),
			Vector2(-3470,4406),Vector2(-4870,4406),Vector2(-5250,4406),Vector2(-6910,3642),
			Vector2(-5500,1572),Vector2(-4790,1572),Vector2(-6630,1355)]:
		_relic(3,at,318)
		_relic(4,at+Vector2(110,0),123)
		_drift(at-Vector2(0,450),Color(1.,.89,.46,.95))
	for at in [Vector2(-3750,722),Vector2(-5290,490),Vector2(-7625,225),Vector2(-4510,1945)]:
		_relic(5,at,211)
	for at in [Vector2(-8690,-2710),Vector2(-5350,-3500),Vector2(-3440,-2290),
			Vector2(-8350,2300),Vector2(-2850,3100),Vector2(3930,4610),Vector2(6540,4610)]:
		_decal(1,at.x,at.y)
	for at in [Vector2(4000,2285),Vector2(5330,2286),Vector2(6780,2345)]:
		_silk(3,at,64)
		_drift(at+Vector2(0,80),Color(.84,.78,1.,.62))


# Positions use the painting's world coordinates. Each paired rail runs from
# the existing brass on the ceiling to the sill. The recess follows the same
# pointed arch for all four gates, leaving the silhouette free to vary.
const ARCHIVE_X := -2380.
const APPROACH_EXTENSION := 202.
const UPPER_STEP := 146.
var blue_depth: int
var archive_x: float
var archive_route: PackedVector2Array
var woven_route: PackedVector2Array
var step_x: float
var near_banks: Array[Sprite2D] = []
var rail_joints: Array[Vector2] = []


func _archive_fit():
	var gate := current_scene.get_node("WorldArt/Rooms/"+PASSAGES[1]) as Node2D
	archive_x = gate.global_position.x
	var step := layout.get_node("PlatformCollision/Ledge50") as CollisionPolygon2D
	step_x = step.position.x
	var contour := layout.get_node("TerrainCollision/RoomContour1") as CollisionPolygon2D
	archive_route = contour.polygon
	woven_route = archive_route.duplicate()
	# Ease the longer sill back into the painted cliff below the lip.
	for j in 11:
		woven_route[241+j].x += APPROACH_EXTENSION * (1.-smoothstep(2.,6.,j))
	_archive_style(true)


func _archive_style(woven: bool):
	var gate := current_scene.get_node("WorldArt/Rooms/"+PASSAGES[1]) as Node2D
	gate.global_position.x = ARCHIVE_X if woven else archive_x
	layout.get_node("PlatformCollision/Ledge50").position.x = step_x + (UPPER_STEP if woven else 0.)
	layout.get_node("TerrainCollision/RoomContour1").polygon = woven_route if woven else archive_route


func _rail(knots: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in knots:
		pts.append(Vector2(k[0],k[1]))
	var curve := PackedVector2Array()
	for i in pts.size()-1:
		for j in 5:
			curve.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(0,i-1)],
					pts[mini(pts.size()-1,i+2)],j*.2))
	curve.append(pts[-1])
	return curve


func _mend(at: Vector2, size: float, angle: float):
	var seam := _sprite(details,Rect2(748,4,219,510),at,Vector2.ONE*size,3)
	seam.centered = true
	seam.rotation = angle
	seam.modulate = Color(1.1,1.04,.89)


func _surround(i: int, foot: Vector2, arch: Texture2D):
	var left: PackedVector2Array
	var right: PackedVector2Array
	match i:
		0: # Red has a heavy projecting shoulder and a broken return.
			left = _rail([[-3026,-1394],[-3071,-1301],[-3204,-1224],[-3262,-1140],
				[-3253,-1056],[-3184,-978],[-3184,-882],[-3234,-806],[-3230,-719],
				[-3170,-617],[-3186,-451]])
			right = _rail([[-2340,-1235],[-2383,-1149],[-2372,-1056],[-2416,-997],
				[-2458,-898],[-2444,-784],[-2384,-667],[-2391,-550],[-2424,-451]])
			_mend(Vector2(-3094,-1147),.51,-.48)
			_mend(Vector2(-2438,-661),.32,.13)
			_decal(2,-3199,-1044,true)
		1: # H, a pinched waist under the library's repaired vault.
			left = _rail([[-2993,871],[-2981,909],[-2939,951],[-2841,968],[-2778,1007],
				[-2744,1051],[-2731,1120],[-2759,1194],[-2810,1274],[-2820,1322],
				[-2808,1375],[-2758,1450],[-2754,1518],[-2780,1595]])
			right = _rail([[-2120,546],[-2116,636],[-2065,693],[-1947,733],[-1902,800],
				[-1906,877],[-1934,933],[-2013,1024],[-2034,1101],[-2024,1168],
				[-1995,1215],[-1963,1256],[-1962,1338],[-2019,1464],[-2009,1595]])
			_mend(Vector2(-2234,766),.53,.71)
			_mend(Vector2(-2762,1316),.34,.20)
			_decal(2,-2066,928)
			_decal(2,-2792,962,true)
			_decal(2,-1998,1244)
			_decal(2,-2920,1647,true)
		2: # The loom has the largest arch, with a high cantilever over the arena.
			left = _rail([[2123,2846],[2058,2916],[1880,2968],[1785,3040],
				[1744,3170],[1822,3376],[1815,3516],[1742,3673],[1744,3816],
				[1814,4011],[1800,4171]])
			right = _rail([[3190,3007],[3130,3031],[2978,3088],[2899,3166],
				[2895,3282],[2966,3447],[2978,3641],[2897,3888],[2913,4171]])
			_mend(Vector2(2070,3009),.78,-.56)
			_mend(Vector2(2916,3551),.47,-.13)
			_decal(2,1840,3342,true)
			_decal(3,2965,3086)
		3: # Blue flares toward the roots, with a low arch under the garden.
			left = _rail([[1940,-1366],[1988,-1291],[2013,-1196],[1992,-1098],
				[1938,-1002],[1935,-930],[1988,-808],[1996,-708]])
			right = _rail([[2801,-1548],[2758,-1475],[2745,-1389],[2797,-1271],
				[2790,-1198],[2721,-1077],[2718,-928],[2762,-806],[2720,-708]])
			_mend(Vector2(2632,-1433),.5,.68)
			_decal(2,2746,-1240)
	var tint: Color = [INKS[0],Color(1.09,.96,.81),INKS[2],Color(.82,.91,1.08)][i]
	var width: float = [309.,293.,466.,295.][i]
	var height: float = [705.,672.,1178.,693.][i]
	var bevel: float = [27.,29.,40.,25.][i]
	var near := -1 if i < 2 else 1
	var peak := foot.y-height-bevel
	var top := minf(peak-80.,minf(left[0].y,right[0].y))
	var shape := [Vector2(1,0),Vector2(1,.39),Vector2(.994,.51),Vector2(.975,.565),
		Vector2(.94,.617),Vector2(.89,.67),Vector2(.83,.72),Vector2(.745,.771),
		Vector2(.64,.82),Vector2(.52,.866),Vector2(.393,.907),Vector2(.255,.946),
		Vector2(.12,.977),Vector2(0,1)]
	for dir in [-1,1]:
		var edge := left if dir < 0 else right
		var arch_line := PackedVector2Array()
		var recess := PackedVector2Array()
		for p: Vector2 in shape:
			var at := foot+Vector2(dir*width*p.x,-height*p.y)
			arch_line.append(at)
			recess.append(at+Vector2(dir*bevel*(1.-smoothstep(.73,1.,p.y)),-bevel*smoothstep(.4,1.,p.y)))
		var wall := edge.duplicate()
		wall.append_array(recess)
		wall.append(Vector2(foot.x,top))
		wall.append(Vector2(edge[0].x,top))
		_slate(wall,-11).modulate = tint
		# Deep, dark lining behind the frame. Keep the throat clear.
		var liner := arch_line.duplicate()
		liner.append_array(PackedVector2Array([foot+Vector2(0,-.747*height),
			foot+Vector2(dir*.17*width,-.712*height),foot+Vector2(dir*.35*width,-.646*height),
			foot+Vector2(dir*.435*width,-.559*height),foot+Vector2(dir*.435*width,0)]))
		_slate(liner,-12).modulate = Color(.28,.22,.22)
		for j in range(1,recess.size()):
			var facet := _slate(PackedVector2Array([recess[j-1],recess[j],arch_line[j],arch_line[j-1]]),-11)
			facet.modulate = tint * (.51 if dir>0 else .4) * (1.+.07*(j%3))
		_ink_line(arch_line,7.,Color("100e13"),-10)
		_ink_line(recess,5.,Color("150f13"),-10)
		_ink_line(recess,1.6,Color("88705e"),-10)
		var front: bool = dir == near
		if front:
			_foreground_bank(edge,foot,dir,width,height,tint)
		var depth := 2 if front else -11
		var start := kit.get_child_count()
		_rim(edge,border_trim,depth)
		kit.get_child(start+1).modulate = Color(1.14,.87,.51)
		for stud in kit.get_children().slice(start+2):
			if stud.position.distance_to(edge[-1]) < 42.:
				stud.hide()
		# Use a single square cap at the joint, even if the floor was drawn first.
		for rivet in kit.get_children():
			if rivet is Sprite2D and rivet.texture == bridges and rivet.region_rect == Rect2(52,107,46,49) \
					and rivet.position.distance_to(edge[-1]) < 34.:
				rivet.hide()
		_stud(edge[-1],0,6)
		rail_joints.append(edge[-1])
		var span := width+bevel*.8
		var fit := Vector2(span/600.,(height+30.)/arch.get_height())
		var part := Rect2(0 if dir<0 else 600,0,600 if dir<0 else arch.get_width()-600,arch.get_height())
		var corner := foot-Vector2(span if dir<0 else 0,height+30.)
		var piece := _sprite(arch,part,corner,fit,2 if front else -10)
		piece.modulate = Color(.94,.82,.73) if i==1 else (Color.WHITE if i==3 else INKS[i])


func _ink_line(path: PackedVector2Array, width: float, ink: Color, depth: int):
	var line := Line2D.new()
	line.points = path
	line.width = width
	line.default_color = ink
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	line.z_index = depth
	kit.add_child(line)


# Carry the near pier out to the curved brass. A small alpha mask supplies
# the same contour to the hero/enemy reveal shader as to the slate shader.
func _foreground_bank(edge: PackedVector2Array, foot: Vector2, dir: int, width: float, height: float, tint: Color):
	var inner := foot.x+dir*(width+4.)
	var outer := inner
	for point in edge:
		outer = maxf(outer,point.x) if dir>0 else minf(outer,point.x)
	var origin := Vector2(minf(outer,inner),foot.y-height*.52)
	var w := ceili(absf(outer-inner)*.5)
	var h := ceili(height*.26)
	var mask := Image.create(w,h,false,Image.FORMAT_RGBA8)
	var k := 1
	for y in h:
		var row := origin.y+2.*y+1.
		while k < edge.size()-1 and edge[k].y < row:
			k += 1
		var t := inverse_lerp(edge[k-1].y,edge[k].y,row)
		var x := clampi(roundi((lerpf(edge[k-1].x,edge[k].x,t)-origin.x)*.5),0,w)
		mask.fill_rect(Rect2i(0 if dir>0 else x,y,x if dir>0 else w-x,1),Color.WHITE)
	var face := _sprite(ImageTexture.create_from_image(mask),Rect2(0,0,w,h),origin,Vector2(2,2),2)
	face.modulate = tint
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 uv;
void vertex() { uv = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy / 760.; }
void fragment() { COLOR.rgb *= texture(rock,uv).rgb; }
"""
	mat.set_shader_parameter("rock",stone)
	face.material = mat
	near_banks.append(face)


func _passage(i: int, atlas: Image, arch: Texture2D, corbel: Texture2D):
	var gate = current_scene.get_node("WorldArt/Rooms/"+PASSAGES[i])
	var pos: Vector2 = gate.global_position
	var side := 1 if i == 2 else -1
	var scale := 1.65 if i == 2 else 1.
	var foot := Vector2(pos.x,[-460.,1588.,4162.][i])
	if i == 2:
		foot.x += TRIUNE_SHIFT
	_surround(i,foot+Vector2(0,7),arch)
	for dir in [-1,1]:
		var support := _sprite(corbel,Rect2(Vector2.ZERO,corbel.get_size()),
			foot+Vector2(dir*(224 if i == 2 else 356)-61,7)*scale,Vector2(.113,.141)*scale,0)
		support.modulate = INKS[i]
	var section := atlas.get_region([Rect2i(0,0,591,887),Rect2i(591,0,592,887),Rect2i(1183,0,591,887)][i])
	section.generate_mipmaps()
	var art := ImageTexture.create_from_image(section)
	var size := Vector2(1700.*(1.12 if i == 2 else 1.),1560.*(1.1 if i == 2 else 1.))
	var drop := 264. if i == 1 else 0.
	var start := foot + Vector2(282. if i == 2 else side*300.,186. if i == 2 else 265.)*scale - Vector2(0,size.y)
	if side < 0:
		start.x -= size.x
	start.y += drop
	var curtain := _tailor(art,start,size,side < 0,i == 1)
	var mat := ShaderMaterial.new()
	mat.shader = weave.shader
	mat.set_shader_parameter("drop",drop)
	mat.set_shader_parameter("masonry",true)
	mat.set_shader_parameter("silk_ink",[Vector3(.72,.09,.14),Vector3(.89,.57,.13),Vector3(.64,.52,.79)][i])
	curtain.material = mat
	# These three blockers release during the opening animation. Draw the
	# moving near side over a runner even before the split leaves take over.
	var leaf := Sprite2D.new()
	leaf.centered = false
	leaf.region_enabled = true
	leaf.region_filter_clip_enabled = true
	leaf.z_index = NEAR_LEAF_Z - kit.z_index
	kit.add_child(leaf)
	var sync := _sync_leaf.bind(gate,leaf,i)
	gate.door_sprite.frame_changed.connect(sync)
	gate.door_sprite.visibility_changed.connect(sync)
	gate.opened_high_sprite.visibility_changed.connect(sync)
	entrances.append({"gate":gate,"panel":curtain,"paint":mat,"side":side,"leaf":leaf,
			"animation_z":gate.door_sprite.z_index,
			"time":0.,"lifting":false,
			"base_scale":gate.door_sprite.scale, "base_position":gate.door_sprite.position,
			"low":gate.opened_low_sprite.position, "high":gate.opened_high_sprite.position, "zone":i})


func _sync_leaf(gate, leaf: Sprite2D, i: int):
	var anim: AnimatedSprite2D = gate.door_sprite
	# The right Triune crop includes the bright opening. Leave that light
	# behind the runner and cover them only from the inner pillar outwards.
	var triune_open: bool = i == 2 and gate.opened_high_sprite.visible
	leaf.visible = active and not gate.closed and (anim.visible or triune_open)
	if not leaf.visible:
		return
	var frame := anim.sprite_frames.get_frame_texture(anim.animation,anim.frame) as AtlasTexture
	var region := frame.region
	var width: float = region.size.x * .5 - [169.,118.,148.][i]
	var offset := Vector2(region.size.x-width if i == 2 else 0.,0.)
	leaf.texture = frame.atlas
	leaf.region_rect = Rect2(region.position+offset,Vector2(width,region.size.y))
	leaf.global_transform = anim.global_transform.translated_local(offset-region.size*.5)


func _style_passages():
	for entry in entrances:
		var gate = entry.gate
		gate.fog_panel.visible = not active and gate.fog_panel_enabled and gate.closed
		# Each pair is cropped from its own final 1024-square animation frame.
		# Scale only the art so the release and the split layers stay registered.
		var i: int = entry.zone
		gate.door_sprite.z_index = 2 if active else entry.animation_z
		gate.opened_high_sprite.z_index = gate.opened_high_z_index
		# Far stone at 1, leaf at 2, crossing player at 3. The original -5
		# leaf disappears behind the new recessed stone on one side.
		gate.opened_low_sprite.z_index = 2 if active else gate.opened_low_z_index
		if active:
			gate.opened_high_sprite.z_index = 2 if i == 2 else NEAR_LEAF_Z
		var fit: Vector2 = [Vector2(.80,.85),Vector2(.782,.809),Vector2(.82,.86)][i]
		var shift: float = [8.,50.5,46.][i]
		var anim: AnimatedSprite2D = gate.door_sprite
		anim.scale = fit if active else entry.base_scale
		anim.position = entry.base_position
		if active:
			anim.position.y = shift
			if i == 2:
				anim.position.x += TRIUNE_SHIFT/gate.global_scale.x
		for half in [gate.opened_low_sprite,gate.opened_high_sprite]:
			var high: bool = half == gate.opened_high_sprite
			var x: float = [-255.,-229.5,220.5][i] if high else [257.,197.5,-162.5][i]
			var y: float = [-6.5,-7.,13.][i]
			half.scale = fit if active else Vector2.ONE
			half.position = anim.position+fit*Vector2(x,y) if active else (entry.high if high else entry.low)
		_sync_leaf(gate,entry.leaf,i)


func _passage_busy() -> bool:
	for entry in entrances:
		if entry.gate._is_opening:
			return true
	return false


func _reset_passages():
	for entry in entrances:
		var gate = entry.gate
		var at: Vector2 = TOUR[stop]
		var inside: bool = (at.x-gate.global_position.x)*entry.side > 0. and (at.y<0.) == (gate.global_position.y<0.)
		entry.panel.visible = gate.closed and not inside
		entry.lifting = false
		entry.time = 0.
		entry.paint.set_shader_parameter("progress",0.)


func _reveal_passages(player: Node2D):
	var at := player.global_position
	for entry in entrances:
		var gate = entry.gate
		if not entry.panel.visible:
			continue
		entry.paint.set_shader_parameter("hero",at)
		var delta: Vector2 = at-gate.global_position
		if not gate.closed and delta.x*entry.side >= 0 and absf(delta.y)<720.:
			entry.lifting = true
		if entry.lifting:
			entry.time = minf(1.,entry.time+kit.get_process_delta_time()/UNWEAVE_SECONDS)
			entry.paint.set_shader_parameter("progress",entry.time)
			if entry.time >= 1.:
				entry.panel.visible = false


func _sling(a: Vector2, b: Vector2):
	# The side chains on the crown standard share a link pitch. Join
	# full sections to support the platforms without adding colliders.
	var n := ceili(a.distance_to(b)/155.)
	var angle := (b-a).angle()-PI*.5
	for j in n:
		var link := _sprite(relics,Rect2(620,64,35,158),a.lerp(b,float(j)/n),
			Vector2(1.,a.distance_to(b)/n/155.),-7)
		link.offset = Vector2(-17,0)
		link.rotation = angle
		link.modulate = Color(.8,.65,.64)
	_stud(a,0.,3)


func _suspend():
	for ends in [[Vector2(-7740,-4392),Vector2(-7970,-3784)],
			[Vector2(-6770,-4378),Vector2(-6590,-3784)],
			[Vector2(-3640,-3850),Vector2(-3460,-3532)],
			[Vector2(-2830,-3870),Vector2(-2890,-3532)],
			[Vector2(-7050,-2050),Vector2(-7220,-1732)],
			[Vector2(-5980,-2080),Vector2(-5840,-1732)]]:
		_sling(ends[0],ends[1])
	# Hanging needlework and the spines of the archive have a lighter rhythm.
	for p in [Vector2(-7820,824),Vector2(-6420,824),Vector2(-7560,2616),
			Vector2(-7070,2616),Vector2(-4950,2868),Vector2(-4460,2868)]:
		var line := Line2D.new()
		line.points = PackedVector2Array([p-Vector2(0,590 if p.y<1000 else (420 if p.y<2700 else 884)),p])
		line.width = 3.
		line.default_color = Color(.82,.57,.25,.85)
		line.z_index = -8
		kit.add_child(line)
		_silk(2,p+Vector2(0,50),34)
	for p in [Vector2(-6280,-2520),Vector2(-4590,-2512),Vector2(-3850,-2510)]:
		_relic(2,p,136)
		_silk(5,p+Vector2(79,3),86)
	for p in [Vector2(-4440,-730),Vector2(-4100,-730),Vector2(-7910,-455),
			Vector2(-6960,-455),Vector2(-5320,-456),Vector2(-3500,-457)]:
		_silk(5,p,117)
		_silk(4,p+Vector2(53,3),56,true)
	for p in [Vector2(-3750,-2318),Vector2(-5610,-2306),Vector2(-6700,-2311),
			Vector2(-8720,-1520),Vector2(-5360,-3150)]:
		_decal(0,p.x,p.y)
	for p in [Vector2(-8430,967),Vector2(-6220,2126),Vector2(-5840,1180),
			Vector2(-4290,1263),Vector2(-2850,3778),Vector2(-6950,4115)]:
		_relic(3,p,264,1)
	for p in [Vector2(-6340,4400),Vector2(-5610,4400),Vector2(-4480,4400),
			Vector2(-7190,1843),Vector2(-4130,4400)]:
		_silk(4,p,128)
		_silk(4,p+Vector2(61,5),51,true)
	var fade := ShaderMaterial.new()
	fade.shader = Shader.new()
	fade.shader.code = "shader_type canvas_item; void fragment(){ COLOR.a *= 1.-smoothstep(.27,.96,UV.y); }"
	for p in [Vector2(3520,2310),Vector2(4470,2252),Vector2(6050,2273),Vector2(7190,2273)]:
		var col := _sprite(spire,Rect2(Vector2.ZERO,spire.get_size()),p,Vector2(.39,1.06),-25)
		col.offset = Vector2(-spire.get_width()*.5,-58)
		col.modulate = Color(.58,.40,.61,.22)
		col.material = fade


# Offsets from the authored triggers to the local seats in the brass rim.
# XY follows the painted wall, Z is the half-length and W the local tilt.
const SEATS := {
	"1A": Vector4(-6,15,138,.056), "1B": Vector4(12,10,139,0),
	"2A": Vector4(-7,-6,134,-.014), "2B": Vector4(-23,0,136,-.115),
	"3A": Vector4(-10,-14,89,.012), "3B": Vector4(-19,-19,118,.222),
	"4A": Vector4(-7,-28,119,.166), "4B": Vector4(0,23,134,.013),
	"5A": Vector4(-12,-3,137,-.018), "5B": Vector4(0,-25,137,.098)
}
var mounts := []
var switches := []
var spill: Shader


func _fixtures():
	mounts.clear()
	switches.clear()
	spill = Shader.new()
	spill.code = FileAccess.get_file_as_string(ART+"spill.gdshader")
	var bronze := Shader.new()
	bronze.code = FileAccess.get_file_as_string(ART+"aperture.gdshader")
	var sockets = current_scene.get_node("WorldArt/Rooms/YellowWing/Portals")
	for key in SEATS:
		var portal = sockets.get_node("YellowPortal"+key)
		var fit: Vector4 = SEATS[key]
		var center: Vector2 = portal.global_position+Vector2(fit.x,fit.y)
		var angle: float = portal.exit_normal.angle()+fit.w
		var stamp: Texture2D = portal.get_node("WallGlow").texture
		var ring := _fixture_quad(stamp,center,angle,Vector2(180,400),Vector2(90,200),bronze,5)
		var art: AtlasTexture = portal.portal_sprite.sprite_frames.get_frame_texture(&"idle",0)
		ring.material.set_shader_parameter("carving",art.atlas)
		ring.material.set_shader_parameter("trim",border_trim)
		# Use the same riveted brass end plates as the adjacent rail.
		for side in [-1,1]:
			var plate := Sprite2D.new()
			plate.texture = bridges
			plate.centered = true
			plate.region_enabled = true
			plate.region_rect = Rect2(52,107,46,49)
			ring.add_child(plate)
			plate.global_position = center+Vector2(-5,side*(fit.z-3.)).rotated(angle)
			plate.global_scale = Vector2(.99,.65)
		var shine := _spill(stamp,center,angle)
		for item in [ring,shine]:
			item.material.set_shader_parameter("radius",fit.z)
			item.material.set_shader_parameter("phase",portal.portal_id*.63)
		# Both parts of the shortcut must stay hidden until Essence.
		portal.visibility_changed.connect(_follow_portal.bind(portal,ring,shine))
		_follow_portal(portal,ring,shine)
		mounts.append({"portal":portal,"ring":ring,"shine":shine})
	var objective = current_scene.get_node("WorldArt/Rooms/BlueWing/Objective/BlueWingObjective")
	for i in 3:
		_switch(objective.get_node("BlueButton%d"%(i+1)),i)


func _follow_portal(portal, ring: Sprite2D, shine: Sprite2D):
	if is_instance_valid(ring) and is_instance_valid(shine):
		ring.visible = portal.visible
		shine.visible = portal.visible


func _fixture_quad(tex: Texture2D, center: Vector2, angle: float, extent: Vector2,
		pivot: Vector2, shader: Shader, depth: int) -> Sprite2D:
	var quad := _sprite(tex,Rect2(Vector2.ZERO,tex.get_size()),center-pivot.rotated(angle),extent/tex.get_size(),depth)
	quad.rotation = angle
	var mat := ShaderMaterial.new()
	mat.shader = shader
	quad.material = mat
	return quad


func _spill(tex: Texture2D, center: Vector2, angle: float) -> Sprite2D:
	return _fixture_quad(tex,center,angle,Vector2(480,520),Vector2(130,260),spill,7)


func _switch(button, index: int):
	var center: Vector2 = button.global_position
	var angle: float = button.global_rotation
	var frame := Transform2D(angle,center)
	# The foot of the drum extends into the rock. Two brass studs
	# pin its shoulders to the trim, leaving the active face unobstructed.
	for side in [-1,1]:
		var depth: float = [10.,-side*7.,10.][index]
		_stud(frame*Vector2(69*side,depth),angle,6)
		var fern := _plant(0,frame*Vector2(56*side,68),99,side<0,false,angle+side*.47)
		fern.z_index = 4
		var sprig := _plant(2,frame*Vector2(43*side,71),68,side>0,true,angle+side*.62)
		sprig.z_index = 6
	var shine := _spill(border_trim,center,angle-PI*.5)
	shine.material.set_shader_parameter("garden",true)
	shine.material.set_shader_parameter("phase",float(index))
	button.active_changed.connect(_switch_light.bind(shine))
	_switch_light(button,button.is_active,null,shine)
	switches.append({"sprite":button.button_sprite,"depth":button.button_sprite.z_index,"shine":shine})


func _switch_light(_button, on: bool, _actor, shine: Sprite2D):
	shine.material.set_shader_parameter("power",1. if on else 0.)


func _fixture_style():
	for mount in mounts:
		var portal = mount.portal
		portal.portal_sprite.visible = not active
		portal.get_node("WallGlow").visible = not active
	for record in switches:
		record.sprite.z_index = kit.z_index + 5 - record.sprite.get_parent().z_index if active else record.depth
