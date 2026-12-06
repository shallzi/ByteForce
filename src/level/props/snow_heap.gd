@tool
class_name SnowHeap
extends Node3D

const SCOOPS := 3
const REGROW_TIME := 14.0
const SNOW := Color(0.95, 0.97, 1.0)
const SNOW_SHADE := Color(0.78, 0.85, 0.98)

@export var reach := 1.9

var _scoops := SCOOPS
var _regrow := 0.0
var _mound: Node3D


func _ready() -> void:
	_mound = Node3D.new()
	add_child(_mound)
	var mesh := ModelKit.cached("snow_heap")
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var snow := ModelKit.paint(SNOW)
		var shade := ModelKit.paint(SNOW_SHADE)
		sketch.add(ModelKit.ellipsoid("heap_big", Vector3(0.95, 0.55, 0.85)), snow, Vector3(0, 0.05, 0))
		sketch.add(ModelKit.ellipsoid("heap_side", Vector3(0.55, 0.38, 0.5)), shade, Vector3(0.7, 0.0, 0.35))
		sketch.add(ModelKit.ellipsoid("heap_side", Vector3(0.55, 0.38, 0.5)), snow, Vector3(-0.55, 0.0, -0.45), Vector3(0, 40, 0))
		sketch.add(ModelKit.ellipsoid("heap_ball", Vector3(0.16, 0.16, 0.16)), snow, Vector3(0.45, 0.42, 0.5))
		sketch.add(ModelKit.ellipsoid("heap_ball", Vector3(0.16, 0.16, 0.16)), shade, Vector3(0.7, 0.38, 0.2))
		mesh = sketch.build("snow_heap")
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	_mound.add_child(instance)
	if Engine.is_editor_hint():
		return
	add_to_group(&"interactables")
	add_to_group(&"snow_heaps")
	_update_size(false)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _scoops >= SCOOPS:
		return
	_regrow += delta
	if _regrow >= REGROW_TIME:
		_regrow = 0.0
		_scoops += 1
		_update_size(true)


func can_interact(player: Player) -> bool:
	return _scoops > 0 and player.snowballs() < player.max_snowballs()


func prompt_key() -> String:
	return "PROMPT_SCOOP"


func interact(player: Player) -> void:
	if not can_interact(player):
		return
	player.start_scoop()
	var added := player.refill_snowballs(player.max_snowballs())
	_scoops -= 1
	_regrow = 0.0
	_update_size(true)
	Fx.snow_burst(global_position + Vector3.UP * 0.4, 16)
	Fx.callout(player.global_position + Vector3.UP * 2.2, "+%d" % added, Color(0.85, 0.95, 1.0), 0.7)


func scoops_left() -> int:
	return _scoops


func _update_size(animate: bool) -> void:
	var target := Vector3.ONE * (0.35 + 0.65 * float(_scoops) / SCOOPS)
	if _scoops == 0:
		target = Vector3(0.45, 0.12, 0.45)
	if not animate:
		_mound.scale = target
		return
	var tween := create_tween()
	tween.tween_property(_mound, "scale", target, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

