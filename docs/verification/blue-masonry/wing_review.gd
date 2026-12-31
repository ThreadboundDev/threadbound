extends "res://tools/environment/blue_masonry_trial.gd"
## Run with --wing-test on the isolated launcher. Stops are direct placements.
## Only the approach and passage under each arch use movement inputs.

var failed := false


func _check(ok: bool, label: String):
	print("WING ",label," ",ok)
	if not ok:
		failed = true


func _entered():
	await super._entered()
	if not armed:
		return
	var run = current_scene.get_node("Run")
	run.spawns_paused = true
	var p = run.player
	var progress = root.get_node("DemoProgress")
	var normal_z: int = p.z_index
	var narrow := Vector2(3000, -2386)
	_check(current_scene.fits_connected_route(narrow) and not p._has_solid_overlap(narrow)
			and not run._fits_tensioner(narrow), "reject narrow Blue shelf for Tensioner")
	_check(run._fits_tensioner(Vector2(3300,-537)), "allow wide footing for Tensioner")
	_check(not art.sigil.visible, "closed Triune spindle")
	_check(art.mounts.size() == 10 and art.switches.size() == 3, "fixture count")
	var archive: Node2D = art.entrances[1].gate
	var ledge := art.layout.get_node("PlatformCollision/Ledge50") as CollisionPolygon2D
	var contour := art.layout.get_node("TerrainCollision/RoomContour1") as CollisionPolygon2D
	_check(art.near_banks.size() == 4 and art.veil.z_index < -11,"four foreground banks and tucked Blue veil")
	for entry in art.entrances:
		_check(entry.panel.z_index < -11, "tucked facade "+str(entry.zone))
	active = false
	_show_style()
	_check(archive.global_position.x == art.archive_x and ledge.position.x == art.step_x
			and contour.polygon == art.archive_route,"original archive restored")
	_check(_fixtures_match(false), "original mounts")
	active = true
	_show_style()
	_check(archive.global_position.x == Woven.ARCHIVE_X and ledge.position.x == art.step_x+Woven.UPPER_STEP
			and contour.polygon == art.woven_route, "woven archive restored")
	await _frames(2)
	# Test the exit past the brass, not just the walkable middle of the arch.
	for x in [-2945.,-2870.,-2810.,-1908.]:
		var ray := PhysicsRayQueryParameters2D.create(Vector2(x,1500),Vector2(x,1620),1,[p.get_rid()])
		var hit := root.world_2d.direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and hit.collider == contour.get_parent()
				and absf(hit.position.y-1588.) < 5.,"archive footing "+str(x))
	_check(_fixtures_match(true), "recessed mounts and locked shortcut")
	for i in 3:
		stop = [15,19,23][i]
		_go()
		await _frames(54)
		var entry: Dictionary = art.entrances[i]
		var gate = entry.gate
		var dir := "move_left" if i < 2 else "move_right"
		_check(p.is_on_floor() and gate.closed and entry.panel.visible, "approach "+str(i))
		if i == 2:
			gate.interact(p)
			_check(gate.closed and not gate.blocker_shape.disabled,"boss blocked")
			for key in [&"power",&"essence",&"balance"]:
				progress.claim_thread(key)
		Input.action_press(dir)
		await _frames(97)
		Input.action_release(dir)
		for press in 2:
			Input.action_press("interact")
			await _frames(4)
			Input.action_release("interact")
			await _frames(36)
		var near_side := -1 if i < 2 else 1
		var leaf: Sprite2D = entry.leaf
		var mid := leaf.to_global(leaf.region_rect.size*.5)
		_check(gate._is_opening and leaf.is_visible_in_tree() and (mid.x-gate.global_position.x)*near_side > 0.
				and art.kit.z_index+leaf.z_index > normal_z, "moving near leaf "+str(i))
		await _frames(148)
		_check(not gate.closed and gate.blocker_shape.disabled and entry.time == 0. and entry.panel.visible,"open and held "+str(i))
		if i == 2:
			_check(art.sigil.is_visible_in_tree() and art.sigil_time > 0., "open Triune spindle")
		Input.action_press(dir)
		await _frames(44)
		_check(entry.time > 0. and entry.time < 1., "unravel "+str(i))
		var near: Sprite2D = gate.opened_high_sprite
		var far: Sprite2D = gate.opened_low_sprite
		var cover := leaf if i == 2 else near
		var cover_z := art.kit.z_index+leaf.z_index if i == 2 else near.z_index
		_check(cover.is_visible_in_tree() and cover.material == null and cover_z > normal_z
				and far.visible and far.z_index > art.kit.z_index-10 and far.z_index < p.z_index and near.position.x*near_side > 0.
				and (i != 2 or (near.z_index < p.z_index and leaf.global_position.x > gate.global_position.x)),
				"opaque near leaf "+str(i))
		await _frames(94)
		Input.action_release(dir)
		await _frames(12)
		_check(not entry.panel.visible and entry.time == 1. and run._room == [run.Room.RED,run.Room.YELLOW,run.Room.BOSS][i],"inside "+str(i))
		if i == 1:
			await _portals(p,progress)
	quit(1 if failed else 0)


func _fixtures_match(woven: bool) -> bool:
	for mount in art.mounts:
		var portal = mount.portal
		var lit: bool = woven and portal.visible
		if mount.ring.is_visible_in_tree() != lit or mount.shine.is_visible_in_tree() != lit:
			return false
		if portal.portal_sprite.visible == woven or portal.get_node("WallGlow").visible == woven:
			return false
		if mount.shine.global_transform.x.normalized().dot(portal.exit_normal) < .95:
			return false
	for record in art.switches:
		if record.shine.is_visible_in_tree() != woven:
			return false
		if (record.sprite.z_index == record.depth) == woven:
			return false
	return true


func _portals(p: Node2D, progress: Node):
	var yellow := current_scene.get_node("WorldArt/Rooms/YellowWing")
	var portals := yellow.get_node("Portals")
	_check(not portals.get_node("YellowPortal3A").visible and not portals.get_node("YellowPortal3B").visible,"shortcut hidden")
	for suffix in ["1A","1B","2A","2B","4A","4B","5A","5B","3A","3B"]:
		if suffix == "3A":
			current_scene._place_player(yellow.get_node("Pickups/ThreadOfEssence").global_position)
			await _frames(15)
			_check(progress.has_thread(&"essence"),"Essence")
			_check(_fixtures_match(true), "shortcut light restored")
		var source = portals.get_node("YellowPortal"+suffix)
		var target = source._find_destination_portal()
		current_scene._place_player(Vector2(-3707,3900))
		await _frames(3)
		source._teleport_locks.erase(p.get_instance_id())
		# Touch the recess without an inward run-up or an Interact fallback.
		current_scene._place_player(source.global_position+source.exit_normal*42.)
		p.velocity = Vector2.ZERO
		await _frames(10)
		_check(p.global_position.distance_to(target.global_position)<400.,"contact "+suffix)
		current_scene._place_player(Vector2(-3707,3900))
		await _frames(3)
		source._teleport_locks.erase(p.get_instance_id())
		current_scene._place_player(source.global_position+source.exit_normal*92.)
		await _frames(4)
		if source.overlaps_body(p):
			source.interact(p)
		await _frames(14)
		_check(source.visible and p.global_position.distance_to(target.global_position)<400. and current_scene.fits_connected_route(p.global_position),"exit "+suffix)
