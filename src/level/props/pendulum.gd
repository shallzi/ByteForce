@tool
class_name Pendulum
extends Node3D

const BRASS := Color(0.85, 0.65, 0.25)
const ROD := Color(0.35, 0.28, 0.2)
const STRIPE := Color(0.95, 0.3, 0.2, 0.35)
const HIT_RADIUS := 1.05
const PLAYER_DAMAGE := 16
const ENEMY_DAMAGE := 3
const HIT_COOLDOWN := 0.7

@export var pivot_height := 7.0
@export var amplitude_degrees := 55.0
@export var period := 2.6
@export var phase := 0.0

var _arm: Node3D
var _time := 0.0
var _cooldowns := {}
var _whoosh_ready := true


func _ready() -> void:
	_arm = Node3D.new()
	_arm.position.y = pivot_height
	add_child(_arm)
	var length := pivot_height - 0.8
	var sketch := ModelKit.Sketch.new()
	sketch.add(ModelKit.tube("pendulum_rod", PackedVector3Array([Vector3.ZERO, Vector3(0, -length, 0)]),
		PackedFloat32Array([0.07, 0.07]), 6), ModelKit.paint(ROD))
	sketch.add(ModelKit.lathe("pendulum_bob", PackedVector2Array([
		Vector2(0.0, -0.18), Vector2(0.8, -0.1), Vector2(0.85, 0.0), Vector2(0.8, 0.1), Vector2(0.0, 0.18)]), 20),
		ModelKit.paint(BRASS, true), Vector3(0, -length, 0), Vector3(90, 0, 0))
	sketch.add(ModelKit.ellipsoid("pendulum_boss", Vector3(0.25, 0.25, 0.25)), ModelKit.paint(BRASS, true))
	var instance := MeshInstance3D.new()
	instance.mesh = sketch.build("pendulum")
	_arm.add_child(instance)
	var reach := sin(deg_to_rad(amplitude_degrees)) * length + HIT_RADIUS
	var stripe := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(reach * 2.0, 1.4)
	stripe.mesh = plane
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = STRIPE
	stripe.material_override = material
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stripe.position.y = 0.04
	add_child(stripe)
	_update_swing(0.0)


func _physics_process(delta: float) -> void:
	_time += delta
	_update_swing(delta)
	if Engine.is_editor_hint():
		return
	for id in _cooldowns.keys():
		_cooldowns[id] -= delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
	var bob := bob_position()
	if bob.y - global_position.y > 1.8:
		_whoosh_ready = true
		return
	if _whoosh_ready:
		_whoosh_ready = false
		Audio.play_at(&"pendulum", bob, 0.1, -7.0, 7.0, 20.0)
	var swing_direction := global_basis.x * signf(cos(_angle_phase()))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and _touches(player):
		_cooldowns[player.get_instance_id()] = HIT_COOLDOWN
		player.take_hit(HitInfo.new(PLAYER_DAMAGE, swing_direction * 12.0, 0.4, true, self))
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as MouseEnemy
		if enemy and enemy.can_be_hit() and _touches(enemy):
			_cooldowns[enemy.get_instance_id()] = HIT_COOLDOWN
			enemy.take_hit(HitInfo.new(ENEMY_DAMAGE, swing_direction * 16.0, 0.5, true, self))
			StyleMeter.register(&"train_hit")
			Fx.callout(enemy.global_position + Vector3.UP * 2.0, "CALLOUT_BONG", Color(1.0, 0.85, 0.4), 0.8)
			Audio.play(&"hit_chime", 0.1, -2.0)


func bob_position() -> Vector3:
	return _arm.global_transform * Vector3(0, -(pivot_height - 0.8), 0)


func _touches(body: Node3D) -> bool:
	if _cooldowns.has(body.get_instance_id()):
		return false
	var bob := bob_position()
	return IsoMath.flat(body.global_position - bob).length() < HIT_RADIUS and bob.y - body.global_position.y < 1.8


func _angle_phase() -> float:
	return _time / period * TAU + phase


func _update_swing(_delta: float) -> void:
	_arm.rotation.z = deg_to_rad(amplitude_degrees) * sin(_angle_phase())

