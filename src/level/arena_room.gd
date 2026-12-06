@tool
class_name ArenaRoom
extends Node3D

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
@export var floor_color := Color(0, 0, 0, 0):
	set(value):
		floor_color = value
		_rebuild()
@export var wall_color := Color(0.7, 0.76, 0.88):
	set(value):
		wall_color = value
		_rebuild()
@export var wall_style := WallStyle.PLAIN:
	set(value):
		wall_style = value
		_rebuild()
@export var floor_style := FloorStyle.PLAIN:
	set(value):
		floor_style = value
		_rebuild()

@export var floor_color_b := Color(0, 0, 0, 0):
	set(value):
		floor_color_b = value
		_rebuild()

enum WallStyle { PLAIN, CASTLE, INTERIOR }
enum FloorStyle { PLAIN, PLANKS, CHECKER, HERRINGBONE, TILES, MARBLE }

const FLOOR_SHADER: Shader = preload("res://src/visual/shaders/floor_pattern.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")
const FLOOR_PATTERNS := {
	FloorStyle.PLANKS: [0, 1.0, 0.0], FloorStyle.HERRINGBONE: [1, 1.45, 0.25], FloorStyle.TILES: [2, 1.1, 0.0],
	FloorStyle.CHECKER: [3, 2.0, 0.2], FloorStyle.MARBLE: [4, 1.6, 0.55],
}

const COLLISION_HEIGHT := 14.0

var _generated: Node3D
var _trim: ModelKit.Sketch


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group(&"arena_rooms")


func inner_bounds() -> AABB:
	var half := Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	return AABB(global_position - half - Vector3(0.0, 1.0, 0.0), Vector3(size.x, 4.0, size.y))


func _rebuild() -> void:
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
	_add_wall(Vector3(half.x + t * 0.5, 0.0, 0.0), Vector3(t, wall_height, size.y + 2.0 * t), wall_material)
	_add_wall(Vector3(-half.x - t * 0.5, 0.0, 0.0), Vector3(t, wall_height, size.y + 2.0 * t), wall_material)
	_add_end_wall(-half.y - t * 0.5, door_north, wall_material)
	_add_end_wall(half.y + t * 0.5, door_south, wall_material)

	var trim_mesh := _trim.build("")
	if trim_mesh.get_surface_count() > 0:
		var trim_node := MeshInstance3D.new()
		trim_node.mesh = trim_mesh
		trim_node.set_meta(&"see_through", true)
		_generated.add_child(trim_node)

	if floor_color.a > 0.0:
		var floor_node := MeshInstance3D.new()
		floor_node.mesh = _floor_mesh()
		floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floor_node.position.y = 0.01
		_generated.add_child(floor_node)


func _floor_mesh() -> Mesh:
	if floor_style == FloorStyle.PLAIN:
		var plain := BoxMesh.new()
		plain.size = Vector3(size.x, 0.02, size.y)
		plain.material = _make_material(floor_color, 0.7)
		return plain
	var setup: Array = FLOOR_PATTERNS[floor_style]
	var second := floor_color_b if floor_color_b.a > 0.0 else floor_color.darkened(0.18)
	var material := ShaderMaterial.new()
	material.shader = FLOOR_SHADER
	material.set_shader_parameter(&"pattern", setup[0])
	material.set_shader_parameter(&"tile_size", setup[1])
	material.set_shader_parameter(&"sheen_strength", setup[2])
	material.set_shader_parameter(&"color_a", floor_color)
	material.set_shader_parameter(&"color_b", second)
	material.set_shader_parameter(&"grout_color", floor_color.darkened(0.5))
	material.set_shader_parameter(&"accent_color", Color(0.96, 0.74, 0.26))
	material.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = material
	return plane


func _add_end_wall(z: float, has_door: bool, material: Material) -> void:
	if not has_door:
		_add_wall(Vector3(0.0, 0.0, z), Vector3(size.x, wall_height, wall_thickness), material)
		return
	var piece_length := (size.x - door_width) * 0.5
	if piece_length <= 0.01:
		return
	var offset := door_width * 0.5 + piece_length * 0.5
	for side: float in [-1.0, 1.0]:
		_add_wall(Vector3(offset * side, 0.0, z), Vector3(piece_length, wall_height, wall_thickness), material)


func _add_wall(center: Vector3, box_size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = center + Vector3(0.0, box_size.y * 0.5, 0.0)

	var shape := BoxShape3D.new()
	shape.size = Vector3(box_size.x, COLLISION_HEIGHT, box_size.z)
	var shape_node := CollisionShape3D.new()
	shape_node.shape = shape
	shape_node.position.y = (COLLISION_HEIGHT - box_size.y) * 0.5
	body.add_child(shape_node)

	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = material
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.set_meta(&"see_through", true)
	body.add_child(mesh_node)

	_generated.add_child(body)
	_decorate_wall(center, box_size)
	ContactShade.add_wall_band(_trim, center, box_size)


func _decorate_wall(center: Vector3, box_size: Vector3) -> void:
	var along_x := box_size.x >= box_size.z
	var wall_length := box_size.x if along_x else box_size.z
	match wall_style:
		WallStyle.CASTLE:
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


func _shared_material(color: Color) -> StandardMaterial3D:
	return ModelKit.paint(color)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

