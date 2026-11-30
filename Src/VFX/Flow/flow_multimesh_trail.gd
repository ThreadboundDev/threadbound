extends Node2D
class_name FlowMultiMeshTrail

const TRAIL_SHADER := preload("res://Src/VFX/Flow/flow_multimesh_trail.gdshader")

@export_range(3, 48, 1) var capacity := 5
@export var stamp_spacing := 72.0
@export var stamp_lifetime := 0.30
@export var minimum_capture_interval := 0.12
@export var minimum_speed := 175.0
@export var maximum_speed := 900.0
@export_range(0.0, 1.0, 0.01) var maximum_opacity := 0.20
@export var upward_drift := 0.0
@export var fade_distance := 280.0

var _write_index := 0
var _last_stamp_position := Vector2.ZERO
var _has_last_position := false
var _enabled := false
var _trail_color := Color(0.96, 0.67, 0.24, 1.0)
var _sprites: Array[Sprite2D] = []
var _ages: Array[float] = []
var _lifetimes: Array[float] = []
var _drift: Array[Vector2] = []
var _materials: Array[ShaderMaterial] = []
var _source_visual: Node2D
var _capture_cooldown := 0.0
var _snapshot_textures: Array[ImageTexture] = []
var _readback_pending := false
var _capture_generation := 0

func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = -2
	_build_pool()
	set_process(false)
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	_capture_cooldown = maxf(_capture_cooldown - delta, 0.0)
	for index in _sprites.size():
		var sprite := _sprites[index]
		if not sprite.visible:
			continue
		_ages[index] += delta
		var progress := clampf(_ages[index] / maxf(_lifetimes[index], 0.001), 0.0, 1.0)
		if progress >= 1.0:
			sprite.visible = false
			continue
		sprite.position += _drift[index] * delta
		var age_fade := pow(1.0 - progress, 1.35)
		var distance_fade := 1.0
		if is_instance_valid(_source_visual):
			distance_fade = 1.0 - clampf(
				sprite.global_position.distance_to(_source_visual.global_position) / maxf(fade_distance, 1.0),
				0.0,
				1.0
			)
		sprite.modulate.a = maximum_opacity * age_fade * distance_fade
		_materials[index].set_shader_parameter(&"progress", progress)

func set_trail_active(is_active: bool) -> void:
	if _enabled and not is_active:
		_capture_generation += 1
	_enabled = is_active
	if not is_active:
		_has_last_position = false

func set_trail_color(color: Color) -> void:
	_trail_color = color
	_trail_color.a = 1.0

func sample_motion(player_visual: Node2D, velocity: Vector2, strength: float) -> void:
	_source_visual = player_visual
	if not _enabled or not is_instance_valid(player_visual):
		_has_last_position = false
		return
	var speed := velocity.length()
	if speed < minimum_speed or speed > maximum_speed:
		_has_last_position = false
		return
	var world_position := player_visual.global_position
	if not _has_last_position:
		_last_stamp_position = world_position
		_has_last_position = true
		return
	var distance := _last_stamp_position.distance_to(world_position)
	if distance < stamp_spacing:
		return
	if _emit_stamp(player_visual, velocity, strength):
		_last_stamp_position = world_position

func _build_pool() -> void:
	for index in capacity:
		var sprite := Sprite2D.new()
		sprite.name = "BodyStamp%02d" % (index + 1)
		sprite.visible = false
		var stamp_material := ShaderMaterial.new()
		stamp_material.shader = TRAIL_SHADER
		stamp_material.set_shader_parameter(&"noise_seed", randf() * 100.0)
		sprite.material = stamp_material
		add_child(sprite)
		_sprites.append(sprite)
		_materials.append(stamp_material)
		_snapshot_textures.append(null)
		_ages.append(stamp_lifetime)
		_lifetimes.append(stamp_lifetime)
		_drift.append(Vector2.ZERO)

func _emit_stamp(
	player_visual: Node2D,
	_velocity: Vector2,
	strength: float,
	position_override := Vector2.INF
) -> bool:
	if _capture_cooldown > 0.0 or _readback_pending:
		return false
	var frame_texture := _get_visual_texture(player_visual)
	if frame_texture == null:
		return false
	if frame_texture is ViewportTexture and RenderingServer.get_rendering_device():
		_readback_pending = true
		_capture_cooldown = minimum_capture_interval
		RenderingServer.frame_post_draw.connect(
			_capture_rendered_pose.bind(
				weakref(player_visual), strength, position_override, _capture_generation
			),
			CONNECT_ONE_SHOT
		)
		return true

	var snapshot_image := frame_texture.get_image()
	if snapshot_image == null or snapshot_image.is_empty():
		return false
	_stamp_image(snapshot_image, _capture_pose(player_visual, strength, position_override))
	_capture_cooldown = minimum_capture_interval
	return true

