class_name StyleBadge
extends Control

const NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")
const AURA_SHADER: Shader = preload("res://src/visual/shaders/rank_aura.gdshader")
const FLASH_SHADER: Shader = preload("res://src/visual/shaders/edge_flash.gdshader")
const GAUGE_RADIUS := 50.0
const GAUGE_WIDTH := 9.0
const GREY := Color(0.55, 0.57, 0.62)

var _letter: Label
var _ghosts: Array[Label] = []
var _name: Label
var _aura: ColorRect
var _aura_material: ShaderMaterial
var _sparks: CPUParticles2D
var _flash: ColorRect
var _flash_material: ShaderMaterial
var _flash_tween: Tween
var _letter_tween: Tween

var _shown_progress := 0.0
var _pulse := 0.0
var _glitch := 0.0
var _crack := 0.0
var _cracks: Array[PackedVector2Array] = []
var _aura_level := 0.0
var _rank_color := Color.WHITE
var _time := 0.0
var _warm_frames := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	StyleMeter.rank_changed.connect(_on_rank_changed)
	StyleMeter.ranked_up.connect(_on_ranked_up)
	StyleMeter.ranked_down.connect(_on_ranked_down)
	StyleMeter.points_gained.connect(_on_points_gained)
	resized.connect(_layout)
	_layout()
	_refresh()
	modulate.a = 0.0
	add_to_group(ShaderWarmup.GROUP)


func warm_up(_spot: Vector3) -> void:
	_warm_frames = 4


func _process(delta: float) -> void:
	_time += delta
	if _warm_frames > 0:
		_warm_up()
		return
	var target_alpha := 1.0 if StyleMeter.value > 0.0 else 0.0
	modulate.a = lerpf(modulate.a, target_alpha, 1.0 - exp(-10.0 * delta))
	_shown_progress = lerpf(_shown_progress, StyleMeter.rank_progress(), 1.0 - exp(-12.0 * delta))
	_pulse = maxf(_pulse - delta * 3.0, 0.0)
	_crack = maxf(_crack - delta * 1.2, 0.0)
	_glitch = maxf(_glitch - delta, 0.0)

	var rank := StyleMeter.rank
	var target_aura := 0.0 if rank < 4 else 0.45 + 0.27 * (rank - 4)
	_aura_level = lerpf(_aura_level, target_aura, 1.0 - exp(-4.0 * delta))
	_aura_material.set_shader_parameter(&"intensity", _aura_level)
	_aura_material.set_shader_parameter(&"lightning", 1.0 if rank >= 6 else 0.0)
	var tremble := 0.0 if rank < 4 else 0.6 * (rank - 3)
	var base := _letter_home()
	if _letter_tween == null or not _letter_tween.is_running():
		_letter.position = base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremble
	for i in _ghosts.size():
		var ghost := _ghosts[i]
		ghost.visible = _glitch > 0.0
		if ghost.visible:
			ghost.text = _letter.text
			ghost.position = _letter.position + Vector2(randf_range(-9, 9) * (1 if i == 0 else -1), randf_range(-3, 3)) * _glitch * 2.0
	queue_redraw()


func _warm_up() -> void:
	_warm_frames -= 1
	var warming := _warm_frames > 0
	modulate.a = 0.01 if warming else 0.0
	_aura_material.set_shader_parameter(&"intensity", 0.01 if warming else 0.0)
	_flash_material.set_shader_parameter(&"strength", 0.0)
	if _flash.is_inside_tree():
		_flash.visible = warming
	if _warm_frames == 2:
		_sparks.restart()


func _draw() -> void:
	var center := _gauge_center()
	var radius := GAUGE_RADIUS * (1.0 + _pulse * 0.12)
	draw_circle(center, radius + GAUGE_WIDTH * 0.5 + 3.0, Color(0.04, 0.05, 0.13, 0.75))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.2, 0.22, 0.36, 0.9), GAUGE_WIDTH, true)
	if _shown_progress > 0.005:
		var color := _rank_color.lerp(Color.WHITE, _pulse * 0.6)
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * _shown_progress, 48, color, GAUGE_WIDTH + _pulse * 4.0, true)
	var bar := Rect2(Vector2(size.x - 220.0, center.y + GAUGE_RADIUS + 48.0), Vector2(200.0, 5.0))
	draw_rect(bar, Color(0.1, 0.12, 0.25, 0.8))
	draw_rect(Rect2(bar.position + Vector2(bar.size.x * (1.0 - StyleMeter.combo_ratio()), 0), Vector2(bar.size.x * StyleMeter.combo_ratio(), bar.size.y)), _rank_color)
	if _crack > 0.0:
		for line in _cracks:
			draw_polyline(line, Color(0.02, 0.02, 0.05, _crack), 3.5)
			draw_polyline(line, Color(1, 1, 1, _crack * 0.8), 1.2)


