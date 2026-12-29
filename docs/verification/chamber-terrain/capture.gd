extends "res://tools/art/capture_y_guard.gd"
## Isolated art study. Launch with --deep in a disposable profile.
## Only the preview sprites are changed, never the room's collision or scene file.

const LAB := "res://docs/verification/chamber-terrain/"
const ATLAS := "res://Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png"
const CENTER := Vector2(-620, -2180)
const VIEW := Vector2(960, 540)
const DETAIL := Vector2(1165, 465)
const SCALES := {"play": 1.0, "close": 2.5}
# Atlas anchors in native pixels. Columns specify the left edge and walkable
# surface of the long and short shelves. The ledges share the same world anchors.
const ANCHORS := {
	"remaster": [762, 391, 292, 740, 238],
	"masonry": [762, 422, 282, 776, 234],
	"ruins": [760, 422, 283, 775, 234],
}


func _guard(_ui, run, player):
	assert(review.mode == review.DEEP_INK and root.size == Vector2i(1920, 1080))
	var enemy = run._spawn_enemy(0, player.global_position + Vector2(247, -42), run.roaming, 0, 1.0)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	paused = true
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if layer.layer > 0 and not "Atmosphere" in str(layer.get_path()):
			layer.hide()
	var painted = current_scene.get_node("WorldArt/PaintedChamberLayout/PaintedTerrain")
	var framing := Transform2D(0., Vector2(.83, .83), 0., VIEW - CENTER * .83)
	var kit := Node2D.new()
	kit.z_index = painted.z_index
	kit.transform = framing.affine_inverse()
	current_scene.add_child(kit)
	var styles := ["current", "original"] + ANCHORS.keys()
	if "--mended" in OS.get_cmdline_user_args():
		styles = ["masonry", "mended", "ruins", "fit"]
	for style in styles:
		painted.visible = style == "current"
		for child in kit.get_children():
			child.free()
		if style == "original":
			_original(kit)
		elif style in ["mended", "fit"]:
			_mended(kit, painted.get_parent(), framing, style == "fit")
		elif ANCHORS.has(style):
			_illustration(kit, style)
		for mode in SCALES:
			var factor = SCALES[mode]
			var focus = VIEW if mode == "play" else DETAIL
			var lens := Transform2D(0., Vector2.ONE * factor, 0., VIEW - focus * factor)
			root.canvas_transform = lens * framing
			await _draw()
			var result = root.get_texture().get_image()
			assert(result.save_png(folder.path_join(style + "-" + mode + ".png")) == OK)
			print("CAPTURE ", style, " ", mode, " ", player.get_global_transform_with_canvas().origin)
	kit.free()
	painted.show()
	print("TERRAIN STUDY COMPLETE")


func _piece(parent, tex, region: Rect2, origin: Vector2, scale_xy: Vector2):
	var item := Sprite2D.new()
	item.centered = false
	item.texture = tex
	item.region_enabled = true
	item.region_filter_clip_enabled = true
	item.region_rect = region
	item.position = origin
	item.scale = scale_xy
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(item)


func _illustration(parent, style):
	var img := Image.load_from_file(LAB + "art/" + style + ".png")
	var tex := ImageTexture.create_from_image(img)
	var a = ANCHORS[style]
	# Split the wall where the lower island begins. Overdraw the outer
	# boundary to avoid exposing the back of the wall at the screen edge.
	var s := 1080. / img.get_height()
	var wall := Vector2(s * 1.045, s)
	var x := -19.
	_piece(parent, tex, Rect2(0,0,570,684), Vector2(x,0), wall)
	_piece(parent, tex, Rect2(0,684,211,img.get_height()-684), Vector2(x,684*s), wall)
	var stretch = Vector2(1020. / (img.get_width() - a[0]), s)
	_piece(parent, tex, Rect2(680,0,img.get_width()-680,img.get_height()),
			Vector2(912 - (a[0]-680)*stretch.x, 482 - a[1]*s), stretch)
	var short_scale = 250. / a[4]
	_piece(parent, tex, Rect2(211,684,455,img.get_height()-684),
			Vector2(369 - (a[2]-211)*short_scale, 891 - (a[3]-684)*short_scale), Vector2.ONE*short_scale)


