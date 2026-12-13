@tool
extends EditorPlugin

const DOCK_SCENE := preload("res://addons/room_greybox/room_greybox_dock.tscn")
const TILE_LAYER_SCENE := preload("res://Src/Environment/Greybox/greybox_tile_layer.tscn")
const FOLIAGE_PAINTER := preload("res://addons/room_greybox/foliage_painter.gd")
const LIGHTING_PAINTER := preload("res://addons/room_greybox/lighting_painter.gd")

var dock: Control
var _foliage_painter: FOLIAGE_PAINTER
var _lighting_painter: LIGHTING_PAINTER


func _enter_tree() -> void:
	dock = DOCK_SCENE.instantiate()
	dock.call("setup", self)
	add_control_to_bottom_panel(dock, "Room Greybox")
	_foliage_painter = FOLIAGE_PAINTER.new()
	_foliage_painter.setup(self)
	add_control_to_bottom_panel(_foliage_painter, "Foliage Painter")
	_lighting_painter = LIGHTING_PAINTER.new()
	_lighting_painter.setup(self)
	add_control_to_bottom_panel(_lighting_painter, "Lighting Painter")
	scene_changed.connect(_painter_scene_changed)


func _exit_tree() -> void:
	if is_instance_valid(_lighting_painter):
		remove_control_from_bottom_panel(_lighting_painter)
		_lighting_painter.queue_free()
	if is_instance_valid(_foliage_painter):
		_foliage_painter.cancel_stroke()
		remove_control_from_bottom_panel(_foliage_painter)
		_foliage_painter.queue_free()
	if is_instance_valid(dock):
		remove_control_from_bottom_panel(dock)
		dock.queue_free()


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if is_instance_valid(_lighting_painter) and _lighting_painter.forward_canvas_input(event):
		return true
	return is_instance_valid(_foliage_painter) and _foliage_painter.forward_canvas_input(event)


func _handles(object: Object) -> bool:
	return object is Node2D


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	if is_instance_valid(_foliage_painter):
		_foliage_painter.draw_canvas_overlay(overlay)
	if is_instance_valid(_lighting_painter):
		_lighting_painter.draw_canvas_overlay(overlay)


func _painter_scene_changed(_root: Node) -> void:
	if is_instance_valid(_foliage_painter):
		_foliage_painter.cancel_stroke()
	if is_instance_valid(_lighting_painter):
		_lighting_painter.cancel_paint()


func add_greybox_scene(scene_path: String, base_name: String, snap_to_grid: bool, properties: Dictionary = {}) -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		dock.call("set_status", "Open or create a 2D scene first.", true)
		return
	var packed := load(scene_path) as PackedScene
	if packed == null:
		dock.call("set_status", "Could not load %s" % scene_path, true)
		return
	var instance := packed.instantiate()
	var parent := _preferred_parent(root)
	var water := instance as GreyboxPolygonWater2D
	var template := _water_template(root) if water else null
	if template:
		parent = template.get_parent()
	instance.name = _unique_child_name(parent, base_name)
	for property_name in properties:
		instance.set(property_name, properties[property_name])
	if instance is Node2D:
		var position := _placement_position(root, parent)
		if water:
			var view := EditorInterface.get_editor_viewport_2d()
			var center := view.global_canvas_transform.affine_inverse() * view.get_visible_rect().get_center()
			position = parent.to_local(center) if parent is Node2D else center
			if template:
				_copy_water_presentation(water, template)
				if water.air_pocket:
					position = template.transform * _inside_water(template.points)
		if snap_to_grid:
			position = position.snapped(Vector2(128.0, 128.0))
		(instance as Node2D).position = position
	_add_owned_node(parent, instance, root)
	_select_node(instance)
	var instruction := "Move and resize it in the Inspector."
	if water:
		instruction = "Use Move Water to place it and Edit Water / Air Points to shape it."
	dock.call("set_status", "Added %s. %s" % [instance.name, instruction], false)


func _water_template(root: Node) -> GreyboxPolygonWater2D:
	var selected := _selected_polygon_water()
	if selected and not selected.air_pocket:
		return selected
	var volumes := root.get_node_or_null("Volumes")
	if volumes:
		for child in volumes.get_children():
			if child is GreyboxPolygonWater2D and not child.air_pocket:
				return child
	return null


