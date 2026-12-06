class_name CutsceneActor
extends Area3D

signal arrived

var puppet: RigModel
var speed := 0.0

var _target := Vector3.ZERO
var _walk_speed := 0.0
var _moving := false
var _yaw_target := 0.0


static func create(model: RigModel, hero := false) -> CutsceneActor:
	var actor := CutsceneActor.new()
	actor.collision_layer = 0
	actor.collision_mask = 0
	actor.monitoring = false
	actor.monitorable = false
	if hero:
		actor.add_to_group(&"hero")
	actor.puppet = model
	actor.add_child(model)
	return actor


func place(point: Vector3, direction := Vector3.FORWARD) -> void:
	global_position = point
	_target = point
	_moving = false
	speed = 0.0
	face(direction, true)


func face(direction: Vector3, instant := false) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	_yaw_target = atan2(-flat.x, -flat.z)
	if instant:
		rotation.y = _yaw_target


func face_point(point: Vector3, instant := false) -> void:
	face(point - global_position, instant)


func walk_to(point: Vector3, walk_speed := 3.0) -> void:
	_target = point
	_walk_speed = walk_speed
	_moving = true


func is_moving() -> bool:
	return _moving


func _process(delta: float) -> void:
	if _moving:
		var to_target := _target - global_position
		to_target.y = 0.0
		var distance := to_target.length()
		if distance < 0.05:
			_moving = false
			global_position = Vector3(_target.x, global_position.y, _target.z)
			arrived.emit()
		else:
			var wanted := minf(_walk_speed, distance * 3.0 + 0.6)
			speed = move_toward(speed, wanted, delta * _walk_speed * 4.0)
			global_position += to_target / distance * minf(speed * delta, distance)
			face(to_target)
	if not _moving:
		speed = move_toward(speed, 0.0, delta * 12.0)
	rotation.y = lerp_angle(rotation.y, _yaw_target, 1.0 - exp(-10.0 * delta))
	if puppet:
		puppet.set(&"move_speed", speed)

