class_name PadIcon
extends Control

const INK := Color(0.06, 0.07, 0.16)
const PLATE := Color(0.94, 0.96, 1.0)
const LINE := Color(0.55, 0.62, 0.8)
const LIT := Color(1.0, 0.74, 0.3)
const PS_COLORS := [Color(0.45, 0.62, 1.0), Color(1.0, 0.4, 0.45), Color(0.95, 0.5, 0.85), Color(0.3, 0.85, 0.7)]
const XBOX_COLORS := [Color(0.35, 0.8, 0.3), Color(0.95, 0.3, 0.3), Color(0.3, 0.55, 1.0), Color(1.0, 0.8, 0.2)]
const XBOX_LETTERS := ["A", "B", "X", "Y"]
const STICK_LEFT := 100
const STICK_RIGHT := 101

var button: int = JOY_BUTTON_A
var playstation := false
var direction := Vector2.ZERO


static func create(joy_button: int, is_playstation: bool) -> PadIcon:
	var icon := PadIcon.new()
	icon.button = joy_button
	icon.playstation = is_playstation
	icon._fit()
	return icon


static func stick(right: bool, is_playstation: bool, dir := Vector2.ZERO) -> PadIcon:
	var icon := create(STICK_RIGHT if right else STICK_LEFT, is_playstation)
	icon.direction = dir
	return icon


static func from_axis(axis: JoyAxis, value: float, is_playstation: bool) -> PadIcon:
	match axis:
		JOY_AXIS_TRIGGER_LEFT:
			return create(JOY_BUTTON_SDL_MAX + 1, is_playstation)
		JOY_AXIS_TRIGGER_RIGHT:
			return create(JOY_BUTTON_SDL_MAX + 2, is_playstation)
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
			return stick(false, is_playstation, _axis_dir(axis, value))
		_:
			return stick(true, is_playstation, _axis_dir(axis, value))


static func _axis_dir(axis: JoyAxis, value: float) -> Vector2:
	var dir := signf(value)
	return Vector2(dir, 0.0) if axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_RIGHT_X else Vector2(0.0, dir)


static func label_for(joy_button: int, is_playstation: bool) -> String:
	match joy_button:
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y:
			return ["✕", "○", "□", "△"][joy_button] if is_playstation else XBOX_LETTERS[joy_button]
		JOY_BUTTON_LEFT_SHOULDER:
			return "L1" if is_playstation else "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "R1" if is_playstation else "RB"
		JOY_BUTTON_LEFT_STICK:
			return "L3" if is_playstation else "LS"
		JOY_BUTTON_RIGHT_STICK:
			return "R3" if is_playstation else "RS"
		JOY_BUTTON_BACK:
			return "SHARE" if is_playstation else "VIEW"
		JOY_BUTTON_START:
			return "OPTIONS" if is_playstation else "MENU"
		JOY_BUTTON_GUIDE:
			return "PS" if is_playstation else "XBOX"
		JOY_BUTTON_DPAD_UP:
			return "↑"
		JOY_BUTTON_DPAD_DOWN:
			return "↓"
		JOY_BUTTON_DPAD_LEFT:
			return "←"
		JOY_BUTTON_DPAD_RIGHT:
			return "→"
		JOY_BUTTON_TOUCHPAD:
			return "TOUCH"
		JOY_BUTTON_SDL_MAX + 1:
			return "L2" if is_playstation else "LT"
		JOY_BUTTON_SDL_MAX + 2:
			return "R2" if is_playstation else "RT"
	return "#%d" % joy_button


func _init() -> void:
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _fit() -> void:
	var wide := button in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_BACK,
		JOY_BUTTON_START, JOY_BUTTON_TOUCHPAD, JOY_BUTTON_GUIDE, JOY_BUTTON_SDL_MAX + 1, JOY_BUTTON_SDL_MAX + 2]
	var text_wide := button in [JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_TOUCHPAD]
	custom_minimum_size = Vector2(62 if text_wide else (40 if wide else 30), 30)


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 1.0
	match button:
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y:
			_draw_face(center, radius)
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
			_draw_dpad(center, radius)
		STICK_LEFT, STICK_RIGHT, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK:
			_draw_stick(center, radius)
		_:
			_draw_pill()


