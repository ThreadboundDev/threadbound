extends SceneTree
## Run in Godot 4.8 with -- <motion directory> <supplement directory>.
## Retain native pixels, the original camera origin and a transparent border.
const OUT := "res://docs/verification/player-look-lab/cycles-c.bin"

func _init() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.size() != 2:
		quit(1)
		return
	var motion := paths[0]
	var extra := paths[1]
	# The first idle samples after landing contain a blend. Use the second
	# cycle there. Likewise, take the settled 34-frame run, starting at phase 0.
	var frames: Array[String] = []
	for segment in [[extra.path_join("loop"), 0, 8], [extra, 8, 27], [motion, 0, 71],
			[motion, 106, 132], [motion, 98, 106], [motion, 140, 188], [extra, 27, 52]]:
		for i in range(segment[1], segment[2]):
			frames.append(segment[0].path_join("prints/%04d.png" % i))
	var data := StreamPeerBuffer.new()
	data.big_endian = false
	data.put_u32(0x43424331)
	data.put_u32(frames.size())
	var texels := 0
	for path in frames:
		var image := Image.load_from_file(path)
		if not image or image.get_size() != Vector2i(1600, 1800):
			push_error("Invalid Cycles frame " + path)
			quit(2)
			return
		var box := image.get_used_rect().grow(4)
		box.size = (box.size + Vector2i(3, 3)) / 4 * 4
		var tile := image.get_region(box)
		tile.fix_alpha_edges()
		if tile.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB) != OK:
			push_error("BC7 compression unavailable.")
			quit(3)
			return
		assert(tile.get_format() == Image.FORMAT_BPTC_RGBA)
		texels += tile.get_data_size()
		var block := tile.get_data().compress(FileAccess.COMPRESSION_ZSTD)
		for n in [box.position.x, box.position.y, box.size.x, box.size.y]:
			data.put_u16(n)
		data.put_u32(block.size())
		data.put_data(block)
	var output := FileAccess.open(OUT, FileAccess.WRITE)
	if not output or not output.store_buffer(data.data_array):
		quit(4)
		return
	output.close()
	print("Packed ", frames.size(), " frames, ", texels, " BC7 bytes, ", data.get_size(), " on disk")
	quit()
