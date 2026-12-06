class_name MouseIcon
extends Control

const BODY_COLOR := Color(0.94, 0.96, 1.0)
const LINE_COLOR := Color(0.55, 0.62, 0.8)
const LIT_COLOR := Color(1.0, 0.74, 0.3)
const LINE_WIDTH := 2.0

@export var button: MouseButton = MOUSE_BUTTON_LEFT:
	set(value):
		button = value
		queue_redraw()


static func create(mouse_button: MouseButton) -> MouseIcon:
	var icon := MouseIcon.new()
	icon.button = mouse_button
	return icon


func _init() -> void:
	custom_minimum_size = Vector2(24, 32)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := int(size.x * 0.5)
	var half := size.x * 0.5
	var split_y := size.y * 0.42

	var body := StyleBoxFlat.new()
	body.bg_color = BODY_COLOR
	body.border_color = LINE_COLOR
	body.set_border_width_all(int(LINE_WIDTH))
	body.set_corner_radius_all(radius)
	draw_style_box(body, Rect2(Vector2.ZERO, size))

	draw_line(Vector2(half, LINE_WIDTH), Vector2(half, split_y), LINE_COLOR, LINE_WIDTH)
	draw_line(Vector2(LINE_WIDTH, split_y), Vector2(size.x - LINE_WIDTH, split_y), LINE_COLOR, LINE_WIDTH)
	if button == MOUSE_BUTTON_MIDDLE:
		var wheel := StyleBoxFlat.new()
		wheel.bg_color = LIT_COLOR
		wheel.border_color = LINE_COLOR
		wheel.set_border_width_all(1)
		wheel.set_corner_radius_all(3)
		draw_style_box(wheel, Rect2(Vector2(half - 3.5, split_y * 0.2), Vector2(7.0, split_y * 0.7)))
		return
	var is_left := button == MOUSE_BUTTON_LEFT
	var lit := StyleBoxFlat.new()
	lit.bg_color = LIT_COLOR
	if is_left:
		lit.corner_radius_top_left = radius
	else:
		lit.corner_radius_top_right = radius
	var lit_rect := Rect2(Vector2(0.0 if is_left else half, 0.0), Vector2(half, split_y))
	draw_style_box(lit, lit_rect.grow(-LINE_WIDTH))
	draw_line(Vector2(half, LINE_WIDTH), Vector2(half, split_y), LINE_COLOR, LINE_WIDTH)
	draw_line(Vector2(LINE_WIDTH, split_y), Vector2(size.x - LINE_WIDTH, split_y), LINE_COLOR, LINE_WIDTH)

