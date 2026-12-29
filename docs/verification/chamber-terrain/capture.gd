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
	for style in ["current", "original"] + ANCHORS.keys():
		painted.visible = style == "current"
		for child in kit.get_children():
			child.free()
		if style == "original":
			_original(kit)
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


func _boundary(edge, y):
	for i in range(1, edge.size()):
		var a = edge[i-1]
		var b = edge[i]
		if b.y >= y:
			return lerpf(a.x, b.x, inverse_lerp(a.y, b.y, y))
	return edge[-1].x