func _draw_face(center: Vector2, radius: float) -> void:
	var colors: Array = PS_COLORS if playstation else XBOX_COLORS
	var color: Color = colors[button]
	draw_circle(center, radius, INK)
	draw_circle(center, radius - 2.0, Color(0.16, 0.18, 0.3))
	draw_arc(center, radius - 2.0, 0.0, TAU, 32, color.darkened(0.2), 1.5, true)
	if not playstation:
		_draw_text(XBOX_LETTERS[button], center, color, int(radius * 1.25))
		return
	var r := radius * 0.5
	match button:
		JOY_BUTTON_A:
			draw_line(center + Vector2(-r, -r), center + Vector2(r, r), color, 3.0, true)
			draw_line(center + Vector2(-r, r), center + Vector2(r, -r), color, 3.0, true)
		JOY_BUTTON_B:
			draw_arc(center, r, 0.0, TAU, 24, color, 2.6, true)
		JOY_BUTTON_X:
			draw_rect(Rect2(center - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), color, false, 2.6)
		JOY_BUTTON_Y:
			var points := PackedVector2Array([center + Vector2(0, -r * 1.05), center + Vector2(r, r * 0.75),
				center + Vector2(-r, r * 0.75), center + Vector2(0, -r * 1.05)])
			draw_polyline(points, color, 2.6, true)


func _draw_dpad(center: Vector2, radius: float) -> void:
	var arm := radius * 0.38
	var long := radius * 0.95
	var vertical := Rect2(center - Vector2(arm, long), Vector2(arm * 2.0, long * 2.0))
	var horizontal := Rect2(center - Vector2(long, arm), Vector2(long * 2.0, arm * 2.0))
	for rect in [vertical, horizontal]:
		draw_rect((rect as Rect2).grow(1.5), INK)
	for rect in [vertical, horizontal]:
		draw_rect(rect, PLATE)
	var lit_dir: Vector2 = {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
		JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}[button]
	var lit_center := center + lit_dir * (long - arm)
	draw_rect(Rect2(lit_center - Vector2(arm, arm) * 0.8, Vector2(arm, arm) * 1.6), LIT)


func _draw_stick(center: Vector2, radius: float) -> void:
	draw_circle(center, radius, INK)
	draw_circle(center, radius - 2.0, PLATE)
	draw_circle(center + direction * radius * 0.25, radius * 0.55, LINE)
	var right := button == STICK_RIGHT or button == JOY_BUTTON_RIGHT_STICK
	var pressed := button == JOY_BUTTON_LEFT_STICK or button == JOY_BUTTON_RIGHT_STICK
	var letter := ("R" if right else "L") + ("3" if pressed and playstation else "")
	_draw_text(letter, center + direction * radius * 0.25, INK, int(radius * 0.9))
	if direction != Vector2.ZERO:
		var tip := center + direction * (radius - 1.0)
		var side := Vector2(-direction.y, direction.x) * 4.0
		draw_colored_polygon(PackedVector2Array([tip, tip - direction * 6.0 + side, tip - direction * 6.0 - side]), LIT)


func _draw_pill() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PLATE
	box.border_color = INK
	box.set_border_width_all(2)
	var shoulder := button in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
	var trigger := button in [JOY_BUTTON_SDL_MAX + 1, JOY_BUTTON_SDL_MAX + 2]
	if shoulder:
		box.corner_radius_top_left = 12
		box.corner_radius_top_right = 12
		box.set_corner_radius(CORNER_BOTTOM_LEFT, 4)
		box.set_corner_radius(CORNER_BOTTOM_RIGHT, 4)
	elif trigger:
		box.corner_radius_top_left = 14
		box.corner_radius_top_right = 14
		box.corner_radius_bottom_left = 6
		box.corner_radius_bottom_right = 6
		box.bg_color = Color(0.82, 0.86, 0.96)
	else:
		box.set_corner_radius_all(15)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var text := label_for(button, playstation)
	_draw_text(text, size * 0.5, INK, 11 if text.length() > 3 else 15)


func _draw_text(text: String, center: Vector2, color: Color, font_size: int) -> void:
	var font := get_theme_default_font()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var baseline := center + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) - text_size.y * 0.5)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

