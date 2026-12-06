class_name DangerZone
extends MeshInstance3D

const SHADER: Shader = preload("res://src/visual/shaders/danger_zone.gdshader")
const FADE_TIME := 0.15

var radius := 2.0
var duration := 0.8
var color := Color(1.0, 0.25, 0.2)

var _material := ShaderMaterial.new()
var _age := 0.0


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	mesh = plane
	_material.shader = SHADER
	_material.set_shader_parameter(&"color", color)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_age += delta
	_material.set_shader_parameter(&"fill", clampf(_age / maxf(duration, 0.01), 0.0, 1.0))
	if _age > duration:
		_material.set_shader_parameter(&"fade", clampf(1.0 - (_age - duration) / FADE_TIME, 0.0, 1.0))
		if _age > duration + FADE_TIME:
			queue_free()