func _build() -> void:
	_aura_material = ShaderMaterial.new()
	_aura_material.shader = AURA_SHADER
	_aura_material.set_shader_parameter(&"noise_texture", NOISE)
	_aura = ColorRect.new()
	_aura.material = _aura_material
	_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aura.size = Vector2(210, 210)
	add_child(_aura)

	var settings := LabelSettings.new()
	settings.font_size = 84
	settings.outline_size = 14
	settings.outline_color = Color(0.08, 0.1, 0.2)
	for tint in [Color(1.0, 0.15, 0.25, 0.75), Color(0.2, 0.9, 1.0, 0.75)]:
		var ghost := _make_letter(settings)
		ghost.modulate = tint
		ghost.visible = false
		_ghosts.append(ghost)
	_letter = _make_letter(settings)

	var name_settings := LabelSettings.new()
	name_settings.font_size = 26
	name_settings.outline_size = 8
	name_settings.outline_color = Color(0.08, 0.1, 0.2)
	_name = Label.new()
	_name.theme_type_variation = &"BadgeLabel"
	_name.label_settings = name_settings
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)

	_sparks = CPUParticles2D.new()
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.amount = 28
	_sparks.lifetime = 0.6
	_sparks.direction = Vector2.UP
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 160.0
	_sparks.initial_velocity_max = 320.0
	_sparks.gravity = Vector2(0, 420)
	_sparks.damping_min = 60.0
	_sparks.damping_max = 120.0
	_sparks.scale_amount_min = 3.0
	_sparks.scale_amount_max = 6.0
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_sparks.color_ramp = fade
	add_child(_sparks)

	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	_flash = ColorRect.new()
	_flash.material = _flash_material
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.visible = false
	var host := get_parent()
	host.add_child.call_deferred(_flash)
	host.move_child.call_deferred(_flash, 0)


func _make_letter(settings: LabelSettings) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"BadgeLabel"
	label.label_settings = settings
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(170, 110)
	label.pivot_offset = label.size * 0.5
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(label)
	return label


func _gauge_center() -> Vector2:
	return Vector2(size.x - 80.0, 72.0)


func _letter_home() -> Vector2:
	return _gauge_center() - _letter.size * 0.5


func _layout() -> void:
	var center := _gauge_center()
	_aura.position = center - _aura.size * 0.5
	_letter.position = _letter_home()
	_name.position = Vector2(0, center.y + GAUGE_RADIUS + 12.0)
	_name.size = Vector2(size.x - 20.0, 34.0)
	_sparks.position = center


func _refresh() -> void:
	_rank_color = UiPalette.rank_color(StyleMeter.rank)
	_letter.text = StyleMeter.rank_letter()
	_letter.modulate = _rank_color
	_name.text = StyleMeter.rank_name_key()
	_aura_material.set_shader_parameter(&"color", _rank_color.lerp(Color(1.0, 0.45, 0.1), 0.5))


func _on_rank_changed(_new_rank: int, _old_rank: int) -> void:
	_refresh()


func _on_points_gained(points: float, _action: StringName) -> void:
	if points >= 1.0:
		_pulse = clampf(0.4 + points / 40.0, 0.4, 1.0)


func _on_ranked_up(new_rank: int) -> void:
	_refresh()
	_glitch = 0.0
	_crack = 0.0
	if _letter_tween:
		_letter_tween.kill()
	_letter.position = _letter_home()
	_letter.scale = Vector2.ONE * (2.2 + 0.15 * new_rank)
	_letter.rotation = deg_to_rad(-12.0)
	_letter_tween = create_tween().set_parallel()
	_letter_tween.tween_property(_letter, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_letter_tween.tween_property(_letter, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sparks.color = _rank_color
	_sparks.amount = 20 + new_rank * 6
	_sparks.restart()
	_flash_edges(_rank_color, 0.55 + 0.07 * new_rank, 0.45)


func _on_ranked_down(_new_rank: int, _old_rank: int, from_damage: bool) -> void:
	_refresh()
	if not from_damage:
		return
	_glitch = 0.4
	_crack = 1.0
	_make_cracks()
	if _letter_tween:
		_letter_tween.kill()
	var home := _letter_home()
	_letter.scale = Vector2.ONE
	_letter.rotation = 0.0
	_letter.position = home + Vector2(0, -6)
	_letter.modulate = GREY
	_letter_tween = create_tween()
	_letter_tween.tween_property(_letter, "position", home + Vector2(0, 34), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_letter_tween.tween_property(_letter, "position", home, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_letter_tween.parallel().tween_property(_letter, "modulate", _rank_color, 0.7).set_delay(0.15)
	_flash_edges(Color(0.35, 0.38, 0.45, 0.9), 0.5, 0.5)


func _flash_edges(color: Color, strength: float, duration: float) -> void:
	if not is_instance_valid(_flash) or not _flash.is_inside_tree():
		return
	_flash.visible = true
	_flash_material.set_shader_parameter(&"color", color)
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: _flash_material.set_shader_parameter(&"strength", v), strength, 0.0, duration)
	_flash_tween.tween_callback(func() -> void: _flash.visible = false)


func _make_cracks() -> void:
	_cracks.clear()
	var center := _gauge_center()
	for i in 4:
		var angle := randf() * TAU
		var point := center + Vector2.from_angle(angle) * randf_range(4, 14)
		var line := PackedVector2Array([point])
		for step in 4:
			angle += randf_range(-0.7, 0.7)
			point += Vector2.from_angle(angle) * randf_range(10, 18)
			line.append(point)
		_cracks.append(line)

