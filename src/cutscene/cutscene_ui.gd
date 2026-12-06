class_name CutsceneUI
extends CanvasLayer

signal skip_requested

const HOLD_TO_SKIP := 0.7
const IDLE_ALPHA := 0.4
const LETTERBOX_ASPECT := 2.2
const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.6;
uniform float grain = 0.05;
void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = smoothstep(0.32, 0.92, length(uv * vec2(0.92, 1.25)));
	float noise = fract(sin(dot(FRAGCOORD.xy + vec2(TIME * 61.0, TIME * 37.0), vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(0.01, 0.015, 0.05, clamp(edge * strength + (noise - 0.5) * grain, 0.0, 1.0));
}

"""

var _bars_k := 0.0
var _bars_tween: Tween
var _top: ColorRect
var _bottom: ColorRect
var _vignette: ColorRect
var _fade: ColorRect
var _dissolve: TextureRect
var _subtitle: PanelContainer
var _speaker: Label
var _line: Label
var _subtitle_tween: Tween
var _title: VBoxContainer
var _skip: Button
var _skip_fill := 0.0
var _hold := 0.0
var _shown_for := 0.0
var _skip_enabled := true


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vignette = ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = VIGNETTE_SHADER
	_vignette.material = material
	_add_full(_vignette)

	_dissolve = TextureRect.new()
	_dissolve.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dissolve.stretch_mode = TextureRect.STRETCH_SCALE
	_dissolve.visible = false
	_add_full(_dissolve)

	_top = _bar()
	_bottom = _bar()
	_build_title()
	_build_subtitle()
	_build_skip()

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_add_full(_fade)
	_fade.modulate.a = 0.0

	get_viewport().size_changed.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	if _skip_enabled and Input.is_action_pressed(&"skip_cutscene"):
		_hold += delta
		_shown_for = 0.0
		if _hold >= HOLD_TO_SKIP:
			_hold = 0.0
			_skip_enabled = false
			skip_requested.emit()
	else:
		_hold = maxf(_hold - delta * 3.0, 0.0)
	_shown_for += delta
	var target_alpha := 1.0 if _shown_for < 2.5 else IDLE_ALPHA
	if not _skip_enabled:
		target_alpha = 0.0
	_skip.modulate.a = lerpf(_skip.modulate.a, target_alpha, 1.0 - exp(-8.0 * delta))
	var fill := _hold / HOLD_TO_SKIP
	if not is_equal_approx(fill, _skip_fill):
		_skip_fill = fill
		_skip.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or (event is InputEventKey and event.pressed) or event is InputEventJoypadButton:
		_shown_for = 0.0


func set_black() -> void:
	_fade.modulate.a = 1.0


func fade_to_black(duration: float) -> Signal:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE)
	return tween.finished


func fade_from_black(duration: float) -> Signal:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween.finished


func dissolve(duration: float) -> void:
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	_dissolve.texture = ImageTexture.create_from_image(image)
	_dissolve.visible = true
	_dissolve.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_dissolve, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_dissolve.hide)


func letterbox(show: bool, duration := 1.0) -> void:
	if _bars_tween:
		_bars_tween.kill()
	if duration <= 0.0:
		_set_bars(1.0 if show else 0.0)
		return
	_bars_tween = create_tween()
	_bars_tween.tween_method(_set_bars, _bars_k, 1.0 if show else 0.0, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_vignette(strength: float, duration := 0.0) -> void:
	var material := _vignette.material as ShaderMaterial
	if duration <= 0.0:
		material.set_shader_parameter(&"strength", strength)
		return
	var current: Variant = material.get_shader_parameter(&"strength")
	create_tween().tween_method(func(v: float) -> void: material.set_shader_parameter(&"strength", v),
		float(current) if current != null else 0.0, strength, duration)


func _set_bars(k: float) -> void:
	_bars_k = k
	_layout()


func show_subtitle(name_key: String, color: Color, text: String, narration: bool) -> void:
	if not Settings.show_subtitles():
		hide_subtitle()
		return
	_speaker.text = name_key
	_speaker.visible = not name_key.is_empty()
	_speaker.add_theme_color_override(&"font_color", color)
	_line.text = text
	_line.add_theme_color_override(&"font_color", Color(0.92, 0.9, 1.0) if narration else Color.WHITE)
	Typography.use(_line, &"story" if narration else &"strong")
	_line.add_theme_font_size_override(&"font_size", 30 if narration else 28)
	_layout()
	_layout.call_deferred()
	if _subtitle_tween:
		_subtitle_tween.kill()
		_subtitle_tween = null
	if not _subtitle.visible or _subtitle.modulate.a < 0.5:
		_subtitle.visible = true
		_subtitle.modulate.a = 0.0
		_subtitle_tween = create_tween()
		_subtitle_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.2)
	else:
		_subtitle.modulate.a = 1.0


func hide_subtitle(duration := 0.2) -> void:
	if _subtitle_tween:
		_subtitle_tween.kill()
	_subtitle_tween = create_tween()
	_subtitle_tween.tween_property(_subtitle, "modulate:a", 0.0, duration)
	_subtitle_tween.tween_callback(_subtitle.hide)


func subtitle_text() -> String:
	return _line.text if _subtitle.visible else ""


func title_card(hold := 2.6) -> Signal:
	_title.visible = true
	_title.modulate.a = 0.0
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * 0.94
	var tween := create_tween()
	tween.tween_property(_title, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_title, "scale", Vector2.ONE, hold + 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(_title, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_title.hide)
	return tween.finished


func disable_skip() -> void:
	_skip_enabled = false
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_skip_pressed() -> void:
	if _skip_enabled:
		_skip_enabled = false
		skip_requested.emit()


func _draw_skip_fill() -> void:
	if _skip_fill <= 0.0:
		return
	var width := _skip.size.x - 24.0
	_skip.draw_rect(Rect2(12.0, _skip.size.y - 7.0, width, 3.0), Color(1, 1, 1, 0.15))
	_skip.draw_rect(Rect2(12.0, _skip.size.y - 7.0, width * _skip_fill, 3.0), Color(1.0, 0.85, 0.45))


func _add_full(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(control)


func _bar() -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(0.0, 0.0, 0.01)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	return bar


func _build_subtitle() -> void:
	_subtitle = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.09, 0.58)
	style.set_corner_radius_all(16)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 10
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 18
	_subtitle.add_theme_stylebox_override(&"panel", style)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.add_child(column)
	_speaker = Label.new()
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker.uppercase = true
	_speaker.add_theme_font_size_override(&"font_size", 19)
	_speaker.add_theme_constant_override(&"outline_size", 5)
	Typography.use(_speaker, &"button")
	column.add_child(_speaker)
	_line = Label.new()
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_constant_override(&"outline_size", 7)
	_line.add_theme_constant_override(&"line_spacing", 2)
	column.add_child(_line)
	add_child(_subtitle)


func _build_title() -> void:
	_title = VBoxContainer.new()
	_title.alignment = BoxContainer.ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.visible = false
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	var name := Label.new()
	name.text = "GAME_TITLE"
	name.theme_type_variation = &"TitleLabel"
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var settings := LabelSettings.new()
	settings.font_size = 76
	settings.font_color = Color(1.0, 0.88, 0.52)
	settings.outline_size = 16
	settings.outline_color = Color(0.3, 0.04, 0.08)
	settings.shadow_size = 24
	settings.shadow_color = Color(1.0, 0.7, 0.3, 0.35)
	settings.shadow_offset = Vector2.ZERO
	name.label_settings = settings
	_title.add_child(name)
	var tagline := Label.new()
	tagline.text = "INTRO_TITLE_TAGLINE"
	tagline.theme_type_variation = &"StoryLabel"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override(&"font_size", 26)
	tagline.add_theme_color_override(&"font_color", Color(0.85, 0.9, 1.0))
	_title.add_child(tagline)
	add_child(_title)


func _build_skip() -> void:
	_skip = Button.new()
	_skip.text = "CUTSCENE_SKIP"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.flat = true
	_skip.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.add_theme_font_size_override(&"font_size", 20)
	_skip.add_theme_color_override(&"font_color", Color(0.9, 0.92, 1.0))
	_skip.add_theme_color_override(&"font_hover_color", Color(1.0, 0.88, 0.5))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.09, 0.45)
	style.border_color = Color(1.0, 0.85, 0.45, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(20)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 6
	style.content_margin_bottom = 10
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.1, 0.2, 0.7)
	hover.border_color = Color(1.0, 0.85, 0.45, 1.0)
	for state in [&"normal", &"focus", &"pressed", &"hover_pressed"]:
		_skip.add_theme_stylebox_override(state, style)
	_skip.add_theme_stylebox_override(&"hover", hover)
	_skip.pressed.connect(_on_skip_pressed)
	_skip.draw.connect(_draw_skip_fill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.name = "SkipRow"
	var hint := Label.new()
	hint.text = "CUTSCENE_HOLD"
	hint.add_theme_font_size_override(&"font_size", 16)
	hint.modulate = Color(1, 1, 1, 0.7)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)
	row.add_child(InputIcons.key_cap(OS.get_keycode_string(KEY_ESCAPE)))
	row.add_child(_skip)
	add_child(row)
	_skip.set_meta(&"row", row)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var bar := maxf((view.y - view.x / LETTERBOX_ASPECT) * 0.5, view.y * 0.085) * _bars_k
	_top.position = Vector2.ZERO
	_top.size = Vector2(view.x, bar)
	_bottom.position = Vector2(0.0, view.y - bar)
	_bottom.size = Vector2(view.x, bar)
	var max_width := minf(view.x * 0.8, 1180.0)
	var font := _line.get_theme_font(&"font")
	var font_size := _line.get_theme_font_size(&"font_size")
	var text_width := font.get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_line.custom_minimum_size.x = clampf(text_width + 8.0, 160.0, max_width - 60.0)
	_subtitle.reset_size()
	var panel := _subtitle.size
	_subtitle.position = Vector2((view.x - panel.x) * 0.5, view.y - maxf(bar, view.y * 0.06) - panel.y - view.y * 0.035)
	var row: HBoxContainer = _skip.get_meta(&"row")
	var row_size := row.get_combined_minimum_size()
	row.size = row_size
	row.position = Vector2(view.x - row_size.x - 28.0, view.y - row_size.y - maxf(bar * 0.5 - row_size.y * 0.5, 18.0))
	if bar > row_size.y + 12.0:
		row.position.y = view.y - bar * 0.5 - row_size.y * 0.5

