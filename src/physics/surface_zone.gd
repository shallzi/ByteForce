@tool
class_name SurfaceZone
extends Area3D
## A rectangular patch of special ground: ice, a deep snowdrift...
## Drop it into a level, set size and profile: the trigger shape and the
## visual (the profile's shader: glossy ice slab, rounded drift) are
## generated, so laying out a level stays a one-node job.

@export var profile: SurfaceProfile:
	set(value):
		profile = value
		_rebuild()

@export var size := Vector2(6.0, 6.0):
	set(value):
		size = value
		_rebuild()

## When zones overlap, the higher priority decides (e.g. a drift on top of ice).
@export var surface_priority := 1

var _shape_node: CollisionShape3D
var _mesh_node: MeshInstance3D


func _ready() -> void:
	collision_layer = Layers.SURFACES
	collision_mask = 0
	monitoring = false
	_rebuild()


func _rebuild() -> void:
	# Setters also run while the scene is loading, before we are in the tree.
	if not is_inside_tree():
		return
	if _shape_node == null:
		_shape_node = CollisionShape3D.new()
		add_child(_shape_node)
	if _mesh_node == null:
		_mesh_node = MeshInstance3D.new()
		add_child(_mesh_node)

	# A tall trigger box, so feet sensors are always inside it.
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 2.0, size.y)
	_shape_node.shape = box
	_shape_node.position = Vector3(0.0, 1.0, 0.0)

	var mounded := profile != null and profile.mound_height > 0.0
	var height := 0.0 if mounded else (profile.visual_height if profile else 0.04)
	var mesh: PrimitiveMesh
	if mounded:
		# Enough vertices for the shader to shape a smooth drift.
		var plane := PlaneMesh.new()
		plane.size = size
		plane.subdivide_width = ceili(size.x * 3.0)
		plane.subdivide_depth = ceili(size.y * 3.0)
		mesh = plane
	else:
		var slab := BoxMesh.new()
		slab.size = Vector3(size.x, height, size.y)
		mesh = slab
	mesh.material = _make_material()
	_mesh_node.mesh = mesh
	# Lifted a bit (more for higher priority) so overlapping patches don't z-fight.
	_mesh_node.position = Vector3(0.0, height * 0.5 + 0.005 * surface_priority, 0.0)


func _make_material() -> Material:
	if profile and profile.material:
		var shader_material := profile.material.duplicate() as ShaderMaterial
		shader_material.set_shader_parameter(&"zone_size", size)
		if profile.mound_height > 0.0:
			shader_material.set_shader_parameter(&"mound_height", profile.mound_height)
		return shader_material
	var material := StandardMaterial3D.new()
	material.albedo_color = profile.color if profile else Color.MAGENTA
	material.roughness = 0.15 if profile and profile.grip < 0.5 else 0.9
	return material