func _copy_water_presentation(water: GreyboxPolygonWater2D, template: GreyboxPolygonWater2D) -> void:
	water.lake_presentation = template.lake_presentation
	if water.air_pocket:
		if water.lake_presentation:
			water.pocket_edge_softness = 34.0
			water.pocket_caustic_intensity = 0.025
		return
	water.painted_surface = template.painted_surface
	water.immersion_opacity = template.immersion_opacity
	water.surface_opacity = template.surface_opacity
	water.water_color = template.water_color
	water.deep_water_color = template.deep_water_color


func _inside_water(points: PackedVector2Array) -> Vector2:
	if points.size() < 3:
		return Vector2.ZERO
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var center := bounds.get_center()
	if Geometry2D.is_point_in_polygon(center, points):
		return center
	var triangles := Geometry2D.triangulate_polygon(points)
	if triangles.size() >= 3:
		return (points[triangles[0]] + points[triangles[1]] + points[triangles[2]]) / 3.0
	return center


func select_polygon_water_shape() -> void:
	var water := _selected_polygon_water()
	if water == null:
		dock.call("set_status", "Select a water or air pocket first.", true)
		return
	var polygon := water.get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
	if polygon == null:
		dock.call("set_status", "Selected water has no editable polygon.", true)
		return
	_select_node(polygon)
	dock.call("set_status", "Use Edit Points in the 2D toolbar to drag vertices. Use Move Water to move the whole volume.", false)


func select_polygon_water_root() -> void:
	var water := _selected_polygon_water()
	if water == null:
		dock.call("set_status", "Select a water polygon or its Water parent first.", true)
		return
	_select_node(water)
	dock.call("set_status", "Move the complete Water object; its fill and collision stay together.", false)


func _selected_polygon_water() -> GreyboxPolygonWater2D:
	var selected := EditorInterface.get_selection().get_selected_nodes()
	if selected.size() != 1:
		return null
	var node := selected[0] as Node
	if node is GreyboxPolygonWater2D:
		return node as GreyboxPolygonWater2D
	if node is CollisionPolygon2D and node.get_parent() is GreyboxPolygonWater2D:
		return node.get_parent() as GreyboxPolygonWater2D
	return null


func select_or_add_terrain_layer() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		dock.call("set_status", "Open or create a 2D scene first.", true)
		return
	var existing := root.find_child("GreyboxTerrain", true, false) as TileMapLayer
	if existing != null:
		_select_node(existing)
		dock.call("set_status", "Terrain selected. Paint solid or one-way tiles with the TileMap palette.", false)
		return
	var layer := TILE_LAYER_SCENE.instantiate() as TileMapLayer
	var parent := _preferred_parent(root)
	_add_owned_node(parent, layer, root)
	_select_node(layer)
	dock.call("set_status", "Terrain created. Choose a solid or one-way tile and paint in the 2D view.", false)


func _select_node(node: Node) -> void:
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(node)
	EditorInterface.edit_node(node)


func _preferred_parent(root: Node) -> Node:
	var selected := EditorInterface.get_selection().get_selected_nodes()
	if selected.size() == 1 and selected[0] is Node2D:
		var selected_node := selected[0] as Node2D
		if selected_node is CollisionPolygon2D and selected_node.get_parent() is GreyboxPolygonWater2D:
			return selected_node.get_parent().get_parent()
		if (
			selected_node is GreyboxBlock2D
			or selected_node is GreyboxWater2D
			or selected_node is GreyboxPolygonWater2D
			or selected_node is GreyboxHazard2D
			or selected_node is GreyboxBumper2D
			or selected_node is TileMapLayer
		):
			return selected_node.get_parent()
		return selected_node
	return root

func _add_owned_node(parent: Node, node: Node, root: Node) -> void:
	var undo := get_undo_redo()
	undo.create_action("Add " + str(node.name))
	undo.add_do_method(parent, "add_child", node)
	undo.add_do_property(node, "owner", root)
	if node is GreyboxPolygonWater2D:
		undo.add_do_method(root, "set_editable_instance", node, true)
		undo.add_undo_method(root, "set_editable_instance", node, false)
	undo.add_do_reference(node)
	undo.add_undo_method(parent, "remove_child", node)
	undo.commit_action()


func _placement_position(root: Node, parent: Node) -> Vector2:
	if parent != root and parent is Node2D:
		return Vector2(256.0, 0.0)
	return Vector2.ZERO


func _unique_child_name(parent: Node, base_name: String) -> String:
	var candidate := base_name
	var suffix := 2
	while parent.has_node(NodePath(candidate)):
		candidate = "%s%d" % [base_name, suffix]
		suffix += 1
	return candidate
