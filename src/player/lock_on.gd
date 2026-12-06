class_name LockOn
extends Node

signal target_changed(target: Node3D)

const ACQUIRE_RANGE := 12.0
const KEEP_RANGE := 16.0
const RETICLE_SHADER: Shader = preload("res://src/visual/shaders/lock_reticle.gdshader")
const WARM_FRAMES := 3

var target: Node3D

var _reticle: MeshInstance3D
var _warm_frames := 0
var _material: ShaderMaterial
var _pop := 0.0

@onready var _player: Player = get_parent() as Player


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.2
	_material = ShaderMaterial.new()
	_material.shader = RETICLE_SHADER
	_reticle = MeshInstance3D.new()
	_reticle.mesh = plane
	_reticle.material_override = _material
	_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reticle.top_level = true
	add_child(_reticle)
	_reticle.visible = false
	add_to_group(ShaderWarmup.GROUP)


func warm_up(spot: Vector3) -> void:
	_reticle.global_position = spot
	_reticle.visible = true
	_warm_frames = WARM_FRAMES


func _physics_process(delta: float) -> void:
	if not _player.is_alive():
		release()
	elif Settings.lock_on_hold:
		if Input.is_action_pressed(&"lock_on"):
			if not _is_valid(target):
				acquire()
		elif target:
			release()
	elif Input.is_action_just_pressed(&"lock_on"):
		if target:
			release()
		else:
			acquire()

	if target and not _is_valid(target):
		var old := target
		target = null
		if not acquire(old):
			release()
	_update_reticle(delta)


func acquire(exclude: Node3D = null) -> bool:
	var aim := _player.get_aim_direction(true)
	var best: Node3D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node3D
		if enemy == null or enemy == exclude or not _is_valid(enemy):
			continue
		var to_enemy := IsoMath.flat(enemy.global_position - _player.global_position)
		var distance := to_enemy.length()
		if distance > ACQUIRE_RANGE:
			continue
		var score := distance - 4.0 * aim.dot(to_enemy / maxf(distance, 0.01))
		if score < best_score:
			best = enemy
			best_score = score
	if best == null:
		return false
	var changed := best != target
	target = best
	if changed:
		_pop = 1.0
		Audio.play(&"lock_on", 0.0, -4.0)
		target_changed.emit(target)
		Events.player_action.emit(&"lock_on")
	return true


func release() -> void:
	if target == null:
		return
	target = null
	target_changed.emit(null)


func has_target() -> bool:
	return target != null


func _is_valid(node: Node3D) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree() or not node.is_in_group(&"enemies"):
		return false
	if node.has_method(&"is_emerging") and node.is_emerging():
		return false
	return IsoMath.flat(node.global_position - _player.global_position).length() <= KEEP_RANGE


func _update_reticle(delta: float) -> void:
	if _warm_frames > 0:
		_warm_frames -= 1
		return
	_reticle.visible = target != null
	if target == null:
		return
	_pop = maxf(_pop - delta * 4.0, 0.0)
	var radius := 1.0
	var shape := target.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if shape and shape.shape is CapsuleShape3D:
		radius = (shape.shape as CapsuleShape3D).radius * 2.4
	_reticle.global_position = Vector3(target.global_position.x, 0.08, target.global_position.z)
	_reticle.scale = Vector3.ONE * radius * (1.0 + _pop * 0.6)
	_material.set_shader_parameter(&"pop", _pop)

