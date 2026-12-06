class_name Atmosphere
extends Node3D

const FALL_AMOUNT := 420
const DRIFT_AMOUNT := 70
const FRONT_AMOUNT := 12
const WIND := Vector3(1.0, 0.0, 0.25)

@export var outdoor_area := Rect2(-15.5, -15.5, 31.0, 31.0)

var _fall: CPUParticles3D
var _drift: CPUParticles3D
var _front: CPUParticles2D
var _layer: CanvasLayer
var _outdoors := true
var _focus := Vector3.ZERO


func _ready() -> void:
	var scale_down := 0.6 if OS.has_feature("web") else 1.0
	_fall = _make_fall(roundi(FALL_AMOUNT * scale_down))
	_drift = _make_drift(roundi(DRIFT_AMOUNT * scale_down))
	add_child(_fall)
	add_child(_drift)
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	_front = _make_front()
	_layer.add_child(_front)
	get_viewport().size_changed.connect(_fit_front)
	_fit_front()


func _process(_delta: float) -> void:
	var point := Audio.listener_point()
	if point == Vector3.INF:
		return
	_focus = Vector3(point.x, 0.0, point.z)
	_fall.global_position = _focus + Vector3(0.0, 4.2, 0.0)
	_drift.global_position = _focus + Vector3(0.0, 0.14, 0.0)
	var outdoors := outdoor_area.has_point(Vector2(_focus.x, _focus.z))
	if outdoors != _outdoors:
		_outdoors = outdoors
		_fall.emitting = outdoors
		_drift.emitting = outdoors
		var tween := create_tween()
		tween.tween_property(_front, ^"modulate:a", 1.0 if outdoors else 0.0, 1.2)


func _fit_front() -> void:
	var size := get_viewport().get_visible_rect().size
	_front.position = Vector2(size.x * 0.4, -80.0)
	_front.emission_rect_extents = Vector2(size.x * 0.75, 20.0)
	_front.lifetime = (size.y + 200.0) / 70.0
	_front.preprocess = _front.lifetime


static func _soft_dot(alpha: float, size := 64) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = size
	texture.height = size
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, alpha), Color(1, 1, 1, alpha * 0.6), Color(1, 1, 1, 0.0)])
	texture.gradient = gradient
	return texture


static func _unlit(texture: Texture2D, billboard: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = texture
	if billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return material


func _make_fall(amount: int) -> CPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.12
	quad.material = _unlit(_soft_dot(1.0), true)
	var snow := CPUParticles3D.new()
	snow.mesh = quad
	snow.amount = amount
	snow.lifetime = 8.0
	snow.preprocess = 8.0
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(17.0, 3.8, 17.0)
	snow.direction = Vector3(0.25, -1.0, 0.08)
	snow.spread = 18.0
	snow.gravity = Vector3(0.25, -0.3, 0.06)
	snow.initial_velocity_min = 0.5
	snow.initial_velocity_max = 1.0
	snow.scale_amount_min = 0.55
	snow.scale_amount_max = 1.5
	snow.color = Color(0.92, 0.96, 1.0, 0.95)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.9, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	snow.color_ramp = fade
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return snow


func _make_drift(amount: int) -> CPUParticles3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.2, 0.22)
	plane.material = _unlit(_soft_dot(1.0), false)
	var drift := CPUParticles3D.new()
	drift.mesh = plane
	drift.amount = amount
	drift.lifetime = 2.6
	drift.preprocess = 2.6
	drift.local_coords = false
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(16.0, 0.08, 16.0)
	drift.direction = WIND
	drift.spread = 5.0
	drift.gravity = Vector3.ZERO
	drift.initial_velocity_min = 2.0
	drift.initial_velocity_max = 3.6
	drift.scale_amount_min = 0.6
	drift.scale_amount_max = 1.7
	drift.color = Color(0.9, 0.95, 1.0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	drift.color_ramp = fade
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drift


func _make_front() -> CPUParticles2D:
	var flakes := CPUParticles2D.new()
	flakes.texture = _soft_dot(1.0, 96)
	flakes.amount = FRONT_AMOUNT
	flakes.lifetime = 16.0
	flakes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flakes.direction = Vector2(0.35, 1.0)
	flakes.spread = 12.0
	flakes.gravity = Vector2(6.0, 10.0)
	flakes.initial_velocity_min = 50.0
	flakes.initial_velocity_max = 85.0
	flakes.scale_amount_min = 0.45
	flakes.scale_amount_max = 1.3
	flakes.color = Color(0.95, 0.97, 1.0, 0.4)
	flakes.local_coords = false
	return flakes

