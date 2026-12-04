@tool
class_name ArenaRoom
extends Node3D
## Floor and walls of one room, generated from a few numbers, so the level
## can be blocked out without modelling. Doors are centred gaps in the
## north (-Z) and south (+Z) walls.

@export var size := Vector2(30.0, 30.0):
	set(value):
		size = value
		_rebuild()
@export var wall_height := 2.0:
	set(value):
		wall_height = value
		_rebuild()
@export var wall_thickness := 1.0:
	set(value):
		wall_thickness = value
		_rebuild()
@export var door_north := false:
	set(value):
		door_north = value
		_rebuild()
@export var door_south := false:
	set(value):
		door_south = value
		_rebuild()
@export var door_width := 8.0:
	set(value):
		door_width = value
		_rebuild()
## Fully transparent = no floor of its own (plain snow from the ground below).
@export var floor_color := Color(0, 0, 0, 0):
	set(value):
		floor_color = value
		_rebuild()
@export var wall_color := Color(0.7, 0.76, 0.88):
	set(value):
		wall_color = value
		_rebuild()
## PLAIN boxes, CASTLE battlements with a darker plinth, or an INTERIOR
## wall with wood panelling below and a moulding on top.
@export var wall_style := WallStyle.PLAIN:
	set(value):
		wall_style = value
		_rebuild()
## PLAIN colour, wooden PLANKS or a CHECKER of stone tiles (two shades of
## floor_color).
@export var floor_style := FloorStyle.PLAIN:
	set(value):
		floor_style = value
		_rebuild()

enum WallStyle { PLAIN, CASTLE, INTERIOR }
enum FloorStyle { PLAIN, PLANKS, CHECKER }

var _generated: Node3D
var _trim: ModelKit.Sketch


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	# Setters also run while the scene is loading, before we are in the tree.
	if not is_inside_tree():
		return
	if _generated:
		_generated.free()
	_generated = Node3D.new()
	_generated.name = "Generated"
	add_child(_generated)

	var wall_material := _make_material(wall_color, 0.9)
	_trim = ModelKit.Sketch.new()
	var half := size * 0.5
	var t := wall_thickness
	# Side walls run the full length and cover the corners.
	_add_wall(Vector3(half.x + t * 0.5, 0.0, 0.0), Vector3(t, wall_height, size.y + 2.0 * t), wall_material)
	_add_wall(Vector3(-half.x - t * 0.5, 0.0, 0.0), Vector3(t, wall_height, size.y + 2.0 * t), wall_material)
	_add_end_wall(-half.y - t * 0.5, door_north, wall_material)
	_add_end_wall(half.y + t * 0.5, door_south, wall_material)

	# Battlements, panelling and mouldings: one mesh for the whole room.
	var trim_mesh := _trim.build("")
	if trim_mesh.get_surface_count() > 0:
		var trim_node := MeshInstance3D.new()
		trim_node.mesh = trim_mesh
		_generated.add_child(trim_node)

	if floor_color.a > 0.0:
		var floor_node := MeshInstance3D.new()
		floor_node.mesh = _floor_mesh()
		floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floor_node.position.y = 0.01  # Just above the ground, below ice patches.
		_generated.add_child(floor_node)


func _floor_mesh() -> Mesh:
	var light := _make_material(floor_color, 0.7)
	if floor_style == FloorStyle.PLAIN:
		var plain := BoxMesh.new()
		plain.size = Vector3(size.x, 0.02, size.y)
		plain.material = light
		return plain
	var dark := _make_material(floor_color.darkened(0.18), 0.7)
	var sketch := ModelKit.Sketch.new()
	if floor_style == FloorStyle.PLANKS:
		# Boards along Z, staggered joints, alternating shades.
		var width := 0.6
		var count := ceili(size.x / width)
		var board_length := 3.2
		for i in count:
			var x := -size.x * 0.5 + (i + 0.5) * width
			var start := -size.y * 0.5
			var end := start + fposmod(i * 1.37, board_length) + 0.6
			var piece := 0
			while start < size.y * 0.5 - 0.05:
				end = minf(end, size.y * 0.5)
				var board := BoxMesh.new()
				board.size = Vector3(width - 0.035, 0.02, end - start - 0.035)
				sketch.add(board, light if (i + piece) % 2 == 0 else dark, Vector3(x, 0.0, (start + end) * 0.5))
				start = end
				end = start + board_length
				piece += 1
	else:
		var tile := 2.0
		var columns := ceili(size.x / tile)
		var rows := ceili(size.y / tile)
		var box := BoxMesh.new()
		box.size = Vector3(tile - 0.05, 0.02, tile - 0.05)
		for i in columns:
			for j in rows:
				var center := Vector3(-size.x * 0.5 + (i + 0.5) * tile, 0.0, -size.y * 0.5 + (j + 0.5) * tile)
				sketch.add(box, light if (i + j) % 2 == 0 else dark, center)
	# The gaps between boards and tiles show a dark backing.
	var backing := BoxMesh.new()
	backing.size = Vector3(size.x, 0.01, size.y)
	sketch.add(backing, _make_material(floor_color.darkened(0.55), 0.9), Vector3(0, -0.006, 0))
	return sketch.build("")