func _original(parent):
	var tex = ImageTexture.create_from_image(Image.load_from_file(ATLAS))
	# Reuse the old cornice and its central corbel for the two spans.
	for i in 2:
		_piece(parent, tex, Rect2(50,789,667,185), Vector2(912 + i*553, 471), Vector2(.83,.83))
	_piece(parent, tex, Rect2(235,789,300,185), Vector2(369,880), Vector2(.835,.835))
	# Follow the painted contour with the unmodified side tiles. Bend the
	# strip at the original wall corners, keeping the leaf edge facing right.
	var edge := PackedVector2Array([Vector2(404,0),Vector2(372,47),Vector2(364,174),
		Vector2(342,291),Vector2(315,340),Vector2(249,390),Vector2(225,433),
		Vector2(211,551),Vector2(160,735),Vector2(156,1080)])
	var row := 0.
	while row < 1080:
		var bottom = minf(1080.,row+256*.83)
		var outline := PackedVector2Array()
		var uv := PackedVector2Array()
		for y in [row, bottom]:
			var right = _boundary(edge, y)
			outline.append(Vector2(right,y))
			uv.append(Vector2(45,256+(y-row)/.83))
			if y == row:
				for p in edge:
					if p.y > row and p.y < bottom:
						outline.append(p)
						uv.append(Vector2(45,256+(p.y-row)/.83))
		outline.append(Vector2(-2,bottom))
		outline.append(Vector2(-2,row))
		uv.append(Vector2(45+_boundary(edge,bottom)/.83,256+(bottom-row)/.83))
		uv.append(Vector2(45+_boundary(edge,row)/.83,256))
		var patch := Polygon2D.new()
		patch.texture = tex
		patch.polygon = outline
		patch.uv = uv
		parent.add_child(patch)
		row = bottom


func _boundary(edge, y) -> float:
	for i in range(1, edge.size()):
		var a = edge[i-1]
		var b = edge[i]
		if b.y >= y:
			return lerpf(a.x, b.x, inverse_lerp(a.y, b.y, y))
	return edge[-1].x


# A proof for the Upper Chamber only. Read the scene's actual solids in
# camera coordinates. The kit is an isolated foreground, in gameplay pixels.
func _mended(kit, layout, framing: Transform2D, guides: bool):
	var img := Image.load_from_file(LAB + "art/mended.png")
	var tex := ImageTexture.create_from_image(img)
	var contour = layout.get_node("TerrainCollision/RoomContour1")
	var edge := PackedVector2Array()
	for v in contour.polygon:
		var p: Vector2 = framing * contour.to_global(v)
		if p.x > 0 and p.x < 490 and p.y > -100 and p.y < 1160:
			assert(edge.is_empty() or edge[-1].y < p.y)
			edge.append(p)
	assert(edge[0].y <= 0 and edge[-1].y >= 1080)
	var wall := Polygon2D.new()
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var faces := []
	# The main cliff is monotonic in Y. Match its trim to the contour
	# with a UV strip, including the exact bends between sampled rows.
	# Measure the seam under the fasteners, so projecting the panel
	# doesn't bend the pillars around each protruding brass clasp.
	var seam := PackedVector2Array([Vector2(311,60), Vector2(305,135), Vector2(298,180),
		Vector2(282,260), Vector2(263,300), Vector2(244,320), Vector2(216,340),
		Vector2(196,360), Vector2(184,380), Vector2(174,420), Vector2(162,500),
		Vector2(125,640), Vector2(116,700), Vector2(112,924)])
	var rows := range(0, 1081, 12)
	for p in edge:
		if p.y > 0 and p.y < 1080 and not rows.has(p.y):
			rows.append(p.y)
	rows.sort()
	for y in rows:
		var sy := lerpf(60., 924., y / 1080.)
		var sx := _boundary(seam, sy)
		var x := _boundary(edge, y)
		var n := points.size()
		var inset := lerpf(sx - x / 1.25, 36., smoothstep(165., 270., float(y)))
		points.append(Vector2(-1, y))
		points.append(Vector2(x + 16, y))
		uv.append(Vector2(maxf(inset, 33.), sy))
		uv.append(Vector2(sx + 12., sy))
		if n > 0:
			faces.append(PackedInt32Array([n-2, n-1, n+1, n]))
	wall.texture = tex
	wall.polygon = points
	wall.uv = uv
	wall.polygons = faces
	kit.add_child(wall)
	if guides:
		_trace(kit, edge)
	# The long shelf continues out of frame. Preserve the size of its
	# details and crop at the camera edge. The short island fits end to end.
	for key in ["Ledge16", "Ledge20"]:
		var ledge = layout.get_node("PlatformCollision/" + key)
		var left: Vector2 = framing * ledge.to_global(ledge.polygon[0])
		var right: Vector2 = framing * ledge.to_global(ledge.polygon[1])
		assert(is_equal_approx(left.y, right.y) and right.x > left.x)
		if key == "Ledge16":
			assert(right.x > 1920)
			var scale_xy := Vector2((1928. - left.x) / (1668 - 758), 1080. / img.get_height())
			# Flowers behind the foot, stone lip in front, as in the base scene.
			_piece(kit, tex, Rect2(700,380,971,41), left - Vector2(58,41)*scale_xy, scale_xy)
			kit.get_child(-1).z_index = -12
			_piece(kit, tex, Rect2(700,421,971,199), left - Vector2(58,0)*scale_xy, scale_xy)
		else:
			var s := (right.x - left.x) / 240.
			_piece(kit, tex, Rect2(250,710,320,215), left - Vector2(30,63)*s, Vector2.ONE*s)
		if guides:
			_trace(kit, PackedVector2Array([left, right]))
		print("FIT ", key, " ", left, " to ", right)


func _trace(kit, path):
	var line := Line2D.new()
	line.points = path
	line.width = 2.0
	line.default_color = Color("5dfce6")
	line.antialiased = true
	kit.add_child(line)
