class_name BackArrow
extends Control

func _init() -> void:
	custom_minimum_size = Vector2(30, 30)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 14.0, PadIcon.INK)
	draw_circle(c, 12.0, PadIcon.PLATE)
	var points := PackedVector2Array([c + Vector2(0, 8), c + Vector2(-7, 0), c + Vector2(-3, 0),
		c + Vector2(-3, -8), c + Vector2(3, -8), c + Vector2(3, 0), c + Vector2(7, 0)])
	draw_colored_polygon(points, PadIcon.LIT)
	draw_polyline(points + PackedVector2Array([points[0]]), PadIcon.INK, 1.5, true)

