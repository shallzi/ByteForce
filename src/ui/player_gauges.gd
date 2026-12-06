class_name PlayerGauges
extends Control

const SLANT := 7.0
const GAP := 4.0
const FRAME := Color(0.05, 0.07, 0.16, 0.9)
const BORDER := Color(0.96, 0.76, 0.32)
const EMPTY := Color(0.12, 0.13, 0.25, 0.9)
const SNOW := Color(0.95, 0.98, 1.0)
const AURA := Color(0.85, 0.95, 1.0)

var _player: Player
var _time := 0.0
var _empty_flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 22)
	Events.player_action.connect(_on_player_action)


func _process(delta: float) -> void:
	_time += delta
	_empty_flash = maxf(_empty_flash - delta * 2.5, 0.0)
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	queue_redraw()


func _on_player_action(action: StringName) -> void:
	if action == &"snowball_empty":
		_empty_flash = 1.0


func _draw() -> void:
	if _player == null:
		return
	var x0 := 40.0
	var y := 10.0
	var ammo := _player.snowballs()
	var total := _player.max_snowballs()
	_snowflake(Vector2(6.0, y), 6.0, SNOW)
	for i in total:
		var center := Vector2(x0 + 6.0 + i * 15.0, y)
		var shake := Vector2(sin(_time * 60.0) * 3.0 * _empty_flash, 0.0)
		draw_circle(center + shake, 6.5, FRAME)
		if i < ammo:
			draw_circle(center, 5.0, SNOW)
			draw_circle(center + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1))
		else:
			draw_arc(center + shake, 4.5, 0.0, TAU, 12, Color(1.0, 0.35, 0.3, 0.4 + 0.6 * _empty_flash) if ammo == 0 else Color(0.5, 0.55, 0.7, 0.6), 1.5)
	var ax := x0 + 6.0 + total * 15.0 + 18.0
	for i in Player.AURA_MAX:
		var c := Vector2(ax + i * 18.0, y)
		var on := i < _player.aura_level
		var diamond := PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0)])
		draw_colored_polygon(diamond, FRAME)
		if on:
			var glow := 0.75 + 0.25 * sin(_time * 8.0 + i)
			var inner := PackedVector2Array([c + Vector2(0, -6), c + Vector2(4.5, 0), c + Vector2(0, 6), c + Vector2(-4.5, 0)])
			draw_colored_polygon(inner, Color(AURA, glow))
	if _player.aura_level > 0:
		var ratio := _player.aura_time_left() / Player.AURA_TIME
		draw_line(Vector2(ax - 6.0, y + 12.0), Vector2(ax - 6.0 + (Player.AURA_MAX * 18.0) * ratio, y + 12.0), AURA, 2.0)


func _snowflake(center: Vector2, radius: float, color: Color) -> void:
	for i in 3:
		var arm := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * radius
		draw_line(center - arm, center + arm, color, 1.6, true)
		for tip: Vector2 in [arm, -arm]:
			var base := center + tip * 0.55
			draw_line(base, base + tip.rotated(0.8) * 0.35, color, 1.2, true)
			draw_line(base, base + tip.rotated(-0.8) * 0.35, color, 1.2, true)


func _slanted(rect: Rect2, color: Color) -> void:
	var points := PackedVector2Array([
		rect.position + Vector2(SLANT, 0), rect.position + Vector2(rect.size.x, 0),
		rect.position + Vector2(rect.size.x - SLANT, rect.size.y), rect.position + Vector2(0, rect.size.y),
	])
	draw_colored_polygon(points, color)