## North or south wall: one piece, or two pieces around a centred door.
func _add_end_wall(z: float, has_door: bool, material: Material) -> void:
	if not has_door:
		_add_wall(Vector3(0.0, 0.0, z), Vector3(size.x, wall_height, wall_thickness), material)
		return
	var piece_length := (size.x - door_width) * 0.5
	if piece_length <= 0.01:
		return  # The door takes the whole width (corridors).
	var offset := door_width * 0.5 + piece_length * 0.5
	for side: float in [-1.0, 1.0]:
		_add_wall(Vector3(offset * side, 0.0, z), Vector3(piece_length, wall_height, wall_thickness), material)


func _add_wall(center: Vector3, box_size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = center + Vector3(0.0, box_size.y * 0.5, 0.0)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var shape_node := CollisionShape3D.new()
	shape_node.shape = shape
	body.add_child(shape_node)

	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = material
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	body.add_child(mesh_node)

	_generated.add_child(body)
	_decorate_wall(center, box_size)


func _decorate_wall(center: Vector3, box_size: Vector3) -> void:
	var along_x := box_size.x >= box_size.z
	var wall_length := box_size.x if along_x else box_size.z
	match wall_style:
		WallStyle.CASTLE:
			# A darker plinth and battlements on top.
			var plinth := BoxMesh.new()
			plinth.size = box_size + Vector3(0.12, 0.0, 0.12)
			plinth.size.y = 0.45
			_trim.add(plinth, _shared_material(wall_color.darkened(0.25)), center + Vector3(0, 0.225, 0))
			var merlon := BoxMesh.new()
			merlon.size = Vector3(0.7, 0.45, box_size.z + 0.04) if along_x else Vector3(box_size.x + 0.04, 0.45, 0.7)
			var count := floori(wall_length / 1.4)
			for i in count:
				var offset := -wall_length * 0.5 + (i + 0.5) * wall_length / count
				var at := center + (Vector3(offset, 0, 0) if along_x else Vector3(0, 0, offset))
				_trim.add(merlon, _shared_material(wall_color), at + Vector3(0, box_size.y + 0.225, 0))
		WallStyle.INTERIOR:
			# Wood panelling on the lower half and a moulding along the top.
			var panel := BoxMesh.new()
			panel.size = box_size + Vector3(0.08, 0.0, 0.08)
			panel.size.y = box_size.y * 0.45
			_trim.add(panel, _shared_material(Color(0.42, 0.25, 0.15)), center + Vector3(0, panel.size.y * 0.5, 0))
			var rail := BoxMesh.new()
			rail.size = box_size + Vector3(0.16, 0.0, 0.16)
			rail.size.y = 0.08
			_trim.add(rail, _shared_material(Color(0.95, 0.75, 0.3)), center + Vector3(0, box_size.y * 0.45, 0))
			var moulding := BoxMesh.new()
			moulding.size = box_size + Vector3(0.18, 0.0, 0.18)
			moulding.size.y = 0.14
			_trim.add(moulding, _shared_material(wall_color.lightened(0.2)), center + Vector3(0, box_size.y - 0.07, 0))


## One material per colour in the trim mesh, so its pieces merge into few surfaces.
func _shared_material(color: Color) -> StandardMaterial3D:
	return ModelKit.paint(color)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
