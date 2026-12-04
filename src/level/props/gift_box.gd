@tool
class_name GiftBox
extends StaticBody3D
## A present that can be smashed: by the saber, a snowball, a mouse slammed
## into it or the toy train. Inside: a mandarin or a baursak that heals.

const COLORS := [
	[Color(0.8, 0.1, 0.15), Color(0.98, 0.84, 0.35)],
	[Color(0.12, 0.48, 0.3), Color(0.95, 0.2, 0.2)],
	[Color(0.2, 0.35, 0.85), Color(0.97, 0.96, 0.94)],
	[Color(0.96, 0.75, 0.25), Color(0.75, 0.1, 0.2)],
	[Color(0.62, 0.2, 0.62), Color(0.4, 0.95, 0.7)],
]

@export var size := 1.2:
	set(value):
		size = value
		_rebuild()
@export var variant := 0:
	set(value):
		variant = value
		_rebuild()
@export var health := 2
## Chance that something good is inside.
@export_range(0.0, 1.0) var treat_chance := 0.7

var _generated: Node3D
var _tween: Tween
var _broken := false


func _ready() -> void:
	collision_layer = Layers.WORLD | Layers.ENEMIES
	collision_mask = 0
	_rebuild()


func can_be_hit() -> bool:
	return not _broken


func take_hit(hit: HitInfo) -> void:
	if _broken:
		return
	health -= maxi(hit.damage, 1)
	if health > 0:
		_wobble()
		Audio.play(&"bump", 0.15, -6.0)
		return
	_broken = true
	var center := global_position + Vector3.UP * size * 0.5
	Fx.confetti(center)
	Audio.play(&"gift_break", 0.1)
	StyleMeter.register(&"gift_smash")
	if randf() < treat_chance:
		var treat := Pickup.new()
		treat.position = get_parent().to_local(global_position + Vector3.UP * 0.1)
		get_parent().add_child.call_deferred(treat)
	queue_free()


func _wobble() -> void:
	if _tween:
		_tween.kill()
	_generated.scale = Vector3(1.15, 0.85, 1.15)
	_tween = create_tween()
	_tween.tween_property(_generated, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		child.free()
	_generated = Node3D.new()
	add_child(_generated)
	var colors: Array = COLORS[variant % COLORS.size()]
	var key := "gift_%d_%.2f" % [variant % COLORS.size(), size]
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var paper := ModelKit.paint(colors[0])
		var ribbon := ModelKit.paint(colors[1], true)
		var box := BoxMesh.new()
		box.size = Vector3.ONE * size
		sketch.add(box, paper, Vector3(0, size * 0.5, 0))
		var lid := BoxMesh.new()
		lid.size = Vector3(size * 1.06, size * 0.16, size * 1.06)
		sketch.add(lid, paper, Vector3(0, size * 0.94, 0))
		var band := BoxMesh.new()
		band.size = Vector3(size * 0.18, size * 1.03, size * 1.08)
		sketch.add(band, ribbon, Vector3(0, size * 0.51, 0))
		sketch.add(band, ribbon, Vector3(0, size * 0.51, 0), Vector3(0, 90, 0))
		var loop := ModelKit.ellipsoid("gift_bow_loop", Vector3(0.2, 0.12, 0.08), 8, 5)
		for side: float in [-1.0, 1.0]:
			sketch.add(loop, ribbon, Vector3(side * size * 0.15, size * 1.08, 0), Vector3(0, 0, side * 30.0), Vector3.ONE * size)
		sketch.add(ModelKit.ellipsoid("gift_bow_knot", Vector3(0.07, 0.07, 0.07), 6, 4), ribbon, Vector3(0, size * 1.05, 0), Vector3.ZERO, Vector3.ONE * size)
		mesh = sketch.build(key)
	ModelKit.part(_generated, mesh, null, Vector3.ZERO, Vector3(0, variant * 23.0, 0))
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size * 1.06, size * 1.1, size * 1.06)
	var shape := CollisionShape3D.new()
	shape.shape = box_shape
	shape.position.y = size * 0.55
	shape.rotation.y = deg_to_rad(variant * 23.0)
	add_child(shape)
