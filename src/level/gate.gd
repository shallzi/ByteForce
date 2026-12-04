@tool
class_name Gate
extends StaticBody3D
## A wall of ice across a doorway. Zones close it behind the Nutcracker
## (the arena locks while mice are around) and open it once the zone is clear.

@export var width := 8.0:
	set(value):
		width = value
		_build()
@export var height := 2.6
@export var thickness := 1.0
@export var starts_open := false

var is_open := false

var _shape_node: CollisionShape3D
var _mesh_node: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	_build()
	is_open = starts_open
	_shape_node.disabled = is_open
	_mesh_node.position.y = _mesh_height(is_open)


func open() -> void:
	if is_open:
		return
	is_open = true
	# Deferred: zones may call this from inside a physics callback.
	_shape_node.set_deferred(&"disabled", true)
	_slide_to(_mesh_height(true))
	Audio.play(&"gate")


func close() -> void:
	if not is_open:
		return
	is_open = false
	_shape_node.set_deferred(&"disabled", false)
	_slide_to(_mesh_height(false))
	Audio.play(&"gate")


## Closed: standing on the floor. Open: sunk below it, hidden by the ground.
func _mesh_height(open_state: bool) -> float:
	return -height * 0.5 - 0.05 if open_state else height * 0.5


func _slide_to(y: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_mesh_node, "position:y", y, 0.6).set_trans(Tween.TRANS_QUAD)


func _build() -> void:
	if not is_inside_tree():
		return
	if _shape_node == null:
		_shape_node = CollisionShape3D.new()
		add_child(_shape_node)
		_mesh_node = MeshInstance3D.new()
		add_child(_mesh_node)
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, thickness)
	_shape_node.shape = box
	_shape_node.position.y = height * 0.5

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.8, 1.0, 0.75)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	material.metallic = 0.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, height, thickness)
	mesh.material = material
	_mesh_node.mesh = mesh
	_mesh_node.position.y = _mesh_height(is_open)
