class_name PostGrade
extends CanvasLayer

const SHADER: Shader = preload("res://src/visual/shaders/post_grade.gdshader")

var _rect: ColorRect


func _ready() -> void:
	layer = 0
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	_rect.material = material
	add_child(_rect)
	Settings.changed.connect(_apply)
	_apply()


func _apply() -> void:
	visible = Settings.post_grade

