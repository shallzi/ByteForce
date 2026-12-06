class_name PresentationUI
extends CanvasLayer

const RIBBON_COLOR := Color(0.05, 0.06, 0.15, 0.84)
const GOLD := Color(1.0, 0.84, 0.42)
const ICE := Color(0.62, 0.86, 1.0)
const INK := Color(0.05, 0.05, 0.12)
const TIMELINE_HEIGHT := 8.0

var _root: Control
var _ribbon: PanelContainer
var _step: Label
var _title: Label
var _text: Label
var _clock: Label
var _timeline: Control
var _curtain: ColorRect
var _parts: Array[float] = []
var _total := 1.0
var _elapsed := 0.0
var _current := -1
var _ribbon_tween: Tween


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_ribbon()
	_build_footer()
	_curtain = ColorRect.new()
	_curtain.color = Color(0.03, 0.03, 0.08, 0.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_curtain)


func set_parts(lengths: Array[float]) -> void:
	_parts = lengths
	_total = 0.0
	for length in lengths:
		_total += length
	_timeline.queue_redraw()


func show_caption(index: int, title_key: String) -> void:
	_current = index
	_step.text = "%d / %d" % [index + 1, _parts.size()]
	_title.text = title_key
	_text.text = title_key + "_TEXT"
	if _ribbon_tween:
		_ribbon_tween.kill()
	_ribbon.modulate.a = 0.0
	_ribbon.pivot_offset = _ribbon.size * 0.5
	_ribbon.scale = Vector2.ONE * 0.94
	_ribbon_tween = create_tween().set_parallel()
	_ribbon_tween.tween_property(_ribbon, "modulate:a", 1.0, 0.25)
	_ribbon_tween.tween_property(_ribbon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_timeline.queue_redraw()


func set_clock(elapsed: float) -> void:
	_elapsed = elapsed
	_clock.text = "%s / %s" % [_time_text(elapsed), _time_text(_total)]
	_timeline.queue_redraw()


func curtain(dark: bool, duration := 0.35) -> Signal:
	var tween := create_tween()
	tween.tween_property(_curtain, "color:a", 1.0 if dark else 0.0, duration)
	return tween.finished


func _build_ribbon() -> void:
	_ribbon = PanelContainer.new()
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = RIBBON_COLOR
	style.border_color = Color(GOLD, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 12.0
	_ribbon.add_theme_stylebox_override(&"panel", style)
	_ribbon.anchor_left = 0.5
	_ribbon.anchor_right = 0.5
	_ribbon.anchor_top = 1.0
	_ribbon.anchor_bottom = 1.0
	_ribbon.offset_left = -480.0
	_ribbon.offset_right = 480.0
	_ribbon.offset_bottom = -48.0
	_ribbon.offset_top = -170.0
	_ribbon.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_ribbon)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.add_child(column)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override(&"separation", 16)
	column.add_child(head)
	_step = _label(&"badge", 22, ICE, 6)
	_step.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_step.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_step)
	_title = _label(&"banner", 46, GOLD, 10)
	head.add_child(_title)
	_text = _label(&"strong", 22, Color.WHITE, 6)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)


func _build_footer() -> void:
	_timeline = Control.new()
	_timeline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timeline.anchor_left = 0.0
	_timeline.anchor_right = 1.0
	_timeline.anchor_top = 1.0
	_timeline.anchor_bottom = 1.0
	_timeline.offset_left = 24.0
	_timeline.offset_right = -24.0
	_timeline.offset_top = -16.0 - TIMELINE_HEIGHT
	_timeline.offset_bottom = -16.0
	_timeline.draw.connect(_draw_timeline)
	_root.add_child(_timeline)

	var keys := _label(&"body", 17, Color(0.85, 0.9, 1.0), 5)
	keys.text = "DEMO_KEYS"
	keys.anchor_top = 1.0
	keys.anchor_bottom = 1.0
	keys.offset_left = 26.0
	keys.offset_top = -48.0
	keys.offset_bottom = -26.0
	_root.add_child(keys)

	_clock = _label(&"badge", 20, ICE, 6)
	_clock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.anchor_left = 1.0
	_clock.anchor_right = 1.0
	_clock.anchor_top = 1.0
	_clock.anchor_bottom = 1.0
	_clock.offset_left = -220.0
	_clock.offset_right = -26.0
	_clock.offset_top = -50.0
	_clock.offset_bottom = -26.0
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_clock)


func _draw_timeline() -> void:
	if _parts.is_empty():
		return
	var width := _timeline.size.x
	var x := 0.0
	var start := 0.0
	for i in _parts.size():
		var length := _parts[i] / _total * width
		var block := Rect2(x + 1.5, 0.0, maxf(length - 3.0, 1.0), TIMELINE_HEIGHT)
		_timeline.draw_rect(block, Color(INK, 0.7))
		var done := clampf((_elapsed - start) / _parts[i], 0.0, 1.0)
		if done > 0.0:
			var fill := Rect2(block.position, Vector2(block.size.x * done, block.size.y))
			_timeline.draw_rect(fill, GOLD if i == _current else Color(GOLD, 0.65))
		if i == _current:
			_timeline.draw_rect(block, Color.WHITE, false, 1.5)
		x += length
		start += _parts[i]


func _label(role: StringName, size: int, color: Color, outline: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", Typography.font(role))
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", INK)
	label.add_theme_constant_override(&"outline_size", outline)
	return label


static func _time_text(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]

