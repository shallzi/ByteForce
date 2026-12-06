class_name ComboCounter
extends Control

const MIN_SHOWN := 2
const COLOR := Color(1.0, 0.92, 0.7)
const OUTLINE := Color(0.06, 0.07, 0.16)

var _punch := 0.0
var _alpha := 0.0
var _shown_hits := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	StyleMeter.hits_changed.connect(_on_hits_changed)


func _on_hits_changed(hits: int) -> void:
	if hits > 0:
		_shown_hits = hits
		_punch = 1.0


func _process(delta: float) -> void:
	_punch = maxf(_punch - delta * 5.0, 0.0)
	var target := 1.0 if StyleMeter.hits >= MIN_SHOWN else 0.0
	_alpha = move_toward(_alpha, target, delta * (6.0 if target > 0.0 else 2.5))
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return
	var font := Typography.font(&"badge")
	var number_size := int(54 + 18 * _punch)
	var number := str(_shown_hits)
	var color := Color(COLOR.lerp(UiPalette.rank_color(StyleMeter.rank), 0.5), _alpha)
	var number_width := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
	var right := size.x - 8.0
	var base := 58.0
	draw_string_outline(font, Vector2(right - number_width - 96.0, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size, 10, Color(OUTLINE, _alpha))
	draw_string(font, Vector2(right - number_width - 96.0, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size, color)
	var word := tr("HUD_HITS")
	draw_string_outline(font, Vector2(right - 90.0, base - 4.0), word, HORIZONTAL_ALIGNMENT_LEFT, 90, 22, 6, Color(OUTLINE, _alpha))
	draw_string(font, Vector2(right - 90.0, base - 4.0), word, HORIZONTAL_ALIGNMENT_LEFT, 90, 22, Color(1, 1, 1, _alpha))
	var ratio := StyleMeter.hit_ratio()
	draw_rect(Rect2(right - 200.0, base + 10.0, 200.0, 3.0), Color(OUTLINE, 0.6 * _alpha))
	draw_rect(Rect2(right - 200.0 * ratio, base + 10.0, 200.0 * ratio, 3.0), color)

