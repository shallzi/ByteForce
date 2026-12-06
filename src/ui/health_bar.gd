class_name HealthBar
extends Control

const SEGMENT_HP := 20.0
const SLANT := 10.0
const GAP := 4.0
const EMBLEM := 34.0
const TRAIL_DELAY := 0.45
const TRAIL_SPEED := 70.0
const FRAME := Color(0.05, 0.07, 0.16, 0.92)
const BORDER := Color(0.96, 0.76, 0.32)
const FILL := Color(1.0, 0.5, 0.14)
const FILL_SHADE := Color(0.93, 0.42, 0.1)
const LOW := Color(1.0, 0.72, 0.3)
const TRAIL := Color(1.0, 0.92, 0.85, 0.9)
const HEAL := Color(0.55, 1.0, 0.5)

var value := 100.0
var maximum := 100.0

var _trail := 100.0
var _trail_delay := 0.0
var _heal_flash := 0.0
var _shake := 0.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 34)


func set_health(current: float, max_value: float) -> void:
	if current < value:
		_trail = maxf(_trail, value)
		_trail_delay = TRAIL_DELAY
		_shake = 0.3
	elif current > value:
		_heal_flash = 0.6
	value = clampf(current, 0.0, max_value)
	maximum = maxf(max_value, 1.0)
	_trail = maxf(_trail, value)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(_shake - delta, 0.0)
	_heal_flash = maxf(_heal_flash - delta, 0.0)
	if _trail_delay > 0.0:
		_trail_delay -= delta
	elif _trail > value:
		_trail = maxf(value, _trail - TRAIL_SPEED * delta)
	queue_redraw()


func _draw() -> void:
	var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 10.0
	var height := size.y
	_draw_emblem(Vector2(EMBLEM * 0.5, height * 0.5) + jitter)
	var x0 := EMBLEM + 6.0
	var x1 := size.x - SLANT
	_slanted(Rect2(x0 - 4.0, -3.0, x1 - x0 + 8.0, height + 6.0), FRAME, jitter)
	_slanted_outline(Rect2(x0 - 4.0, -3.0, x1 - x0 + 8.0, height + 6.0), BORDER, jitter)
	var segments := ceili(maximum / SEGMENT_HP)
	var width := (x1 - x0 - GAP * (segments - 1)) / segments
	var low := value <= maximum * 0.25
	var pulse := 0.5 + 0.5 * sin(_time * 9.0) if low else 0.0
	for i in segments:
		var sx := x0 + i * (width + GAP)
		var rect := Rect2(sx, 2.0, width, height - 4.0)
		_slanted(rect, Color(0.12, 0.13, 0.25, 0.9), jitter)
		var trail_part := clampf((_trail - i * SEGMENT_HP) / SEGMENT_HP, 0.0, 1.0)
		var fill_part := clampf((value - i * SEGMENT_HP) / SEGMENT_HP, 0.0, 1.0)
		if trail_part > fill_part:
			_slanted(Rect2(sx, 2.0, width * trail_part, height - 4.0), TRAIL, jitter)
		if fill_part > 0.0:
			var fill_rect := Rect2(sx, 2.0, width * fill_part, height - 4.0)
			_slanted(fill_rect, FILL.lerp(LOW, pulse * 0.6), jitter)
			_slanted(Rect2(fill_rect.position + Vector2(0, fill_rect.size.y * 0.8), Vector2(fill_rect.size.x, fill_rect.size.y * 0.2)), FILL_SHADE, jitter)
			_slanted(Rect2(fill_rect.position + Vector2(2, 2), Vector2(maxf(fill_rect.size.x - 4, 0), 3)), Color(1, 1, 1, 0.35), jitter)
			if _heal_flash > 0.0:
				_slanted(fill_rect, Color(HEAL, _heal_flash), jitter)


func _slanted(rect: Rect2, color: Color, offset: Vector2) -> void:
	if rect.size.x <= 0.5:
		return
	var p := rect.position + offset
	var s := rect.size
	var k := SLANT * s.y / maxf(size.y, 1.0)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(k, 0), p + Vector2(s.x + k, 0), p + Vector2(s.x, s.y), p + Vector2(0, s.y),
	]), color)


func _slanted_outline(rect: Rect2, color: Color, offset: Vector2) -> void:
	var p := rect.position + offset
	var s := rect.size
	var k := SLANT * s.y / maxf(size.y, 1.0)
	draw_polyline(PackedVector2Array([
		p + Vector2(k, 0), p + Vector2(s.x + k, 0), p + Vector2(s.x, s.y), p + Vector2(0, s.y), p + Vector2(k, 0),
	]), color, 2.0, true)


func _draw_emblem(center: Vector2) -> void:
	draw_circle(center, 15.0, Color(0.06, 0.07, 0.16))
	draw_circle(center, 13.0, Color(1.0, 0.55, 0.1))
	draw_circle(center + Vector2(-4, -4), 4.0, Color(1.0, 0.75, 0.4))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -12), center + Vector2(8, -19), center + Vector2(11, -14), center + Vector2(3, -10),
	]), Color(0.25, 0.62, 0.25))

