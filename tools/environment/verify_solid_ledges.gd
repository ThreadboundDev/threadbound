extends SceneTree
## Run with Godot 4.8 --headless --script res://tools/environment/verify_solid_ledges.gd
const LAYOUT := "res://Src/Environment/World/painted_chamber_layout.tscn"
var failures := 0
var probes := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var layout = load(LAYOUT).instantiate()
	var ledges := layout.get_node("PlatformCollision") as StaticBody2D
	layout.remove_child(ledges)
	layout.free()
	root.add_child(ledges)
	var player = load("res://Src/Characters/Player/player.tscn").instantiate()
	var probe := CharacterBody2D.new()
	var shape := player.get_node("CollisionShape2D").duplicate() as CollisionShape2D
	player.free()
	shape.position = Vector2.ZERO
	probe.add_child(shape)
	root.add_child(probe)
	await physics_frame
	await physics_frame
	if ledges.get_child_count() != 82:
		push_error("Expected 82 painted ledges")
		quit(1)
		return
	for surface: CollisionPolygon2D in ledges.get_children():
		var polygon := surface.polygon
		if surface.one_way_collision or surface.disabled or polygon.size() < 4:
			push_error("Invalid solid ledge " + surface.name)
			failures += 1
			continue
		var left := surface.to_global(polygon[0])
		var right := surface.to_global(polygon[1])
		var middle := (left + right) / 2.
		var low := middle.y
		for pt in polygon:
			low = maxf(low, surface.to_global(pt).y)
		_hit(probe, surface, middle + Vector2.UP * 95, Vector2.DOWN * 65)
		_hit(probe, surface, left + Vector2(-42, 10), Vector2.RIGHT * 44)
		_hit(probe, surface, right + Vector2(42, 10), Vector2.LEFT * 44)
		for weight in [0.24, 0.5, 0.76]:
			var start := Vector2(lerpf(left.x, right.x, weight), low + 72)
			_hit(probe, surface, start, Vector2.UP * (start.y - middle.y - 64))
	print("SOLID LEDGES ", ledges.get_child_count(), " / capsule sweeps ", probes, " / failures ", failures)
	probe.free()
	ledges.free()
	quit(1 if failures else 0)


func _hit(probe: CharacterBody2D, surface: CollisionPolygon2D, start: Vector2, motion: Vector2):
	probes += 1
	probe.position = start
	var hit := probe.move_and_collide(motion, true)
	var body := surface.get_parent() as StaticBody2D
	if hit and hit.get_collider() == body:
		var owner_id := body.shape_find_owner(hit.get_collider_shape_index())
		if body.shape_owner_get_owner(owner_id) == surface and hit.get_normal().dot(motion) < 0:
			return
	failures += 1
	push_error("%s missed capsule from %s moving %s" % [surface.name, start, motion])
