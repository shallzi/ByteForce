class_name MenuPanel
extends PanelContainer

signal back_requested

const BACKGROUND := Color(0.04, 0.06, 0.16, 0.88)
const EDGE := Color(1.0, 0.8, 0.45, 0.55)
const GOLD := Color(1.0, 0.86, 0.5)

var _column: VBoxContainer
var _title: Label
var _back: GlowButton
var _tween: Tween
var _home_x := 0.0
var _moving := false


func _init(title_key: String) -> void:
	add_theme_stylebox_override(&"panel", _card_style())
	mouse_filter = Control.MOUSE_FILTER_STOP
	_column = VBoxContainer.new()
	_column.add_theme_constant_override(&"separation", 9)
	add_child(_column)
	_title = Label.new()
	_title.text = title_key
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 42)
	_title.add_theme_color_override(&"font_color", GOLD)
	_title.add_theme_color_override(&"font_outline_color", Color(0.3, 0.05, 0.1))
	_title.add_theme_constant_override(&"outline_size", 12)
	_column.add_child(_title)
	_column.add_child(_rule())


func _ready() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(gap)
	_back = GlowButton.new()
	_back.text = "MENU_BACK"
	_back.custom_minimum_size = Vector2(260, 52)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(back_requested.emit)
	_column.add_child(_back)


func first_focus() -> Control:
	return _back


func present(from_side := 1.0) -> void:
	_begin_move()
	show()
	modulate.a = 0.0
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 0.97
	position.x = _home_x + 50.0 * from_side
	_tween.set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, 0.3).set_delay(0.08)
	_tween.tween_property(self, "position:x", _home_x, 0.45).set_delay(0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.45).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(func() -> void: _moving = false)
	var focus := first_focus()
	if focus:
		focus.grab_focus.call_deferred()


func dismiss(to_side := 1.0) -> void:
	_begin_move()
	_tween.set_parallel()
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_property(self, "position:x", _home_x + 40.0 * to_side, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		hide()
		position.x = _home_x
		_moving = false)


func _begin_move() -> void:
	if not _moving:
		_home_x = position.x
	_moving = true
	_restart_tween()


func _add_heading(key: String) -> Label:
	var heading := Label.new()
	heading.text = key
	heading.theme_type_variation = &"HeaderLabel"
	heading.add_theme_font_size_override(&"font_size", 22)
	heading.add_theme_color_override(&"font_color", Color(0.75, 0.84, 1.0))
	_column.add_child(heading)
	return heading


func _rule() -> Control:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(EDGE, 0.35)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()


static func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(24)
	style.set_border_width_all(2)
	style.border_color = EDGE
	style.border_blend = true
	style.shadow_color = Color(0.0, 0.0, 0.05, 0.5)
	style.shadow_size = 28
	style.shadow_offset = Vector2(0, 10)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 24
	style.content_margin_bottom = 26
	return style