func _capture_pose(visual: Node2D, strength: float, position_override: Vector2) -> Dictionary:
	var pose := visual.global_transform
	if position_override != Vector2.INF:
		pose.origin = position_override
	return {
		"transform": pose,
		"offset": _get_visual_offset(visual),
		"centered": _get_visual_centered(visual),
		"flip_h": _get_visual_flip_h(visual),
		"flip_v": _get_visual_flip_v(visual),
		"color": _trail_color,
		"strength": strength,
	}

func _capture_rendered_pose(
	source: WeakRef, strength: float, position_override: Vector2, generation: int
) -> void:
	var visual := source.get_ref() as Node2D
	if generation != _capture_generation or not visual:
		_readback_pending = false
		return
	var texture := _get_visual_texture(visual)
	if not texture is ViewportTexture:
		_readback_pending = false
		return
	var pose := _capture_pose(visual, strength, position_override)
	RenderingServer.call_on_render_thread(_request_viewport_readback.bind(texture.get_rid(), pose, generation))

func _request_viewport_readback(texture: RID, pose: Dictionary, generation: int) -> void:
	var device := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(texture)
	if not rid.is_valid():
		_finish_viewport_capture.call_deferred(null, pose, generation)
		return
	var format := device.texture_get_format(rid)
	var image_format: Image.Format
	match format.format:
		RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB:
			image_format = Image.FORMAT_RGBA8
		RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT:
			image_format = Image.FORMAT_RGBAH
		_:
			_finish_viewport_capture.call_deferred(null, pose, generation)
			return
	var error := device.texture_get_data_async(rid, 0, _receive_viewport_readback.bind(
		format.width, format.height, image_format, pose, generation
	))
	if error != OK:
		_finish_viewport_capture.call_deferred(null, pose, generation)

func _receive_viewport_readback(
	data: PackedByteArray, width: int, height: int, format: Image.Format, pose: Dictionary, generation: int
) -> void:
	var image: Image
	if not data.is_empty():
		image = Image.create_from_data(width, height, false, format, data)
	_finish_viewport_capture.call_deferred(image, pose, generation)

func _finish_viewport_capture(image: Image, pose: Dictionary, generation: int) -> void:
	_readback_pending = false
	if (
		generation == _capture_generation
		and is_instance_valid(_source_visual)
		and image
		and not image.is_empty()
	):
		_stamp_image(image, pose)

func _stamp_image(snapshot_image: Image, pose: Dictionary) -> void:
	var sprite := _sprites[_write_index]
	var snapshot := _snapshot_textures[_write_index]
	if (
		snapshot == null
		or Vector2i(snapshot.get_size()) != snapshot_image.get_size()
	):
		snapshot = ImageTexture.create_from_image(snapshot_image)
		_snapshot_textures[_write_index] = snapshot
	else:
		snapshot.update(snapshot_image)
	sprite.texture = snapshot
	sprite.global_transform = pose.transform
	sprite.offset = pose.offset
	sprite.centered = pose.centered
	sprite.flip_h = pose.flip_h
	sprite.flip_v = pose.flip_v
	sprite.modulate = pose.color
	sprite.modulate.a = maximum_opacity * clampf(pose.strength, 0.45, 1.0)
	sprite.reset_physics_interpolation()
	sprite.visible = true
	_ages[_write_index] = 0.0
	_lifetimes[_write_index] = stamp_lifetime * randf_range(0.9, 1.1)
	# Full-body echoes should remain registered to the sampled physics pose.
	# Atmospheric motion belongs to the surrounding motes; drifting the body
	# stamps creates a visible shimmer against a smoothing Camera2D.
	_drift[_write_index] = Vector2(0.0, -upward_drift)
	_materials[_write_index].set_shader_parameter(&"progress", 0.0)
	_materials[_write_index].set_shader_parameter(&"noise_seed", randf() * 100.0)
	_write_index = (_write_index + 1) % capacity

func _get_visual_texture(visual: Node2D) -> Texture2D:
	if visual is Sprite2D:
		return (visual as Sprite2D).texture
	if visual is AnimatedSprite2D:
		var animated := visual as AnimatedSprite2D
		if animated.sprite_frames:
			return animated.sprite_frames.get_frame_texture(animated.animation, animated.frame)
	return null

func _get_visual_offset(visual: Node2D) -> Vector2:
	if visual is Sprite2D:
		return (visual as Sprite2D).offset
	if visual is AnimatedSprite2D:
		return (visual as AnimatedSprite2D).offset
	return Vector2.ZERO

func _get_visual_centered(visual: Node2D) -> bool:
	if visual is Sprite2D:
		return (visual as Sprite2D).centered
	if visual is AnimatedSprite2D:
		return (visual as AnimatedSprite2D).centered
	return true

func _get_visual_flip_h(visual: Node2D) -> bool:
	if visual is Sprite2D:
		return (visual as Sprite2D).flip_h
	if visual is AnimatedSprite2D:
		return (visual as AnimatedSprite2D).flip_h
	return false

func _get_visual_flip_v(visual: Node2D) -> bool:
	if visual is Sprite2D:
		return (visual as Sprite2D).flip_v
	if visual is AnimatedSprite2D:
		return (visual as AnimatedSprite2D).flip_v
	return false
