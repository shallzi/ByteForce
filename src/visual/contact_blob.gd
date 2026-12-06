class_name ContactBlob
extends MeshInstance3D

var target: Node3D
var radius := 0.55
var _body: CharacterBody3D
var _ground_y := 0.0


func _ready() -> void:
	var node := target.get_parent() if target else null
	while node and not node is CharacterBody3D:
		node = node.get_parent()
	_body = node as CharacterBody3D
	_ground_y = target.global_position.y if target else 0.0


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return
	visible = target.is_visible_in_tree()
	if not visible:
		return
	var at := target.global_position
	if _body == null or _body.is_on_floor():
		_ground_y = at.y
	var height := maxf(at.y - _ground_y, 0.0)
	var k := clampf(1.0 - height * 0.3, 0.35, 1.0)
	global_position = Vector3(at.x, _ground_y + 0.03, at.z)
	scale = Vector3.ONE * radius * k
	transparency = 1.0 - k

