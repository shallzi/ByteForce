class_name GlowButton
extends Button

const SHADER: Shader = preload("res://src/ui/menu/glow_button.gdshader")
const MARGIN := 26.0
const LIP := 6.0

@export var primary := false

var _body: ColorRect
var _material: ShaderMaterial
var _sparkles: CPUParticles2D
var _hover := 0.0
var _press := 0.0
var _was_hot := false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_text()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"margin", MARGIN)
	_material.set_shader_parameter(&"lip", LIP)
	_material.set_shader_parameter(&"radius", 20.0 if primary else 15.0)
	if primary:
		_material.set_shader_parameter(&"top_color", Color(0.9, 0.22, 0.24, 0.98))
		_material.set_shader_parameter(&"bottom_color", Color(0.58, 0.07, 0.14, 0.98))
		_material.set_shader_parameter(&"lip_color", Color(0.3, 0.02, 0.07, 1.0))
		_material.set_shader_parameter(&"edge_color", Color(1.0, 0.82, 0.45, 0.8))
	_body = ColorRect.new()
	_body.material = _material
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.show_behind_parent = true
	add_child(_body, false, Node.INTERNAL_MODE_FRONT)
	if primary:
		_sparkles = _make_sparkles()
		add_child(_sparkles, false, Node.INTERNAL_MODE_FRONT)
	resized.connect(_fit)
	_fit()
	mouse_entered.connect(func() -> void:
		if not disabled and focus_mode != Control.FOCUS_NONE:
			grab_focus()
		_on_hot())
	focus_entered.connect(_on_hot)
	pressed.connect(func() -> void: Audio.play(&"ui_confirm" if primary else &"ui_click", 0.03, -2.0))


func _process(delta: float) -> void:
	var hot := not disabled and (is_hovered() or has_focus())
	var down := not disabled and get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	_hover = move_toward(_hover, 1.0 if hot else 0.0, delta * 6.0)
	_press = move_toward(_press, 1.0 if down else 0.0, delta * 18.0)
	_material.set_shader_parameter(&"hover", _ease(_hover))
	_material.set_shader_parameter(&"press", _press)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * (1.0 + 0.04 * _ease(_hover) - 0.03 * _press)
	if _sparkles:
		_sparkles.modulate.a = 0.3 + 0.7 * _hover
	_was_hot = hot


func set_appear(value: float) -> void:
	_material.set_shader_parameter(&"appear", value)


func _on_hot() -> void:
	if not _was_hot and not disabled and is_visible_in_tree() and modulate.a > 0.5:
		Audio.play(&"ui_hover", 0.04, -9.0)
	_was_hot = true


func _fit() -> void:
	_body.position = Vector2.ONE * -MARGIN
	_body.size = size + Vector2.ONE * MARGIN * 2.0
	_material.set_shader_parameter(&"size", size)
	if _sparkles:
		_sparkles.position = size * 0.5
		_sparkles.emission_rect_extents = Vector2(size.x * 0.5, size.y * 0.45)


func _style_text() -> void:
	var rest := StyleBoxEmpty.new()
	rest.content_margin_left = 30
	rest.content_margin_right = 30
	rest.content_margin_top = 6
	rest.content_margin_bottom = 6 + LIP
	var down := rest.duplicate() as StyleBoxEmpty
	down.content_margin_top = 6 + LIP * 0.85
	down.content_margin_bottom = 6 + LIP * 0.15
	for state in [&"normal", &"hover", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, rest)
	add_theme_stylebox_override(&"pressed", down)
	add_theme_stylebox_override(&"hover_pressed", down)
	add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.85) if primary else Color(0.9, 0.93, 1.0))
	add_theme_color_override(&"font_hover_color", Color(1.0, 1.0, 1.0) if primary else Color(1.0, 0.9, 0.6))
	add_theme_color_override(&"font_focus_color", Color(1.0, 1.0, 1.0) if primary else Color(1.0, 0.9, 0.6))
	add_theme_color_override(&"font_pressed_color", Color.WHITE)
	add_theme_color_override(&"font_outline_color", Color(0.3, 0.02, 0.06) if primary else Color(0.03, 0.05, 0.14))
	add_theme_constant_override(&"outline_size", 8 if primary else 6)
	add_theme_font_size_override(&"font_size", 36 if primary else 25)


func _make_sparkles() -> CPUParticles2D:
	var sparkles := CPUParticles2D.new()
	var dot := GradientTexture2D.new()
	dot.width = 12
	dot.height = 12
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.8, 0.4, 0.0)])
	dot.gradient = gradient
	sparkles.texture = dot
	sparkles.amount = 28
	sparkles.lifetime = 1.4
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.direction = Vector2.UP
	sparkles.spread = 35.0
	sparkles.gravity = Vector2(0.0, -14.0)
	sparkles.initial_velocity_min = 6.0
	sparkles.initial_velocity_max = 24.0
	sparkles.scale_amount_min = 0.3
	sparkles.scale_amount_max = 0.9
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	sparkles.color_ramp = fade
	sparkles.show_behind_parent = false
	sparkles.z_index = 1
	return sparkles


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

